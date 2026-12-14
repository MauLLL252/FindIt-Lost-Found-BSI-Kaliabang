-- ====================================================================
-- FindIt — Admin Moderation, Claims & Handover RPC Functions
-- File: supabase/migrations/20261120000003_admin_and_claims_rpc.sql
-- ====================================================================

-- 1. Function: Admin Menyetujui Laporan
CREATE OR REPLACE FUNCTION public.admin_approve_report(
  p_report_id UUID,
  p_admin_note TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
  v_report RECORD;
  v_points_awarded INT := 0;
BEGIN
  -- Validasi role admin
  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = v_admin_id AND role = 'admin') THEN
    RAISE EXCEPTION 'Akses ditolak: Hanya administrator yang dapat menyetujui laporan.';
  END IF;

  SELECT * INTO v_report FROM public.reports WHERE id = p_report_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Laporan tidak ditemukan.';
  END IF;

  IF v_report.status <> 'pending' THEN
    RAISE EXCEPTION 'Hanya laporan berstatus pending yang dapat disetujui.';
  END IF;

  -- Update status laporan menjadi active
  UPDATE public.reports
  SET
    status = 'active',
    admin_note = COALESCE(p_admin_note, admin_note),
    verified_by = v_admin_id,
    verified_at = now(),
    search_started_at = CASE WHEN report_type = 'lost' THEN now() ELSE NULL END,
    updated_at = now()
  WHERE id = p_report_id;

  -- Catat riwayat perubahan status
  INSERT INTO public.report_updates (report_id, old_status, new_status, note, changed_by)
  VALUES (
    p_report_id,
    'pending',
    'active',
    COALESCE(p_admin_note, 'Laporan disetujui oleh admin dan aktif dipublikasikan.'),
    v_admin_id
  );

  -- Jika laporan temuan (found), berikan +10 poin pertama kepada finder secara idempotent
  IF v_report.report_type = 'found' THEN
    IF NOT EXISTS (
      SELECT 1 FROM public.point_transactions
      WHERE user_id = v_report.user_id AND report_id = p_report_id AND transaction_type = 'earn_report_verified'
    ) THEN
      v_points_awarded := 10;
      INSERT INTO public.point_transactions (user_id, report_id, transaction_type, points, description, created_by)
      VALUES (
        v_report.user_id,
        p_report_id,
        'earn_report_verified',
        v_points_awarded,
        'Poin laporan penemuan barang disetujui admin (' || v_report.item_name || ')',
        v_admin_id
      );

      UPDATE public.user_points
      SET
        balance = balance + v_points_awarded,
        lifetime_earned = lifetime_earned + v_points_awarded,
        updated_at = now()
      WHERE user_id = v_report.user_id;
    END IF;
  END IF;

  RETURN jsonb_build_object(
    'success', true,
    'report_id', p_report_id,
    'status', 'active',
    'points_awarded', v_points_awarded
  );
END;
$$;

-- 2. Function: Admin Menolak Laporan
CREATE OR REPLACE FUNCTION public.admin_reject_report(
  p_report_id UUID,
  p_rejection_note TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
  v_report RECORD;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = v_admin_id AND role = 'admin') THEN
    RAISE EXCEPTION 'Akses ditolak: Hanya administrator yang dapat menolak laporan.';
  END IF;

  IF p_rejection_note IS NULL OR trim(p_rejection_note) = '' THEN
    RAISE EXCEPTION 'Alasan penolakan wajib diisi.';
  END IF;

  SELECT * INTO v_report FROM public.reports WHERE id = p_report_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Laporan tidak ditemukan.';
  END IF;

  UPDATE public.reports
  SET
    status = 'rejected',
    admin_note = p_rejection_note,
    verified_by = v_admin_id,
    verified_at = now(),
    updated_at = now()
  WHERE id = p_report_id;

  INSERT INTO public.report_updates (report_id, old_status, new_status, note, changed_by)
  VALUES (
    p_report_id,
    v_report.status::text,
    'rejected',
    'Laporan ditolak: ' || p_rejection_note,
    v_admin_id
  );

  RETURN jsonb_build_object(
    'success', true,
    'report_id', p_report_id,
    'status', 'rejected'
  );
END;
$$;

