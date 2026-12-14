-- ====================================================================
-- FindIt — Fix Register / Trigger & Profile Creation Issues
-- Jalankan skrip ini di: Supabase Dashboard -> SQL Editor -> New Query -> Run
-- ====================================================================

-- 1. Pastikan trigger handle_new_user sudah ada dan aman
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  -- Buat profil user baru secara otomatis
  INSERT INTO public.profiles (id, full_name, email, nim, role)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data ->> 'full_name', 'Pengguna Baru'),
    COALESCE(NEW.email, ''),
    NULLIF(TRIM(COALESCE(NEW.raw_user_meta_data ->> 'nim', '')), ''),
    'user'
  )
  ON CONFLICT (id) DO UPDATE
    SET
      full_name = COALESCE(EXCLUDED.full_name, public.profiles.full_name),
      email     = COALESCE(EXCLUDED.email, public.profiles.email),
      nim       = COALESCE(EXCLUDED.nim, public.profiles.nim),
      updated_at = now();

  -- Buat baris poin awal
  INSERT INTO public.user_points (user_id, balance, lifetime_earned)
  VALUES (NEW.id, 0, 0)
  ON CONFLICT (user_id) DO NOTHING;

  RETURN NEW;
EXCEPTION
  WHEN OTHERS THEN
    -- Jangan gagalkan signup karena masalah trigger profil
    RAISE WARNING 'handle_new_user error (non-fatal): %', SQLERRM;
    RETURN NEW;
END;
$$;

-- 2. Pasang ulang trigger agar terpakai
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();

-- 3. Pastikan ada INSERT policy untuk profiles (service_role buat via trigger)
DROP POLICY IF EXISTS "Service role can insert profiles" ON public.profiles;
-- (Trigger SECURITY DEFINER sudah bisa bypass RLS; tidak perlu policy tambahan)

-- 4. Tambahkan kolom nim jika belum ada (aman jika sudah ada)
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS nim text;

-- 5. Pastikan unique index nim hanya untuk non-null
DROP INDEX IF EXISTS profiles_nim_unique;
CREATE UNIQUE INDEX IF NOT EXISTS profiles_nim_unique
  ON public.profiles(nim)
  WHERE nim IS NOT NULL;

-- 6. Update profil user yang sudah daftar tapi nim-nya belum tersimpan
-- (Jalankan manual setelah daftar jika diperlukan)
-- UPDATE public.profiles SET nim = '12345678' WHERE id = '<user-uuid>';

-- ====================================================================
-- VERIFIKASI (opsional, run setelah script di atas)
-- ====================================================================
-- SELECT * FROM public.profiles ORDER BY created_at DESC LIMIT 10;
-- SELECT * FROM public.user_points ORDER BY user_id DESC LIMIT 10;
