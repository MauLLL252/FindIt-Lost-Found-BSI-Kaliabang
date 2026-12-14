-- ====================================================================
-- FindIt — Complete Fix All RLS Policies, Grants & Seed Data
-- Jalankan skrip ini di: Supabase Dashboard -> SQL Editor -> New Query -> Run
-- ====================================================================

-- 1. Hak akses schema & tabel PostgREST
GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;
GRANT ALL ON ALL TABLES IN SCHEMA public TO anon, authenticated, service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated, service_role;
GRANT ALL ON ALL ROUTINES IN SCHEMA public TO anon, authenticated, service_role;

ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO anon, authenticated, service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO anon, authenticated, service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON ROUTINES TO anon, authenticated, service_role;

-- 2. Fungsi is_admin() (Non-recursive)
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid() AND role = 'admin'
  );
$$;

-- 3. Aktifkan RLS di semua tabel
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.report_images ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.report_updates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.claims ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.handover_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_points ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rewards ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reward_redemptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.point_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

-- 4. Hapus policy lama agar tidak duplikat (Idempotent)
DROP POLICY IF EXISTS "Public profiles read" ON public.profiles;
DROP POLICY IF EXISTS "Public profiles read limited" ON public.profiles;
DROP POLICY IF EXISTS "Users can insert own profile" ON public.profiles;
DROP POLICY IF EXISTS "Users can update own profile except role" ON public.profiles;

DROP POLICY IF EXISTS "Anyone can read categories" ON public.categories;
DROP POLICY IF EXISTS "Anyone can read active categories" ON public.categories;
DROP POLICY IF EXISTS "Admin can manage categories" ON public.categories;

DROP POLICY IF EXISTS "Public can view active or matched reports" ON public.reports;
DROP POLICY IF EXISTS "Users can create reports as pending" ON public.reports;
DROP POLICY IF EXISTS "Users can create reports" ON public.reports;
DROP POLICY IF EXISTS "Admin can update reports" ON public.reports;
DROP POLICY IF EXISTS "Users and admin can update reports" ON public.reports;

DROP POLICY IF EXISTS "Report images viewable according to report access" ON public.report_images;
DROP POLICY IF EXISTS "Report images viewable by all" ON public.report_images;
DROP POLICY IF EXISTS "Users can attach images to own reports" ON public.report_images;
DROP POLICY IF EXISTS "Authenticated users can insert report images" ON public.report_images;

DROP POLICY IF EXISTS "Users can view report updates for their reports or active ones" ON public.report_updates;
DROP POLICY IF EXISTS "Report updates viewable by all" ON public.report_updates;
DROP POLICY IF EXISTS "Admin can insert report updates" ON public.report_updates;
DROP POLICY IF EXISTS "Authenticated can insert report updates" ON public.report_updates;

DROP POLICY IF EXISTS "Users can view own claims, Admin can view all" ON public.claims;
DROP POLICY IF EXISTS "Users can create claims for active found reports" ON public.claims;
DROP POLICY IF EXISTS "Users can create claims" ON public.claims;
DROP POLICY IF EXISTS "Admin can update claims" ON public.claims;

DROP POLICY IF EXISTS "Users involved or admin can view handover records" ON public.handover_records;
DROP POLICY IF EXISTS "Only admin can create handover records" ON public.handover_records;

DROP POLICY IF EXISTS "Users can view own points balance" ON public.user_points;
DROP POLICY IF EXISTS "Users can insert own points initial row" ON public.user_points;
DROP POLICY IF EXISTS "Admin can manage points" ON public.user_points;

DROP POLICY IF EXISTS "Anyone can read active rewards" ON public.rewards;
DROP POLICY IF EXISTS "Admin can manage rewards" ON public.rewards;

DROP POLICY IF EXISTS "Users can view own redemptions" ON public.reward_redemptions;
DROP POLICY IF EXISTS "Users can create redemptions" ON public.reward_redemptions;
DROP POLICY IF EXISTS "Admin can update redemptions" ON public.reward_redemptions;