-- 3. Function: Admin Meninjau Klaim (Setujui / Tolak)
CREATE OR REPLACE FUNCTION public.admin_review_claim(
  p_claim_id UUID,
  p_new_status TEXT, -- 'approved' | 'rejected'
  p_admin_note TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
  v_claim RECORD;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = v_admin_id AND role = 'admin') THEN
    RAISE EXCEPTION 'Akses ditolak: Hanya administrator yang dapat memverifikasi klaim.';
  END IF;

  IF p_new_status NOT IN ('approved', 'rejected') THEN
    RAISE EXCEPTION 'Status tidak valid. Harus approved atau rejected.';
  END IF;

  SELECT * INTO v_claim FROM public.claims WHERE id = p_claim_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Klaim tidak ditemukan.';
  END IF;

  -- Update status klaim
  UPDATE public.claims
  SET
    status = p_new_status::public.claim_status,
    admin_note = p_admin_note,
    reviewed_by = v_admin_id,
    reviewed_at = now(),
    updated_at = now()
  WHERE id = p_claim_id;

  -- Jika approved, ubah status laporan menjadi matched
  IF p_new_status = 'approved' THEN
    UPDATE public.reports
    SET status = 'matched', updated_at = now()
    WHERE id = v_claim.report_id;

    INSERT INTO public.report_updates (report_id, old_status, new_status, note, changed_by)
    VALUES (
      v_claim.report_id,
      'active',
      'matched',
      'Klaim kepemilikan disetujui admin. Menjadwalkan proses serah terima fisik.',
      v_admin_id
    );
  END IF;

  RETURN jsonb_build_object(
    'success', true,
    'claim_id', p_claim_id,
    'status', p_new_status
  );
END;
$$;

-- 4. Function: Admin Konfirmasi Serah Terima Fisik (Handover)
CREATE OR REPLACE FUNCTION public.admin_confirm_handover(
  p_claim_id UUID,
  p_confirmation_note TEXT DEFAULT 'Barang telah berhasil diserahterimakan kepada pemilik sah di kampus.'
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
  v_claim RECORD;
  v_report RECORD;
  v_points_awarded INT := 0;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = v_admin_id AND role = 'admin') THEN
    RAISE EXCEPTION 'Akses ditolak: Hanya administrator yang dapat mengonfirmasi serah terima.';
  END IF;

  SELECT * INTO v_claim FROM public.claims WHERE id = p_claim_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Klaim tidak ditemukan.';
  END IF;

  IF v_claim.status <> 'approved' THEN
    RAISE EXCEPTION 'Hanya klaim yang telah disetujui yang dapat dilakukan serah terima.';
  END IF;

  SELECT * INTO v_report FROM public.reports WHERE id = v_claim.report_id;

  -- Buat handover record
  INSERT INTO public.handover_records (
    report_id,
    claim_id,
    finder_id,
    owner_id,
    admin_id,
    handover_at,
    confirmation_note
  )
  VALUES (
    v_claim.report_id,
    p_claim_id,
    v_report.user_id,
    v_claim.claimant_id,
    v_admin_id,
    now(),
    p_confirmation_note
  )
  ON CONFLICT (claim_id) DO NOTHING;

  -- Update status klaim dan report menjadi completed
  UPDATE public.claims
  SET status = 'completed', updated_at = now()
  WHERE id = p_claim_id;

  UPDATE public.reports
  SET status = 'completed', completed_at = now(), updated_at = now()
  WHERE id = v_claim.report_id;

  -- Catat report update
  INSERT INTO public.report_updates (report_id, old_status, new_status, note, changed_by)
  VALUES (
    v_claim.report_id,
    'matched',
    'completed',
    COALESCE(p_confirmation_note, 'Barang berhasil diserahterimakan kepada pemilik sah.'),
    v_admin_id
  );

  -- Berikan +20 poin tambahan kepada finder secara idempotent
  IF NOT EXISTS (
    SELECT 1 FROM public.point_transactions
    WHERE user_id = v_report.user_id AND report_id = v_report.id AND transaction_type = 'earn_returned'
  ) THEN
    v_points_awarded := 20;
    INSERT INTO public.point_transactions (user_id, report_id, transaction_type, points, description, created_by)
    VALUES (
      v_report.user_id,
      v_report.id,
      'earn_returned',
      v_points_awarded,
      'Poin penyelesaian serah terima barang temuan (' || v_report.item_name || ')',
      v_admin_id
    );

    UPDATE public.user_points
    SET
      balance = balance + v_points_awarded,
      lifetime_earned = lifetime_earned + v_points_awarded,
      updated_at = now()
    WHERE user_id = v_report.user_id;
  END IF;

  RETURN jsonb_build_object(
    'success', true,
    'claim_id', p_claim_id,
    'report_id', v_report.id,
    'status', 'completed',
    'points_awarded', v_points_awarded
  );
END;
$$;
