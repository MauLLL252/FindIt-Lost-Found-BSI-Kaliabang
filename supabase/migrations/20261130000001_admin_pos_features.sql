-- ====================================================================
-- FindIt — Admin Pos BAAK Features (Locker, Secret Note, Shift Notes, RLS)
-- Jalankan di: Supabase Dashboard -> SQL Editor -> New Query -> Run
-- ====================================================================

-- 1. Tambah kolom opsional loker & catatan rahasia pada tabel reports
ALTER TABLE public.reports
  ADD COLUMN IF NOT EXISTS locker_code TEXT,
  ADD COLUMN IF NOT EXISTS secret_note TEXT;

-- 2. Pastikan Admin boleh membuat laporan atas nama civitas maupun status aktif langsung
DROP POLICY IF EXISTS "Admin can insert any report" ON public.reports;
CREATE POLICY "Admin can insert any report"
  ON public.reports FOR INSERT
  WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "Admin can insert any report update" ON public.report_updates;
CREATE POLICY "Admin can insert any report update"
  ON public.report_updates FOR INSERT
  WITH CHECK (public.is_admin());