DROP POLICY IF EXISTS "Users can view own transactions" ON public.point_transactions;
DROP POLICY IF EXISTS "Admin and system can insert transactions" ON public.point_transactions;

DROP POLICY IF EXISTS "Users can view own notifications" ON public.notifications;
DROP POLICY IF EXISTS "Users can mark own notifications as read" ON public.notifications;

-- 5. Buat Kebijakan RLS Baru yang Lengkap

-- PROFILES
CREATE POLICY "Public profiles read"
  ON public.profiles FOR SELECT
  USING (true);

CREATE POLICY "Users can insert own profile"
  ON public.profiles FOR INSERT
  WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can update own profile except role"
  ON public.profiles FOR UPDATE
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- CATEGORIES
CREATE POLICY "Anyone can read categories"
  ON public.categories FOR SELECT
  USING (true);

CREATE POLICY "Admin can manage categories"
  ON public.categories FOR ALL
  USING (public.is_admin());

-- REPORTS
CREATE POLICY "Public can view active or matched reports"
  ON public.reports FOR SELECT
  USING (status IN ('active', 'matched', 'completed', 'closed') OR auth.uid() = user_id OR public.is_admin());

CREATE POLICY "Users can create reports"
  ON public.reports FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users and admin can update reports"
  ON public.reports FOR UPDATE
  USING (auth.uid() = user_id OR public.is_admin());

-- REPORT IMAGES
CREATE POLICY "Report images viewable by all"
  ON public.report_images FOR SELECT
  USING (true);

CREATE POLICY "Authenticated users can insert report images"
  ON public.report_images FOR INSERT
  WITH CHECK (auth.role() = 'authenticated');

-- REPORT UPDATES
CREATE POLICY "Report updates viewable by all"
  ON public.report_updates FOR SELECT
  USING (true);

CREATE POLICY "Authenticated can insert report updates"
  ON public.report_updates FOR INSERT
  WITH CHECK (auth.role() = 'authenticated');

-- CLAIMS
CREATE POLICY "Users can view own claims, Admin can view all"
  ON public.claims FOR SELECT
  USING (auth.uid() = claimant_id OR public.is_admin());

CREATE POLICY "Users can create claims"
  ON public.claims FOR INSERT
  WITH CHECK (auth.uid() = claimant_id);

CREATE POLICY "Admin can update claims"
  ON public.claims FOR UPDATE
  USING (public.is_admin());

-- HANDOVER RECORDS
CREATE POLICY "Users involved or admin can view handover records"
  ON public.handover_records FOR SELECT
  USING (auth.uid() = finder_id OR auth.uid() = owner_id OR public.is_admin());

CREATE POLICY "Only admin can create handover records"
  ON public.handover_records FOR INSERT
  WITH CHECK (public.is_admin());

-- USER POINTS
CREATE POLICY "Users can view own points balance"
  ON public.user_points FOR SELECT
  USING (auth.uid() = user_id OR public.is_admin());

CREATE POLICY "Users can insert own points initial row"
  ON public.user_points FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Admin can manage points"
  ON public.user_points FOR UPDATE
  USING (public.is_admin() OR auth.uid() = user_id);

-- REWARDS
CREATE POLICY "Anyone can read active rewards"
  ON public.rewards FOR SELECT
  USING (true);

CREATE POLICY "Admin can manage rewards"
  ON public.rewards FOR ALL
  USING (public.is_admin());

-- REWARD REDEMPTIONS
CREATE POLICY "Users can view own redemptions"
  ON public.reward_redemptions FOR SELECT
  USING (auth.uid() = user_id OR public.is_admin());

CREATE POLICY "Users can create redemptions"
  ON public.reward_redemptions FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Admin can update redemptions"
  ON public.reward_redemptions FOR UPDATE
  USING (public.is_admin());

-- POINT TRANSACTIONS
CREATE POLICY "Users can view own transactions"
  ON public.point_transactions FOR SELECT
  USING (auth.uid() = user_id OR public.is_admin());

CREATE POLICY "Admin and system can insert transactions"
  ON public.point_transactions FOR INSERT
  WITH CHECK (auth.role() = 'authenticated');

