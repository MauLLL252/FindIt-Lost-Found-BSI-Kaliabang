-- ============================================================
-- Migration: 20261130000002_locker_handover_improvements.sql
-- Tujuan:
--   1. Tambah linked_report_id (match lost <-> found)
--   2. Buat claim_id & owner_id nullable di handover_records + kolom walk-in
--   3. RLS fix: status 'closed' masuk public select (tetap preserve user_id & is_admin)
--   4. Update admin_confirm_handover agar otomatis mengosongkan locker_code
--   5. RPC baru: admin_walkin_handover, admin_link_reports, admin_release_locker
-- ============================================================

-- ─────────────────────────────────────────────────────────────
-- 1. Kolom linked_report_id di tabel reports
-- ─────────────────────────────────────────────────────────────
ALTER TABLE public.reports
  ADD COLUMN IF NOT EXISTS linked_report_id UUID REFERENCES public.reports(id) ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS idx_reports_linked_report_id
  ON public.reports(linked_report_id)
  WHERE linked_report_id IS NOT NULL;

-- ─────────────────────────────────────────────────────────────
-- 2. handover_records: claim_id & owner_id boleh NULL (walk-in handover)
--    + kolom recipient_name & recipient_nim untuk serah terima langsung
-- ─────────────────────────────────────────────────────────────
ALTER TABLE public.handover_records
  ALTER COLUMN claim_id DROP NOT NULL,
  ALTER COLUMN owner_id DROP NOT NULL;

ALTER TABLE public.handover_records
  ADD COLUMN IF NOT EXISTS recipient_name TEXT,
  ADD COLUMN IF NOT EXISTS recipient_nim  TEXT;

-- ─────────────────────────────────────────────────────────────
-- 3. RLS FIX: allow status 'closed' di public select
-- ─────────────────────────────────────────────────────────────
DROP POLICY IF EXISTS "Public can view active or matched reports" ON public.reports;
DROP POLICY IF EXISTS "reports_public_select" ON public.reports;

CREATE POLICY "Public can view active or matched reports"
  ON public.reports FOR SELECT
  USING (
    status IN ('active', 'matched', 'completed', 'closed')
    OR auth.uid() = user_id
    OR public.is_admin()
  );

-- ─────────────────────────────────────────────────────────────
-- 4. Update admin_confirm_handover agar otomatis reset locker_code = NULL
-- ─────────────────────────────────────────────────────────────
DROP FUNCTION IF EXISTS public.admin_confirm_handover(UUID, TEXT);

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
  IF NOT public.is_admin() THEN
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

  -- Update status klaim dan report menjadi completed + kosongkan loker
  UPDATE public.claims
  SET status = 'completed', updated_at = now()
  WHERE id = p_claim_id;

  UPDATE public.reports
  SET
    status = 'completed',
    locker_code = NULL,
    completed_at = now(),
    updated_at = now()
  WHERE id = v_claim.report_id;

  -- Jika ada laporan pasangan (linked_report_id), tandai completed juga
  IF v_report.linked_report_id IS NOT NULL THEN
    UPDATE public.reports
    SET
      status = 'completed',
      completed_at = COALESCE(completed_at, now()),
      updated_at = now()
    WHERE id = v_report.linked_report_id AND status IN ('active', 'matched');
  END IF;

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

-- ─────────────────────────────────────────────────────────────
-- 5a. RPC: admin_walkin_handover
--     Serah terima langsung tanpa claim (walk-in ke Pos BAAK)
-- ─────────────────────────────────────────────────────────────
DROP FUNCTION IF EXISTS public.admin_walkin_handover(UUID, TEXT, TEXT, TEXT);

