-- ====================================================================
-- FindIt — Rewards, Redemption, and Leaderboard RPC Functions & Seeds
-- File: supabase/migrations/20261124000001_reward_and_leaderboard_rpc.sql
-- ====================================================================

-- 1. Seed Default Campus Rewards if table is empty
INSERT INTO public.rewards (id, name, description, points_cost, stock, is_active)
VALUES
  (
    '00000000-0000-0000-0000-000000000001',
    'Gantungan Kunci & Stiker FindIt UBSI',
    'Merchandise resmi FindIt BSI Kaliabang untuk tas dan helm Anda.',
    50,
    30,
    true
  ),
  (
    '00000000-0000-0000-0000-000000000002',
    'Paket Alat Tulis UBSI (Pulpen & Buku Catatan)',
    'Set alat tulis perkuliahan lengkap untuk kegiatan belajar di kampus.',
    100,
    20,
    true
  ),
  (
    '00000000-0000-0000-0000-000000000003',
    'Totebag Canvas Eksklusif UBSI Kaliabang',
    'Tas jinjing kanvas tebal dan ramah lingkungan berlogo UBSI Kaliabang.',
    200,
    15,
    true
  ),
  (
    '00000000-0000-0000-0000-000000000004',
    'Tumbler Stainless Steel FindIt 500ml',
    'Botol minum tahan panas dan dingin edisi terbatas penjaga integritas kampus.',
    250,
    10,
    true
  )
ON CONFLICT (id) DO NOTHING;

-- 2. Function: Mahasiswa Melakukan Penukaran Hadiah (Atomic Redemption)
CREATE OR REPLACE FUNCTION public.redeem_reward(
  p_reward_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_reward RECORD;
  v_user_points RECORD;
  v_redemption_code TEXT;
  v_redemption_id UUID;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Pengguna belum terautentikasi.';
  END IF;

  -- 1. Kunci baris reward untuk mencegah race condition stok
  SELECT * INTO v_reward FROM public.rewards WHERE id = p_reward_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Hadiah tidak ditemukan.';
  END IF;

  IF NOT v_reward.is_active THEN
    RAISE EXCEPTION 'Hadiah ini sedang tidak aktif.';
  END IF;

  IF v_reward.stock <= 0 THEN
    RAISE EXCEPTION 'Maaf, stok hadiah ini telah habis.';
  END IF;

  -- 2. Kunci baris user_points untuk validasi saldo
  SELECT * INTO v_user_points FROM public.user_points WHERE user_id = v_user_id FOR UPDATE;
  IF NOT FOUND OR v_user_points.balance < v_reward.points_cost THEN
    RAISE EXCEPTION 'Saldo poin tidak mencukupi untuk menukar hadiah ini.';
  END IF;

  -- 3. Kurangi stok hadiah
  UPDATE public.rewards
  SET stock = stock - 1, updated_at = now()
  WHERE id = p_reward_id;

  -- 4. Kurangi saldo poin user
  UPDATE public.user_points
  SET balance = balance - v_reward.points_cost, updated_at = now()
  WHERE user_id = v_user_id;

  -- 5. Buat kode penukaran unik (misal RWD-KLA-XXXX)
  v_redemption_code := 'RWD-KLA-' || upper(substr(md5(random()::text || clock_timestamp()::text), 1, 6));

  -- 6. Insert data reward_redemptions
  INSERT INTO public.reward_redemptions (
    redemption_code,
    user_id,
    reward_id,
    points_spent,
    status
  )
  VALUES (
    v_redemption_code,
    v_user_id,
    p_reward_id,
    v_reward.points_cost,
    'pending'
  )
  RETURNING id INTO v_redemption_id;

  -- 7. Catat mutasi poin negatif di point_transactions
  INSERT INTO public.point_transactions (
    user_id,
    redemption_id,
    transaction_type,
    points,
    description,
    created_by
  )
  VALUES (
    v_user_id,
    v_redemption_id,
    'redeem',
    -v_reward.points_cost,
    'Penukaran hadiah: ' || v_reward.name || ' (Kode: ' || v_redemption_code || ')',
    v_user_id
  );

  RETURN jsonb_build_object(
    'success', true,
    'redemption_id', v_redemption_id,
    'redemption_code', v_redemption_code,
    'reward_name', v_reward.name,
    'points_spent', v_reward.points_cost,
    'remaining_balance', v_user_points.balance - v_reward.points_cost
  );
END;
$$;

-- 3. Function: Admin Memvalidasi & Menyerahkan Hadiah (Fulfillment)
CREATE OR REPLACE FUNCTION public.admin_fulfill_redemption(
  p_redemption_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
  v_redemption RECORD;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = v_admin_id AND role = 'admin') THEN
    RAISE EXCEPTION 'Akses ditolak: Hanya administrator yang dapat memvalidasi penukaran hadiah.';
  END IF;

  SELECT * INTO v_redemption FROM public.reward_redemptions WHERE id = p_redemption_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Data penukaran tidak ditemukan.';
  END IF;

  IF v_redemption.status <> 'pending' THEN
    RAISE EXCEPTION 'Hanya penukaran berstatus pending yang dapat diserahkan.';
  END IF;

  UPDATE public.reward_redemptions
  SET
    status = 'fulfilled',
    processed_by = v_admin_id,
    processed_at = now(),
    updated_at = now()
  WHERE id = p_redemption_id;

  RETURN jsonb_build_object(
    'success', true,
    'redemption_id', p_redemption_id,
    'status', 'fulfilled'
  );
END;
$$;

-- 4. Function: Admin Membatalkan Penukaran Hadiah (Cancel & Refund)
CREATE OR REPLACE FUNCTION public.admin_cancel_redemption(
  p_redemption_id UUID,
  p_reason TEXT DEFAULT 'Dibatalkan oleh admin di loket kampus.'
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
  v_redemption RECORD;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = v_admin_id AND role = 'admin') THEN
    RAISE EXCEPTION 'Akses ditolak: Hanya administrator yang dapat membatalkan penukaran hadiah.';
  END IF;

  SELECT * INTO v_redemption FROM public.reward_redemptions WHERE id = p_redemption_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Data penukaran tidak ditemukan.';
  END IF;

  IF v_redemption.status <> 'pending' THEN
    RAISE EXCEPTION 'Hanya penukaran berstatus pending yang dapat dibatalkan.';
  END IF;

  -- 1. Kembalikan stok hadiah
  UPDATE public.rewards
  SET stock = stock + 1, updated_at = now()
  WHERE id = v_redemption.reward_id;

  -- 2. Kembalikan saldo poin user
  UPDATE public.user_points
  SET balance = balance + v_redemption.points_spent, updated_at = now()
  WHERE user_id = v_redemption.user_id;

  -- 3. Catat transaksi refund
  INSERT INTO public.point_transactions (
    user_id,
    redemption_id,
    transaction_type,
    points,
    description,
    created_by
  )
  VALUES (
    v_redemption.user_id,
    p_redemption_id,
    'refund',
    v_redemption.points_spent,
    'Pengembalian poin (Refund kupon ' || v_redemption.redemption_code || '): ' || COALESCE(p_reason, ''),
    v_admin_id
  );

  -- 4. Ubah status penukaran menjadi cancelled
  UPDATE public.reward_redemptions
  SET
    status = 'cancelled',
    processed_by = v_admin_id,
    processed_at = now(),
    updated_at = now()
  WHERE id = p_redemption_id;

  RETURN jsonb_build_object(
    'success', true,
    'redemption_id', p_redemption_id,
    'status', 'cancelled'
  );
END;
$$;