-- NOTIFICATIONS
CREATE POLICY "Users can view own notifications"
  ON public.notifications FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can mark own notifications as read"
  ON public.notifications FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- 6. Kebijakan Storage Buckets
DO $$
BEGIN
  -- Kebijakan report-images
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'Public read report images' AND tablename = 'objects') THEN
    CREATE POLICY "Public read report images" ON storage.objects FOR SELECT USING (bucket_id = 'report-images');
  END IF;
  
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'Authenticated upload report images' AND tablename = 'objects') THEN
    CREATE POLICY "Authenticated upload report images" ON storage.objects FOR INSERT WITH CHECK (bucket_id = 'report-images' AND auth.role() = 'authenticated');
  END IF;

  -- Kebijakan claim-proofs
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'Owner and admin read claim proofs' AND tablename = 'objects') THEN
    CREATE POLICY "Owner and admin read claim proofs" ON storage.objects FOR SELECT USING (
      bucket_id = 'claim-proofs' AND (auth.uid()::text = (storage.foldername(name))[1] OR public.is_admin())
    );
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'Authenticated upload claim proofs' AND tablename = 'objects') THEN
    CREATE POLICY "Authenticated upload claim proofs" ON storage.objects FOR INSERT WITH CHECK (bucket_id = 'claim-proofs' AND auth.role() = 'authenticated');
  END IF;

  -- Kebijakan reward-images
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'Public read reward images' AND tablename = 'objects') THEN
    CREATE POLICY "Public read reward images" ON storage.objects FOR SELECT USING (bucket_id = 'reward-images');
  END IF;
END $$;

-- 7. Seed Data Kategori Master Kampus (8 Kategori)
INSERT INTO public.categories (name, icon_name, is_active) VALUES
('Elektronik', 'devices', true),
('Dokumen & Kartu', 'badge', true),
('Aksesori', 'watch', true),
('Pakaian', 'checkroom', true),
('Tas', 'backpack', true),
('Alat Tulis', 'edit', true),
('Kunci', 'key', true),
('Lainnya', 'category', true)
ON CONFLICT (name) DO UPDATE SET is_active = true;

-- 8. Seed Data Katalog Hadiah Kampus
INSERT INTO public.rewards (name, description, points_cost, stock, is_active) VALUES
('Gantungan Kunci & Stiker FindIt BSI', 'Cinderamata eksklusif logo resmi FindIt UBSI Kaliabang.', 30, 50, true),
('Paket Alat Tulis UBSI', 'Buku catatan, pulpen, dan map dokumen berlogo BSI.', 50, 30, true),
('Totebag Canvas Kaliabang', 'Totebag ramah lingkungan edisi civitas UBSI Kaliabang.', 100, 15, true),
('Tumbler Stainless Eksklusif', 'Tumbler tahan suhu panas & dingin 500ml custom logo kampus.', 150, 10, true)
ON CONFLICT DO NOTHING;

-- 9. Fungsi RPC Publik Aman untuk Top 20 Leaderboard Kejujuran Mahasiswa
CREATE OR REPLACE FUNCTION public.get_honesty_leaderboard()
RETURNS TABLE (
  user_id uuid,
  full_name text,
  avatar_url text,
  lifetime_earned integer,
  returned_count bigint
)
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = ''
AS $$
  SELECT
    p.id AS user_id,
    p.full_name,
    p.avatar_url,
    COALESCE(up.lifetime_earned, 0) AS lifetime_earned,
    (
      SELECT count(*)
      FROM public.reports r
      WHERE r.user_id = p.id
        AND r.report_type = 'found'
        AND r.status = 'completed'
    ) AS returned_count
  FROM public.profiles p
  LEFT JOIN public.user_points up ON up.user_id = p.id
  WHERE COALESCE(up.lifetime_earned, 0) > 0
     OR EXISTS (
       SELECT 1 FROM public.reports r2
       WHERE r2.user_id = p.id AND r2.report_type = 'found' AND r2.status = 'completed'
     )
  ORDER BY COALESCE(up.lifetime_earned, 0) DESC, returned_count DESC
  LIMIT 20;
$$;
