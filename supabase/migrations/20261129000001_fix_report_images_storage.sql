-- ====================================================================
-- FindIt — Fix Storage Bucket 'report-images' & Tabel report_images
-- Jalankan di: Supabase Dashboard -> SQL Editor -> New Query -> Run
-- ====================================================================

-- 1. Pastikan bucket 'report-images' ada dan PUBLIC = true
INSERT INTO storage.buckets (id, name, public)
VALUES ('report-images', 'report-images', true)
ON CONFLICT (id) DO UPDATE SET public = true;

-- 2. Pastikan seluruh Storage Policies untuk 'report-images' lengkap
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'storage' AND tablename = 'objects' AND policyname = 'Public read report images'
  ) THEN
    CREATE POLICY "Public read report images"
      ON storage.objects FOR SELECT
      USING (bucket_id = 'report-images');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'storage' AND tablename = 'objects' AND policyname = 'Authenticated upload report images'
  ) THEN
    CREATE POLICY "Authenticated upload report images"
      ON storage.objects FOR INSERT
      WITH CHECK (bucket_id = 'report-images' AND auth.role() = 'authenticated');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'storage' AND tablename = 'objects' AND policyname = 'Authenticated update report images'
  ) THEN
    CREATE POLICY "Authenticated update report images"
      ON storage.objects FOR UPDATE
      USING (bucket_id = 'report-images' AND auth.role() = 'authenticated')
      WITH CHECK (bucket_id = 'report-images' AND auth.role() = 'authenticated');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'storage' AND tablename = 'objects' AND policyname = 'Authenticated delete report images'
  ) THEN
    CREATE POLICY "Authenticated delete report images"
      ON storage.objects FOR DELETE
      USING (bucket_id = 'report-images' AND auth.role() = 'authenticated');
  END IF;
END $$;

-- 3. Pastikan policy tabel public.report_images lengkap
ALTER TABLE public.report_images ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Report images viewable according to report access" ON public.report_images;
DROP POLICY IF EXISTS "Report images viewable by all" ON public.report_images;
DROP POLICY IF EXISTS "Users can attach images to own reports" ON public.report_images;
DROP POLICY IF EXISTS "Authenticated users can insert report images" ON public.report_images;

CREATE POLICY "Report images viewable by all"
  ON public.report_images FOR SELECT
  USING (true);

CREATE POLICY "Authenticated users can insert report images"
  ON public.report_images FOR INSERT
  WITH CHECK (
    auth.role() = 'authenticated' AND (
      exists (
        select 1 from public.reports
        where id = report_id and user_id = auth.uid()
      ) OR public.is_admin()
    )
  );
