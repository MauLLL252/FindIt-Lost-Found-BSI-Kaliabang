# Dokumentasi Database — FindIt BSI Kaliabang

Database **FindIt - BSI Kaliabang** menggunakan **PostgreSQL (Supabase)** dengan Row Level Security (RLS), fungsi RPC (`SECURITY DEFINER`), Trigger otomatis, Supabase Realtime, dan Database Webhook ke Edge Function FCM.

---

## 1. Entity Relationship Diagram (ERD)

```mermaid
erDiagram
    profiles ||--o{ reports : "membuat"
    categories ||--o{ reports : "mengkategorikan"
    reports ||--o{ report_images : "memiliki"
    reports ||--o{ report_updates : "riwayat status"
    reports ||--o{ claims : "diklaim via"
    reports ||--o{ handover_records : "diserahterimakan"
    claims ||--o| handover_records : "menghasilkan"
    profiles ||--|| user_points : "saldo poin"
    profiles ||--o{ point_transactions : "mutasi poin"
    profiles ||--o{ reward_redemptions : "menukar"
    rewards ||--o{ reward_redemptions : "hadiah"
    profiles ||--o{ notifications : "menerima"
    profiles ||--o{ user_push_tokens : "token FCM"
    profiles ||--o{ admin_shift_notes : "catatan shift"
```

---

## 2. Daftar Tabel (`public`)

| No | Tabel | Deskripsi |
|---|---|---|
| 1 | `profiles` | Data akun civitas & admin (`id`, `full_name`, `nim`, `jurusan`, `email`, `role`, `avatar_url`). |
| 2 | `categories` | Daftar kategori barang kampus (`Elektronik`, `Dokumen & Kartu`, `Kunci`, `Lainnya`, dll.). |
| 3 | `reports` | Laporan kehilangan (`lost`) & temuan (`found`) beserta `report_code`, `status`, `locker_code`, `secret_note`, dan `linked_report_id`. |
| 4 | `report_images` | Path gambar barang di bucket `report-images` beserta penanda `is_primary`. |
| 5 | `report_updates` | Timeline perubahan status laporan (`old_status`, `new_status`, `note`, `changed_by`, `created_at`). |
| 6 | `claims` | Pengajuan klaim barang temuan oleh mahasiswa (`proof_description`, `proof_storage_path`, `status`). |
| 7 | `handover_records` | Catatan serah terima barang di Pos BAAK (`report_id`, `claim_id`, `finder_id`, `owner_id`, `admin_id`). |
| 8 | `user_points` | Saldo poin kejujuran (`balance`) dan total poin sepanjang waktu (`lifetime_earned`) untuk leaderboard. |
| 9 | `point_transactions` | Riwayat mutasi penambahan/penukaran poin (`amount`, `type`, `description`). |
| 10 | `rewards` | Katalog cinderamata/hadiah kampus (`name`, `points_cost`, `stock`, `image_url`, `is_active`). |
| 11 | `reward_redemptions` | Kupon penukaran hadiah mahasiswa (`voucher_code`, `status`, `points_spent`). |
| 12 | `notifications` | Notifikasi in-app user (`title`, `body`, `type`, `related_report_id`, `is_read`). |
| 13 | `user_push_tokens` | Token FCM perangkat aktif per user untuk push notification saat aplikasi ditutup. |
| 14 | `admin_shift_notes` | Catatan serah terima shift antar petugas Admin Pos BAAK. |

---

## 3. Storage Buckets

| Bucket | Akses | Kegunaan |
|---|---|---|
| `report-images` | Publik (Read) | Foto barang pada laporan kehilangan maupun temuan. |
| `claim-proofs` | Privat (Signed URL) | Foto bukti kepemilikan saat mahasiswa mengajukan klaim. |
| `reward-images` | Publik (Read) | Foto cinderamata pada katalog hadiah kampus. |

---

## 4. Otomatisasi, RPC, Realtime & Push Notification

- **Row Level Security (RLS):** Seluruh tabel dilindungi RLS sehingga mahasiswa hanya dapat mengubah data miliknya sendiri, sedangkan petugas dengan `public.is_admin()` memiliki akses verifikasi & pengelolaan Pos BAAK.
- **Trigger Notifikasi (`trg_notify_user_on_report_status_change`):** Setiap perubahan `status` pada `public.reports` (`active`, `matched`, `completed`, `rejected`, `closed`) otomatis memasukkan baris ke `public.notifications`.
- **RPC Penting:**
  - `report_found_for_lost_item` — Menghubungkan laporan temuan langsung ke laporan kehilangan aktif tanpa membuat laporan ganda.
  - `admin_walkin_handover` — Serah terima langsung di loket Pos BAAK tanpa klaim online.
  - `upsert_my_push_token` & `remove_my_push_token` — Mengelola token FCM perangkat saat login/logout.
- **Realtime & FCM Webhook:**
  - Publikasi `supabase_realtime` aktif untuk sinkronisasi live UI dan notifikasi.
  - Database Webhook pada event `INSERT` di `public.notifications` memanggil Edge Function `send-push-notification` untuk mengirim push notification via **FCM v1 API**.

---

## 5. Urutan Menjalankan Migrasi SQL

Jalankan file migrasi di **Supabase SQL Editor** secara berurutan dari folder `supabase/migrations/`:

1. `20261120000001_initial_schema.sql`
2. `20261120000002_rls_and_storage.sql`
3. `20261120000003_admin_and_claims_rpc.sql`
4. `20261124000001_reward_and_leaderboard_rpc.sql`
5. `20261128000001_add_jurusan_avatar.sql`
6. `20261129000001_fix_report_images_storage.sql`
7. `20261130000001_admin_pos_features.sql`
8. `20261130000002_locker_handover_improvements.sql`
9. `20261206000001_fix_rewards_and_found_lost_flow.sql`
10. `20261206000002_sync_user_notifications.sql`
11. `20261206000003_add_fcm_push_tokens.sql`
