-- ====================================================================
-- FindIt — Tambah kolom jurusan & storage avatar
-- Jalankan di: Supabase Dashboard -> SQL Editor -> New Query -> Run
-- ====================================================================

-- 1. Tambah kolom jurusan di tabel profiles
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS jurusan TEXT;

-- 2. Pastikan storage bucket 'avatars' ada
INSERT INTO storage.buckets (id, name, public)
VALUES ('avatars', 'avatars', true)
ON CONFLICT (id) DO UPDATE SET public = true;

-- 3. Policy storage: siapa saja bisa baca avatar (public) & pemilik bisa upload/update
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'storage' AND tablename = 'objects' AND policyname = 'Public read avatars'
  ) THEN
    CREATE POLICY "Public read avatars"
      ON storage.objects FOR SELECT
      USING (bucket_id = 'avatars');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'storage' AND tablename = 'objects' AND policyname = 'Authenticated upload avatars'
  ) THEN
    CREATE POLICY "Authenticated upload avatars"
      ON storage.objects FOR INSERT
      WITH CHECK (
        bucket_id = 'avatars'
        AND auth.role() = 'authenticated'
        AND auth.uid()::text = (storage.foldername(name))[1]
      );
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'storage' AND tablename = 'objects' AND policyname = 'Owner update avatars'
  ) THEN
    CREATE POLICY "Owner update avatars"
      ON storage.objects FOR UPDATE
      USING (bucket_id = 'avatars' AND auth.uid()::text = (storage.foldername(name))[1])
      WITH CHECK (bucket_id = 'avatars' AND auth.uid()::text = (storage.foldername(name))[1]);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'storage' AND tablename = 'objects' AND policyname = 'Owner delete avatars'
  ) THEN
    CREATE POLICY "Owner delete avatars"
      ON storage.objects FOR DELETE
      USING (bucket_id = 'avatars' AND auth.uid()::text = (storage.foldername(name))[1]);
  END IF;
END $$;

-- 4. Daftar jurusan kampus BSI Kaliabang (opsional, hanya referensi)
-- Mahasiswa bisa pilih dari list ini atau ketik manual
-- COMMENT: 'Teknik Informatika (S1)', 'Sistem Informasi (S1)', 
--          'Komputerisasi Akuntansi (D3)', 'Manajemen Informatika (D3)',
--          'Teknologi Komputer (D3)', 'Administrasi Bisnis (D3)'

-- ====================================================================
-- VERIFIKASI
-- ====================================================================
-- SELECT column_name, data_type FROM information_schema.columns
-- WHERE table_name = 'profiles' ORDER BY ordinal_position;
