-- Migration: Tutup otomatis pengajuan klaim pending lainnya ketika barang
-- sudah diverifikasi cocok (matched) atau selesai diserahterimakan (completed/closed).

CREATE OR REPLACE FUNCTION public.auto_close_other_pending_claims()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_closed RECORD;
  v_note TEXT := 'Barang telah berhasil diverifikasi dan dikembalikan kepada pemilik sah.';
BEGIN
  IF NEW.status IS NOT DISTINCT FROM OLD.status THEN
    RETURN NEW;
  END IF;

  IF lower(NEW.status::TEXT) NOT IN ('matched', 'completed', 'closed') THEN
    RETURN NEW;
  END IF;

  -- Jika status 'matched', hanya tutup klaim pending lainnya apabila SUDAH ada klaim yang approved/completed
  IF lower(NEW.status::TEXT) = 'matched' AND NOT EXISTS (
    SELECT 1
    FROM public.claims c
    WHERE c.report_id = NEW.id
      AND c.status IN ('approved', 'completed')
  ) THEN
    RETURN NEW;
  END IF;

  -- Tutup semua klaim yang masih pending pada laporan ini, kecuali jika ada klaim yang sudah approved
  FOR v_closed IN
    UPDATE public.claims
    SET
      status = 'rejected',
      admin_note = COALESCE(NULLIF(trim(admin_note), ''), v_note),
      reviewed_at = COALESCE(reviewed_at, NOW()),
      updated_at = NOW()
    WHERE report_id = NEW.id
      AND status = 'pending'
    RETURNING id, claimant_id
  LOOP
    INSERT INTO public.notifications (
      user_id, title, body, type, related_report_id, created_at
    ) VALUES (
      v_closed.claimant_id,
      'Pengajuan Klaim Ditutup • ' || COALESCE(NULLIF(trim(NEW.report_code), ''), 'FINDIT'),
      'Barang "' || COALESCE(NULLIF(trim(NEW.item_name), ''), 'Barang') ||
        '" telah berhasil diverifikasi dan dicocokkan dengan pemilik sahnya oleh Pos BAAK.',
      'claim_closed',
      NEW.id,
      NOW()
    );
  END LOOP;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_auto_close_other_pending_claims ON public.reports;
CREATE TRIGGER trg_auto_close_other_pending_claims
  AFTER UPDATE OF status ON public.reports
  FOR EACH ROW
  EXECUTE FUNCTION public.auto_close_other_pending_claims();
