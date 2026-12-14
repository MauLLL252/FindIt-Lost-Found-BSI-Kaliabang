-- Migration: Tabel & RPC penyimpanan FCM Push Token perangkat user
-- agar server (Edge Function) dapat mengirim push notification ke HP saat app ditutup.

CREATE TABLE IF NOT EXISTS public.user_push_tokens (
  token TEXT PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  platform TEXT NOT NULL DEFAULT 'android',
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS user_push_tokens_user_idx
  ON public.user_push_tokens(user_id);

ALTER TABLE public.user_push_tokens ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view own push tokens" ON public.user_push_tokens;
CREATE POLICY "Users can view own push tokens"
  ON public.user_push_tokens FOR SELECT
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can delete own push tokens" ON public.user_push_tokens;
CREATE POLICY "Users can delete own push tokens"
  ON public.user_push_tokens FOR DELETE
  USING (auth.uid() = user_id);

-- RPC SECURITY DEFINER: saat user berganti akun di HP yang sama, token otomatis berpindah ke akun aktif
CREATE OR REPLACE FUNCTION public.upsert_my_push_token(
  p_token TEXT,
  p_platform TEXT DEFAULT 'android'
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid UUID := auth.uid();
BEGIN
  IF v_uid IS NULL OR p_token IS NULL OR trim(p_token) = '' THEN
    RETURN;
  END IF;

  INSERT INTO public.user_push_tokens (token, user_id, platform, updated_at)
  VALUES (trim(p_token), v_uid, COALESCE(NULLIF(trim(p_platform), ''), 'android'), NOW())
  ON CONFLICT (token) DO UPDATE
  SET user_id = EXCLUDED.user_id,
      platform = EXCLUDED.platform,
      updated_at = NOW();
END;
$$;

GRANT EXECUTE ON FUNCTION public.upsert_my_push_token(TEXT, TEXT) TO authenticated;

CREATE OR REPLACE FUNCTION public.remove_my_push_token(p_token TEXT)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid UUID := auth.uid();
BEGIN
  IF v_uid IS NULL OR p_token IS NULL OR trim(p_token) = '' THEN
    RETURN;
  END IF;

  DELETE FROM public.user_push_tokens
  WHERE token = trim(p_token)
    AND user_id = v_uid;
END;
$$;

GRANT EXECUTE ON FUNCTION public.remove_my_push_token(TEXT) TO authenticated;
