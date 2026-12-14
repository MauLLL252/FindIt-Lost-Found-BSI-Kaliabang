-- Migration: Sinkronisasi otomatis notifikasi in-app user saat status laporan berubah
-- agar isi daftar notifikasi di aplikasi selalu sama persis dengan notifikasi HP FindIt.

-- 1. Kebijakan tambahan agar Admin dapat mengelola notifikasi bila diperlukan
DROP POLICY IF EXISTS "Admin can manage notifications" ON public.notifications;
CREATE POLICY "Admin can manage notifications"
  ON public.notifications FOR ALL
  USING (public.is_admin());

-- 2. Trigger otomatis saat status laporan berubah (pending -> active/rejected, active -> matched/completed/closed, dll.)
CREATE OR REPLACE FUNCTION public.notify_user_on_report_status_change()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_code TEXT;
  v_item TEXT;
  v_is_lost BOOLEAN;
  v_status TEXT;
  v_title TEXT;
  v_body TEXT;
  v_type TEXT;
BEGIN
  IF NEW.status IS NOT DISTINCT FROM OLD.status THEN
    RETURN NEW;
  END IF;

  v_status := lower(NEW.status::TEXT);
  IF v_status = 'pending' THEN
    RETURN NEW;
  END IF;

  v_code := COALESCE(NULLIF(trim(NEW.report_code), ''), 'FINDIT');
  v_item := COALESCE(NULLIF(trim(NEW.item_name), ''), 'Barang');
  v_is_lost := (lower(COALESCE(NEW.report_type::TEXT, 'lost')) = 'lost');
  v_type := 'report_' || v_status;

  -- Hindari duplikasi jika RPC report_found_for_lost_item baru saja membuat notif report_matched
  IF v_status = 'matched' AND EXISTS (
    SELECT 1
    FROM public.notifications n
    WHERE n.user_id = NEW.user_id
      AND n.related_report_id = NEW.id
      AND n.type = 'report_matched'
      AND n.created_at >= NOW() - INTERVAL '5 seconds'
  ) THEN
    RETURN NEW;
  END IF;

  CASE v_status
    WHEN 'active' THEN
      IF v_is_lost THEN
        v_title := 'Laporan Kehilangan Aktif • ' || v_code;
        v_body := 'Laporan "' || v_item || '" telah diverifikasi Pos BAAK dan kini sedang dicari bersama civitas kampus.';
      ELSE
        v_title := 'Titipan Temuan Tayang • ' || v_code;
        v_body := 'Barang temuan "' || v_item || '" telah diterima Pos BAAK dan siap diklaim pemiliknya. (+10 Poin Kejujuran)';
      END IF;
    WHEN 'matched' THEN
      IF v_is_lost THEN
        v_title := 'Kabar Baik! Barang Anda Ditemukan • ' || v_code;
        v_body := '"' || v_item || '" sudah ditemukan atau cocok dengan data Pos BAAK. Segera cek progres & konfirmasi di Pos BAAK Lt. 1!';
      ELSE
        v_title := 'Ada Pengaju Klaim / Kecocokan • ' || v_code;
        v_body := 'Barang temuan "' || v_item || '" sedang dalam proses pencocokan oleh petugas Pos BAAK.';
      END IF;
    WHEN 'completed' THEN
      IF v_is_lost THEN
        v_title := 'Barang Kembali & Kasus Selesai • ' || v_code;
        v_body := 'Alhamdulillah! Serah terima "' || v_item || '" telah selesai dicatat oleh Pos BAAK.';
      ELSE
        v_title := 'Serah Terima Selesai • ' || v_code;
        v_body := 'Terima kasih atas kejujuran Anda! "' || v_item || '" telah kembali ke pemiliknya. (+20 Poin Kejujuran)';
      END IF;
    WHEN 'rejected' THEN
      v_title := 'Laporan Perlu Perbaikan • ' || v_code;
      v_body := 'Laporan "' || v_item || '" belum dapat disetujui Pos BAAK. Silakan cek catatan petugas di detail laporan.';
    WHEN 'closed' THEN
      v_title := 'Kasus Laporan Ditutup • ' || v_code;
      v_body := 'Laporan "' || v_item || '" telah ditutup oleh Pos BAAK Kaliabang.';
    ELSE
      v_title := 'Pembaruan Status Laporan • ' || v_code;
      v_body := 'Status laporan "' || v_item || '" diperbarui menjadi ' || v_status || '.';
  END CASE;

  INSERT INTO public.notifications (
    user_id, title, body, type, related_report_id, created_at
  ) VALUES (
    NEW.user_id, v_title, v_body, v_type, NEW.id, NOW()
  );

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_notify_user_on_report_status_change ON public.reports;
CREATE TRIGGER trg_notify_user_on_report_status_change
  AFTER UPDATE OF status ON public.reports
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_user_on_report_status_change();

-- Pastikan tabel notifications aktif pada publikasi Realtime
DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
