-- ====================================================================
-- Migration: 20261206000001_fix_rewards_and_found_lost_flow.sql
-- Tujuan:
--   1. Pastikan admin dapat upload/edit/hapus gambar hadiah di bucket 'reward-images'
--      serta mengelola baris pada tabel 'rewards' (WITH CHECK eksplisit).
--   2. Tambah RPC 'report_found_for_lost_item' agar ketika user menekan tombol
--      "Saya Menemukan Ini" pada laporan kehilangan, temuannya langsung masuk ke
--      laporan pembuatnya (status -> 'matched' + report_updates + notifikasi + foto),
--      TIDAK membuat laporan 'found' publik baru.
-- ====================================================================

-- 1. Pastikan bucket reward-images public & admin memiliki akses penuh (USING + WITH CHECK)
INSERT INTO storage.buckets (id, name, public)
VALUES ('reward-images', 'reward-images', true)
ON CONFLICT (id) DO UPDATE SET public = true;

DROP POLICY IF EXISTS "Public read reward images" ON storage.objects;
CREATE POLICY "Public read reward images"
  ON storage.objects FOR SELECT
  USING (bucket_id = 'reward-images');

DROP POLICY IF EXISTS "Admin manage reward images" ON storage.objects;
CREATE POLICY "Admin manage reward images"
  ON storage.objects FOR ALL
  USING (bucket_id = 'reward-images' AND public.is_admin())
  WITH CHECK (bucket_id = 'reward-images' AND public.is_admin());

DROP POLICY IF EXISTS "Admin can manage rewards" ON public.rewards;
CREATE POLICY "Admin can manage rewards"
  ON public.rewards FOR ALL
  USING (public.is_admin())
  WITH CHECK (public.is_admin());

-- 2. RPC: report_found_for_lost_item
--    Menghubungkan laporan temuan langsung ke laporan kehilangan milik pelapor
DROP FUNCTION IF EXISTS public.report_found_for_lost_item(UUID, TEXT, TEXT, TEXT);

CREATE OR REPLACE FUNCTION public.report_found_for_lost_item(
  p_lost_report_id UUID,
  p_found_location TEXT,
  p_note           TEXT,
  p_image_path     TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_finder_id   UUID := auth.uid();
  v_now         TIMESTAMPTZ := now();
  v_report      RECORD;
  v_finder      RECORD;
  v_finder_label TEXT;
  v_update_note  TEXT;
BEGIN
  IF v_finder_id IS NULL THEN
    RAISE EXCEPTION 'Sesi login tidak valid. Silakan login ulang.';
  END IF;

  SELECT * INTO v_report FROM public.reports WHERE id = p_lost_report_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Laporan kehilangan tidak ditemukan.';
  END IF;

  IF v_report.report_type <> 'lost' THEN
    RAISE EXCEPTION 'Aksi ini hanya berlaku untuk laporan kehilangan.';
  END IF;

  IF v_report.status <> 'active' THEN
    RAISE EXCEPTION 'Laporan ini tidak dalam status aktif dicari (status saat ini: %).', v_report.status;
  END IF;

  IF v_report.user_id = v_finder_id THEN
    RAISE EXCEPTION 'Anda tidak dapat melaporkan penemuan pada laporan Anda sendiri.';
  END IF;

  SELECT full_name, nim INTO v_finder
  FROM public.profiles
  WHERE id = v_finder_id;

  v_finder_label := COALESCE(NULLIF(trim(v_finder.full_name), ''), 'Civitas UBSI') ||
    COALESCE(' (NIM ' || NULLIF(trim(v_finder.nim), '') || ')', '');

  v_update_note := 'Barang dilaporkan ditemukan oleh ' || v_finder_label ||
    ' di "' || trim(p_found_location) || '". Catatan: ' || trim(p_note);

  -- Update laporan kehilangan -> status 'matched' (tidak membuat laporan publik baru)
  UPDATE public.reports
  SET
    status = 'matched',
    admin_note = CASE
      WHEN admin_note IS NULL OR trim(admin_note) = '' THEN v_update_note
      ELSE admin_note || ' • ' || v_update_note
    END,
    updated_at = v_now
  WHERE id = p_lost_report_id;

  -- Lampirkan foto bukti kondisi barang jika penemu mengunggah foto
  IF p_image_path IS NOT NULL AND trim(p_image_path) <> '' THEN
    INSERT INTO public.report_images (report_id, storage_path, is_primary)
    VALUES (
      p_lost_report_id,
      trim(p_image_path),
      NOT EXISTS (SELECT 1 FROM public.report_images WHERE report_id = p_lost_report_id)
    );
  END IF;

  -- Catat pada timeline progres laporan agar tampil di pelapor & admin
  INSERT INTO public.report_updates (
    report_id, old_status, new_status, note, changed_by, created_at
  ) VALUES (
    p_lost_report_id,
    'active',
    'matched',
    v_update_note,
    v_finder_id,
    v_now
  );

  -- Kirim notifikasi langsung ke pembuat laporan kehilangan
  INSERT INTO public.notifications (
    user_id, title, body, type, related_report_id, created_at
  ) VALUES (
    v_report.user_id,
    'Barang Anda Ditemukan! (' || v_report.report_code || ')',
    v_finder_label || ' melaporkan telah menemukan "' || v_report.item_name ||
      '" di ' || trim(p_found_location) || '. Silakan cek progres laporan atau konfirmasi ke Pos BAAK.',
    'report_matched',
    p_lost_report_id,
    v_now
  );

  RETURN jsonb_build_object(
    'success', true,
    'report_id', p_lost_report_id,
    'status', 'matched'
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.report_found_for_lost_item(UUID, TEXT, TEXT, TEXT) TO authenticated;

-- 3. Aktifkan Realtime untuk tabel notifications (agar notif perubahan status langsung masuk ke HP)
DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