CREATE OR REPLACE FUNCTION public.admin_walkin_handover(
  p_report_id      UUID,
  p_recipient_name TEXT,
  p_recipient_nim  TEXT DEFAULT NULL,
  p_note           TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_admin_id       UUID := auth.uid();
  v_now            TIMESTAMPTZ := now();
  v_report         RECORD;
  v_owner_id       UUID;
  v_points_awarded INT := 0;
  v_note_text      TEXT;
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Hanya admin yang dapat melakukan serah terima walk-in.';
  END IF;

  SELECT * INTO v_report FROM public.reports WHERE id = p_report_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Laporan tidak ditemukan.';
  END IF;

  -- Cocokkan penerima dengan akun mahasiswa jika NIM terdaftar
  IF p_recipient_nim IS NOT NULL AND trim(p_recipient_nim) <> '' THEN
    SELECT id INTO v_owner_id
    FROM public.profiles
    WHERE nim = trim(p_recipient_nim)
    LIMIT 1;
  END IF;

  v_note_text := COALESCE(
    NULLIF(trim(p_note), ''),
    'Serah terima langsung Pos BAAK kepada ' || trim(p_recipient_name) ||
      COALESCE(' (NIM ' || NULLIF(trim(p_recipient_nim), '') || ')', '') || '.'
  );

  -- Update status laporan -> completed + lepas loker
  UPDATE public.reports
  SET
    status       = 'completed',
    locker_code  = NULL,
    admin_note   = CASE
      WHEN admin_note IS NULL OR trim(admin_note) = '' THEN v_note_text
      ELSE admin_note || ' • ' || v_note_text
    END,
    completed_at = v_now,
    updated_at   = v_now
  WHERE id = p_report_id;

  -- Tandai laporan pasangan (jika ada) juga completed
  IF v_report.linked_report_id IS NOT NULL THEN
    UPDATE public.reports
    SET
      status       = 'completed',
      completed_at = COALESCE(completed_at, v_now),
      updated_at   = v_now
    WHERE id = v_report.linked_report_id AND status IN ('active', 'matched');
  END IF;

  -- Catat handover_record (tanpa claim_id, owner_id opsional)
  INSERT INTO public.handover_records (
    report_id,
    claim_id,
    finder_id,
    owner_id,
    admin_id,
    handover_at,
    confirmation_note,
    recipient_name,
    recipient_nim
  ) VALUES (
    p_report_id,
    NULL,
    v_report.user_id,
    v_owner_id,
    v_admin_id,
    v_now,
    v_note_text,
    trim(p_recipient_name),
    NULLIF(trim(p_recipient_nim), '')
  );

  -- Catat di report_updates
  INSERT INTO public.report_updates (
    report_id, old_status, new_status, note, changed_by, created_at
  ) VALUES (
    p_report_id,
    v_report.status,
    'completed',
    v_note_text,
    v_admin_id,
    v_now
  );

  -- Jika barang temuan & pelapor bukan admin sendiri, beri +20 poin penyelesaian
  IF v_report.report_type = 'found' AND v_report.user_id <> v_admin_id THEN
    IF NOT EXISTS (
      SELECT 1 FROM public.point_transactions
      WHERE user_id = v_report.user_id AND report_id = v_report.id AND transaction_type = 'earn_returned'
    ) THEN
      v_points_awarded := 20;
      INSERT INTO public.point_transactions (
        user_id, report_id, transaction_type, points, description, created_by
      ) VALUES (
        v_report.user_id,
        v_report.id,
        'earn_returned',
        v_points_awarded,
        'Poin serah terima walk-in barang temuan (' || v_report.item_name || ')',
        v_admin_id
      );

      UPDATE public.user_points
      SET
        balance = balance + v_points_awarded,
        lifetime_earned = lifetime_earned + v_points_awarded,
        updated_at = v_now
      WHERE user_id = v_report.user_id;
    END IF;
  END IF;

  RETURN jsonb_build_object(
    'success', true,
    'report_id', p_report_id,
    'status', 'completed',
    'points_awarded', v_points_awarded
  );
END;
$$;

-- ─────────────────────────────────────────────────────────────
-- 5b. RPC: admin_link_reports
--     Cocokkan laporan lost <-> found
-- ─────────────────────────────────────────────────────────────
DROP FUNCTION IF EXISTS public.admin_link_reports(UUID, UUID);

CREATE OR REPLACE FUNCTION public.admin_link_reports(
  p_found_report_id UUID,
  p_lost_report_id  UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_admin_id     UUID := auth.uid();
  v_now          TIMESTAMPTZ := now();
  v_found_report RECORD;
  v_lost_report  RECORD;
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Hanya admin yang dapat mencocokkan laporan.';
  END IF;

  SELECT * INTO v_found_report FROM public.reports WHERE id = p_found_report_id;
  SELECT * INTO v_lost_report  FROM public.reports WHERE id = p_lost_report_id;

  IF v_found_report.id IS NULL OR v_lost_report.id IS NULL THEN
    RAISE EXCEPTION 'Salah satu laporan tidak ditemukan.';
  END IF;

  -- Link keduanya saling referensi
  UPDATE public.reports SET
    linked_report_id = p_lost_report_id,
    status           = 'matched',
    updated_at       = v_now
  WHERE id = p_found_report_id;

  UPDATE public.reports SET
    linked_report_id = p_found_report_id,
    status           = 'matched',
    updated_at       = v_now
  WHERE id = p_lost_report_id;

  -- Log perubahan
  INSERT INTO public.report_updates (report_id, old_status, new_status, note, changed_by, created_at)
  VALUES
    (
      p_found_report_id,
      v_found_report.status,
      'matched',
      'Dicocokkan dengan laporan kehilangan #' || v_lost_report.report_code || ' oleh admin.',
      v_admin_id,
      v_now
    ),
    (
      p_lost_report_id,
      v_lost_report.status,
      'matched',
      'Dicocokkan dengan laporan temuan #' || v_found_report.report_code || ' di Pos BAAK oleh admin.',
      v_admin_id,
      v_now
    );

  RETURN jsonb_build_object(
    'success', true,
    'found_report_id', p_found_report_id,
    'lost_report_id', p_lost_report_id
  );
END;
$$;

-- ─────────────────────────────────────────────────────────────
-- 5c. RPC: admin_release_locker
--     Lepas loker (set locker_code = NULL) secara aman
-- ─────────────────────────────────────────────────────────────
DROP FUNCTION IF EXISTS public.admin_release_locker(UUID);

CREATE OR REPLACE FUNCTION public.admin_release_locker(p_report_id UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Hanya admin yang dapat melepas loker.';
  END IF;

  UPDATE public.reports
  SET locker_code = NULL, updated_at = now()
  WHERE id = p_report_id;
END;
$$;

-- ─────────────────────────────────────────────────────────────
-- Grant eksekusi RPC ke authenticated users
-- ─────────────────────────────────────────────────────────────
GRANT EXECUTE ON FUNCTION public.admin_confirm_handover(UUID, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_walkin_handover(UUID, TEXT, TEXT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_link_reports(UUID, UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_release_locker(UUID) TO authenticated;

-- ─────────────────────────────────────────────────────────────
-- 6. Aktifkan Supabase Realtime publication untuk tabel utama
-- ─────────────────────────────────────────────────────────────
DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.reports;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.claims;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.user_points;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
