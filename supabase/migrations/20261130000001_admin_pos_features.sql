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

-- 3. Tabel Catatan Serah Terima Shift Petugas BAAK
CREATE TABLE IF NOT EXISTS public.admin_shift_notes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  note TEXT NOT NULL,
  shift_label TEXT NOT NULL DEFAULT 'ADMIN BAAK',
  updated_by uuid REFERENCES public.profiles(id),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.admin_shift_notes ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admin can manage shift notes" ON public.admin_shift_notes;
CREATE POLICY "Admin can manage shift notes"
  ON public.admin_shift_notes FOR ALL
  USING (public.is_admin())
  WITH CHECK (public.is_admin());

-- 4. Seed catatan shift awal jika belum ada
INSERT INTO public.admin_shift_notes (note, shift_label)
SELECT
  'Pastikan setiap pengambil barang membawa KTM fisik asli atau membuka Aplikasi Mahasiswa BSI Aktif sebelum verifikasi handover.',
  'ADMIN BAAK SHIFT POS'
WHERE NOT EXISTS (SELECT 1 FROM public.admin_shift_notes);
