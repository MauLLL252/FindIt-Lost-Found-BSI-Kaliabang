# Dokumentasi Database — FindIt BSI Kaliabang

Database **FindIt - BSI Kaliabang** menggunakan **PostgreSQL (Supabase)** dengan Row Level Security (RLS), fungsi RPC (`SECURITY DEFINER`), Trigger otomatis, Supabase Realtime, dan Database Webhook ke Edge Function FCM.

---

## 1. Entity Relationship Diagram (ERD)

![ERD Database FindIt - BSI Kaliabang](images/erd_findit.jpg)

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
```

---

## 2. Penjelasan Lengkap Relasi Antar Tabel

### A. Autentikasi, Profil & Laporan (`profiles`, `categories`, `reports`)
1. **`profiles` (1) ──▶ (N) `reports`** (`reports.user_id → profiles.id`)
   - Satu civitas/mahasiswa dapat membuat banyak laporan kehilangan (`lost`) maupun titipan temuan (`found`).
2. **`categories` (1) ──▶ (N) `reports`** (`reports.category_id → categories.id`)
   - Setiap laporan dikelompokkan ke satu kategori barang (Elektronik, Dokumen & Kartu, Kunci, Lainnya, dll.).
3. **`reports` (1) ──▶ (0..1) `reports`** *(Self-Relation: `reports.linked_report_id → reports.id`)*
   - Menghubungkan laporan kehilangan dengan laporan temuan yang cocok (*matched*) oleh Admin Pos BAAK.
4. **`reports` (1) ──▶ (N) `report_images`** (`report_images.report_id → reports.id`)
   - Satu laporan dapat memiliki beberapa foto barang; satu di antaranya ditandai `is_primary = true`.
5. **`reports` (1) ──▶ (N) `report_updates`** (`report_updates.report_id → reports.id`)
   - Menyimpan seluruh riwayat perubahan status laporan (`pending` → `active` → `matched` → `completed` / `rejected` / `closed`).
   - Kolom `report_updates.changed_by → profiles.id` mencatat siapa (Admin atau penemu) yang mengubah status.

### B. Klaim & Serah Terima (`claims`, `handover_records`)
1. **`reports` (1) ──▶ (N) `claims`** (`claims.report_id → reports.id`)
   - Satu laporan temuan dapat menerima pengajuan klaim dari satu atau beberapa mahasiswa yang merasa sebagai pemilik.
2. **`profiles` (1) ──▶ (N) `claims`** (`claims.claimant_id → profiles.id`, `claims.reviewed_by → profiles.id`)
   - Mencatat mahasiswa pengaju klaim (`claimant_id`) dan Admin Pos BAAK yang memverifikasi (`reviewed_by`).
   - Terdapat constraint `unique (report_id, claimant_id)` agar satu user tidak bisa mengirim klaim ganda untuk barang yang sama.
3. **`reports` (1) ──▶ (N) `handover_records`** & **`claims` (1) ──▶ (0..1) `handover_records`**
   - Setiap serah terima barang resmi di Pos BAAK dicatat di `handover_records`, yang merujuk ke:
     - `report_id → reports.id`
     - `claim_id → claims.id` (unik `1:1` untuk klaim yang disetujui)
     - `finder_id → profiles.id` (penemu barang)
     - `owner_id → profiles.id` (pemilik sah barang)
     - `admin_id → profiles.id` (petugas BAAK yang menyerahkan)

### C. Gamifikasi Poin & Hadiah (`user_points`, `point_transactions`, `rewards`, `reward_redemptions`)
1. **`profiles` (1) ──▶ (1) `user_points`** (`user_points.user_id → profiles.id`)
   - Setiap mahasiswa memiliki tepat satu catatan saldo poin (`balance`) dan akumulasi poin kejujuran (`lifetime_earned`) untuk papan peringkat (*leaderboard*).
2. **`profiles` (1) ──▶ (N) `point_transactions`** (`point_transactions.user_id → profiles.id`)
   - Mencatat setiap mutasi poin masuk (`+10`, `+20`) maupun keluar saat penukaran hadiah.
3. **`profiles` (1) ──▶ (N) `reward_redemptions`** & **`rewards` (1) ──▶ (N) `reward_redemptions`**
   - Mahasiswa (`user_id`) menukarkan poin dengan item katalog (`reward_id`), menghasilkan kupon unik (`voucher_code`) yang statusnya divalidasi oleh Admin saat pengambilan cinderamata.

### D. Notifikasi & Push HP (`notifications`, `user_push_tokens`)
1. **`profiles` (1) ──▶ (N) `notifications`** (`notifications.user_id → profiles.id`)
   - Menyimpan notifikasi in-app milik user. Jika terkait laporan, kolom `related_report_id → reports.id` mengarah ke detail laporan tersebut.
2. **`profiles` (1) ──▶ (N) `user_push_tokens`** (`user_push_tokens.user_id → profiles.id`)
   - Menyimpan token FCM perangkat aktif user agar Edge Function `send-push-notification` dapat mengirim pop-up notifikasi ke HP saat aplikasi ditutup.

---

## 3. Daftar Tabel (`public`)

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

---

## 4. Storage Buckets & Keterkaitannya dengan Tabel

| Bucket | Akses | Terhubung ke Tabel / Kolom | Kegunaan |
|---|---|---|---|
| `report-images` | Publik (`public = true`) | `report_images.storage_path` | Menyimpan foto barang hilang/temuan serta foto profil (`avatar_url`) yang diunggah civitas. |
| `claim-proofs` | Privat (`public = false`) | `claims.proof_storage_path` | Menyimpan foto bukti kepemilikan saat pengajuan klaim. Hanya dapat diakses oleh pengaju & Admin melalui **Signed URL**. |
| `reward-images` | Publik (`public = true`) | `rewards.image_url` | Menyimpan foto produk cinderamata/hadiah kampus untuk katalog user dan manajemen stok admin. |

---

## 5. Otomatisasi, RPC, Realtime & Push Notification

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

## 6. Urutan Menjalankan Migrasi SQL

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
