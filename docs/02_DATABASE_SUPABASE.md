# 02 — DATABASE & SUPABASE SPECIFICATION
## FindIt — Lost & Found BSI Kaliabang

**Backend:** Supabase (PostgreSQL, Auth, Storage, Realtime)  
**Client:** Flutter  
**Dokumen:** Rancangan database, aturan akses, dan SQL awal.

---

## 1. Prinsip rancangan

1. Satu tabel `reports` menyimpan laporan kehilangan dan barang temuan. Pembeda menggunakan `report_type` (`lost` atau `found`).
2. Semua identitas autentikasi berasal dari `auth.users`; data profil tambahan disimpan di `profiles`.
3. Role awal: `user` dan `admin`. Pembuatan/perubahan role admin hanya boleh melalui proses tepercaya (SQL dashboard/secure server), bukan dari aplikasi user.
4. Perubahan status harus dicatat di `report_updates`.
5. Bukti klaim tidak boleh dapat dibaca publik.
6. Poin tidak boleh ditentukan oleh nilai yang dikirim client Flutter. Poin diberikan melalui fungsi database yang hanya dapat dipanggil admin / proses tepercaya.
7. Hadiah ditebus di kampus; tidak ada pembayaran, pengiriman, atau marketplace.
8. Semua tabel memakai UUID dan timestamp.

## 2. ERD ringkas

```mermaid
erDiagram
  auth_users ||--|| profiles : has
  profiles ||--o{ reports : creates
  categories ||--o{ reports : categorizes
  reports ||--o{ report_images : contains
  reports ||--o{ report_updates : tracks
  reports ||--o{ claims : receives
  profiles ||--o{ claims : submits
  claims ||--o| handover_records : resolved_by
  profiles ||--o{ handover_records : confirms
  profiles ||--|| user_points : owns
  profiles ||--o{ point_transactions : earns
  reports ||--o{ point_transactions : source
  rewards ||--o{ reward_redemptions : redeemed
  profiles ||--o{ reward_redemptions : requests
```

## 3. Tabel

### `profiles`
Profil tambahan pengguna.
- `id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE`
- `full_name TEXT NOT NULL`
- `nim TEXT UNIQUE`
- `email TEXT`
- `avatar_url TEXT`
- `role TEXT NOT NULL DEFAULT 'user'` — `user` / `admin`
- `created_at`, `updated_at TIMESTAMPTZ`

### `categories`
Master kategori barang.
- `id UUID PRIMARY KEY`
- `name TEXT UNIQUE NOT NULL`
- `icon_name TEXT`
- `is_active BOOLEAN DEFAULT TRUE`
- `created_at TIMESTAMPTZ`

Kategori awal: Elektronik, Dokumen & Kartu, Aksesori, Pakaian, Tas, Alat Tulis, Kunci, Lainnya.

### `reports`
Data laporan utama.
- `id UUID PRIMARY KEY`
- `report_code TEXT UNIQUE NOT NULL` — kode tampilan, misalnya `FND-2026-00001`
- `user_id UUID REFERENCES profiles(id)`
- `report_type TEXT CHECK IN ('lost','found')`
- `item_name TEXT NOT NULL`
- `category_id UUID REFERENCES categories(id)`
- `description TEXT NOT NULL`
- `location TEXT NOT NULL`
- `incident_at TIMESTAMPTZ NOT NULL`
- `status TEXT CHECK IN ('pending','active','matched','completed','rejected','closed')`
- `admin_note TEXT` — catatan moderasi; jangan tampilkan semua catatan internal ke publik
- `verified_by UUID REFERENCES profiles(id)`
- `verified_at TIMESTAMPTZ`
- `search_started_at TIMESTAMPTZ` — diisi saat laporan kehilangan disetujui
- `completed_at TIMESTAMPTZ`
- `created_at`, `updated_at TIMESTAMPTZ`

Aturan:
- User hanya dapat membuat laporan dengan `status='pending'`.
- User tidak boleh mengubah `verified_by`, `verified_at`, `status`, `search_started_at`, `completed_at`, atau `admin_note`.
- Laporan publik hanya menampilkan status `active` atau `matched` dan data yang aman.
- Untuk laporan `found`, foto sangat dianjurkan. Jangan tampilkan ciri rahasia yang diperlukan untuk validasi pemilik.

### `report_images`
- `id UUID PRIMARY KEY`
- `report_id UUID REFERENCES reports(id) ON DELETE CASCADE`
- `storage_path TEXT NOT NULL`
- `is_primary BOOLEAN DEFAULT FALSE`
- `created_at TIMESTAMPTZ`

Simpan path Storage, bukan file binary di PostgreSQL.

### `report_updates`
Riwayat perubahan status.
- `id UUID PRIMARY KEY`
- `report_id UUID REFERENCES reports(id) ON DELETE CASCADE`
- `old_status TEXT`
- `new_status TEXT NOT NULL`
- `note TEXT`
- `changed_by UUID REFERENCES profiles(id)`
- `created_at TIMESTAMPTZ`

Setiap perubahan status oleh admin harus membuat satu baris riwayat. User boleh membaca riwayat laporan miliknya; publik hanya boleh melihat update yang aman.

### `claims`
Pengajuan klaim kepemilikan atas laporan barang temuan.
- `id UUID PRIMARY KEY`
- `report_id UUID REFERENCES reports(id)`
- `claimant_id UUID REFERENCES profiles(id)`
- `proof_description TEXT NOT NULL`
- `proof_storage_path TEXT` — bukti privat opsional
- `status TEXT CHECK IN ('pending','approved','rejected','completed')`
- `admin_note TEXT`
- `reviewed_by UUID REFERENCES profiles(id)`
- `reviewed_at TIMESTAMPTZ`
- `created_at`, `updated_at TIMESTAMPTZ`

Aturan:
- Hanya pemilik akun yang dapat membuat klaim.
- Klaim hanya dapat dibuat pada laporan `found` yang `active` atau `matched`.
- User tidak boleh menyetujui klaimnya sendiri.
- Untuk versi awal, satu klaim aktif per pengguna per laporan. Admin memutuskan klaim yang sah.

### `handover_records`
Konfirmasi pengembalian barang.
- `id UUID PRIMARY KEY`
- `report_id UUID REFERENCES reports(id)`
- `claim_id UUID UNIQUE REFERENCES claims(id)`
- `finder_id UUID REFERENCES profiles(id)`
- `owner_id UUID REFERENCES profiles(id)`
- `admin_id UUID REFERENCES profiles(id)`
- `handover_at TIMESTAMPTZ`
- `confirmation_note TEXT`
- `created_at TIMESTAMPTZ`

Hanya admin yang dapat membuat record serah terima dan menandai laporan/claim selesai.

### `user_points`
Saldo poin per pengguna.
- `user_id UUID PRIMARY KEY REFERENCES profiles(id)`
- `balance INTEGER NOT NULL DEFAULT 0 CHECK (balance >= 0)`
- `lifetime_earned INTEGER NOT NULL DEFAULT 0`
- `updated_at TIMESTAMPTZ`

### `point_transactions`
Ledger seluruh perubahan poin.
- `id UUID PRIMARY KEY`
- `user_id UUID REFERENCES profiles(id)`
- `report_id UUID REFERENCES reports(id)`
- `redemption_id UUID` — relasi opsional ke penukaran
- `transaction_type TEXT CHECK IN ('earn_report_verified','earn_returned','redeem','refund')`
- `points INTEGER NOT NULL` — positif untuk perolehan/refund, negatif untuk penukaran
- `description TEXT`
- `created_by UUID REFERENCES profiles(id)`
- `created_at TIMESTAMPTZ`

Gunakan unique constraint/idempotency key yang mencegah pemberian poin berulang untuk event laporan yang sama. Contoh: hanya satu `earn_report_verified` dan satu `earn_returned` per report/user.

### `rewards`
Katalog hadiah.
- `id UUID PRIMARY KEY`
- `name TEXT NOT NULL`
- `description TEXT`
- `image_path TEXT`
- `points_cost INTEGER NOT NULL CHECK (points_cost > 0)`
- `stock INTEGER NOT NULL DEFAULT 0 CHECK (stock >= 0)`
- `is_active BOOLEAN DEFAULT TRUE`
- `created_at`, `updated_at TIMESTAMPTZ`

Hadiah awal contoh: stiker, paket alat tulis, totebag, tumbler. Harga poin dan stok adalah konfigurasi admin, bukan nilai permanen.

### `reward_redemptions`
- `id UUID PRIMARY KEY`
- `redemption_code TEXT UNIQUE NOT NULL`
- `user_id UUID REFERENCES profiles(id)`
- `reward_id UUID REFERENCES rewards(id)`
- `points_spent INTEGER NOT NULL`
- `status TEXT CHECK IN ('pending','fulfilled','cancelled')`
- `processed_by UUID REFERENCES profiles(id)`
- `processed_at TIMESTAMPTZ`
- `created_at`, `updated_at TIMESTAMPTZ`

Saat penukaran dibuat, sistem harus secara atomik memeriksa saldo dan stok, mengurangi saldo dan stok, membuat redemption, serta mencatat transaksi poin negatif. Jika dibatalkan, admin harus melakukan refund satu kali dan mengembalikan stok sesuai kebijakan.

### `notifications` (opsional tetapi direkomendasikan)
- `id UUID PRIMARY KEY`
- `user_id UUID REFERENCES profiles(id)`
- `title TEXT NOT NULL`
- `body TEXT NOT NULL`
- `type TEXT NOT NULL`
- `related_report_id UUID REFERENCES reports(id)`
- `is_read BOOLEAN DEFAULT FALSE`
- `created_at TIMESTAMPTZ`

Notifikasi in-app cukup untuk versi awal. Push notification dapat ditambahkan kemudian.

## 4. SQL migration awal

> Jalankan di Supabase SQL Editor pada project baru. Tinjau dan uji di development sebelum produksi.

```sql
create extension if not exists pgcrypto;

create type public.app_role as enum ('user', 'admin');
create type public.report_type as enum ('lost', 'found');
create type public.report_status as enum
  ('pending', 'active', 'matched', 'completed', 'rejected', 'closed');
create type public.claim_status as enum
  ('pending', 'approved', 'rejected', 'completed');
create type public.redemption_status as enum
  ('pending', 'fulfilled', 'cancelled');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  nim text unique,
  email text,
  avatar_url text,
  role public.app_role not null default 'user',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  icon_name text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.reports (
  id uuid primary key default gen_random_uuid(),
  report_code text unique,
  user_id uuid not null references public.profiles(id),
  report_type public.report_type not null,
  item_name text not null,
  category_id uuid references public.categories(id),
  description text not null,
  location text not null,
  incident_at timestamptz not null,
  status public.report_status not null default 'pending',
  admin_note text,
  verified_by uuid references public.profiles(id),
  verified_at timestamptz,
  search_started_at timestamptz,
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.report_images (
  id uuid primary key default gen_random_uuid(),
  report_id uuid not null references public.reports(id) on delete cascade,
  storage_path text not null,
  is_primary boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.report_updates (
  id uuid primary key default gen_random_uuid(),
  report_id uuid not null references public.reports(id) on delete cascade,
  old_status text,
  new_status text not null,
  note text,
  changed_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);

create table public.claims (
  id uuid primary key default gen_random_uuid(),
  report_id uuid not null references public.reports(id),
  claimant_id uuid not null references public.profiles(id),
  proof_description text not null,
  proof_storage_path text,
  status public.claim_status not null default 'pending',
  admin_note text,
  reviewed_by uuid references public.profiles(id),
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (report_id, claimant_id)
);

create table public.handover_records (
  id uuid primary key default gen_random_uuid(),
  report_id uuid not null references public.reports(id),
  claim_id uuid not null unique references public.claims(id),
  finder_id uuid not null references public.profiles(id),
  owner_id uuid not null references public.profiles(id),
  admin_id uuid not null references public.profiles(id),
  handover_at timestamptz not null default now(),
  confirmation_note text,
  created_at timestamptz not null default now()
);

create table public.user_points (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  balance integer not null default 0 check (balance >= 0),
  lifetime_earned integer not null default 0 check (lifetime_earned >= 0),
  updated_at timestamptz not null default now()
);

create table public.rewards (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  description text,
  image_path text,
  points_cost integer not null check (points_cost > 0),
  stock integer not null default 0 check (stock >= 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.reward_redemptions (
  id uuid primary key default gen_random_uuid(),
  redemption_code text unique not null,
  user_id uuid not null references public.profiles(id),
  reward_id uuid not null references public.rewards(id),
  points_spent integer not null check (points_spent > 0),
  status public.redemption_status not null default 'pending',
  processed_by uuid references public.profiles(id),
  processed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.point_transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id),
  report_id uuid references public.reports(id),
  redemption_id uuid references public.reward_redemptions(id),
  transaction_type text not null check (transaction_type in
    ('earn_report_verified', 'earn_returned', 'redeem', 'refund')),
  points integer not null check (points <> 0),
  description text,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);

create unique index one_report_verified_reward
on public.point_transactions(user_id, report_id, transaction_type)
where transaction_type = 'earn_report_verified';

create unique index one_report_returned_reward
on public.point_transactions(user_id, report_id, transaction_type)
where transaction_type = 'earn_returned';

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  body text not null,
  type text not null,
  related_report_id uuid references public.reports(id),
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create index reports_public_browse_idx
  on public.reports(status, report_type, created_at desc);
create index reports_user_idx on public.reports(user_id, created_at desc);
create index claims_report_idx on public.claims(report_id, status);
create index notifications_user_idx
  on public.notifications(user_id, created_at desc);
create index leaderboard_points_idx
  on public.user_points(balance desc);
```

## 5. Trigger profil otomatis

Buat profil saat user mendaftar. Pastikan metadata yang berasal dari registrasi tidak dapat menentukan role admin.

```sql
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name, email, role)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', 'Pengguna'),
    new.email,
    'user'
  );

  insert into public.user_points (user_id, balance, lifetime_earned)
  values (new.id, 0, 0);

  return new;
end;
$$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute procedure public.handle_new_user();
```

## 6. Aturan poin yang disarankan

- Laporan barang temuan disetujui admin: +10 poin kepada finder.
- Barang berhasil dikembalikan dan dikonfirmasi admin: +20 poin tambahan kepada finder.
- Total maksimum: 30 poin per barang temuan yang benar-benar diselesaikan.
- Poin hanya diberikan satu kali untuk tiap event.
- Laporan yang ditolak tidak mendapat poin.
- User tidak boleh mengubah saldo atau menulis transaksi poin secara langsung.
- Jangan memberi poin untuk laporan kehilangan yang dibuat oleh pemilik.

Implementasi final pemberian poin harus berupa PostgreSQL function `SECURITY DEFINER` dengan pemeriksaan role admin, validasi status, dan transaksi atomik. Jangan membuat RPC yang menerima `user_id` dan jumlah poin bebas dari client.

## 7. Leaderboard

Leaderboard sederhana dapat dihitung dari `handover_records`:
- Bulan ini: jumlah serah terima dengan `handover_at` dalam bulan berjalan, dikelompokkan berdasarkan `finder_id`.
- Sepanjang masa: jumlah seluruh serah terima per `finder_id`.
- Urutkan menurun berdasarkan jumlah pengembalian.
- Tampilkan nama publik yang aman dan jumlah barang.
- Jangan gunakan NIM atau email sebagai label publik.

Leaderboard tidak memerlukan tabel tersendiri untuk versi awal. Query harus hanya menghitung handover yang sah.

## 8. Reward redemption

Contoh hadiah awal (admin dapat mengubah):
- Stiker: 50 poin.
- Paket alat tulis: 100 poin.
- Totebag: 200 poin.
- Tumbler: 250 poin.

Nilai tersebut hanya seed/contoh. Sesuaikan dengan ketersediaan dan anggaran.

Proses penukaran harus atomik:
1. Pastikan user terautentikasi.
2. Kunci baris reward dan saldo user.
3. Pastikan hadiah aktif, stok > 0, dan saldo cukup.
4. Kurangi saldo dan stok.
5. Buat kode penukaran unik dan redemption berstatus `pending`.
6. Catat transaksi poin negatif.
7. Admin mengubah menjadi `fulfilled` ketika hadiah diserahkan.
8. Jika pembatalan disetujui admin, refund dan stok harus dikembalikan tepat satu kali.

## 9. Supabase Storage

Buat bucket:
- `report-images` — foto laporan.
- `claim-proofs` — bukti kepemilikan privat.
- `reward-images` — gambar katalog hadiah.

Rekomendasi:
- `claim-proofs` private.
- Foto laporan boleh ditampilkan melalui signed URL atau policy baca yang sesuai.
- Batasi ukuran dan MIME type (JPEG, PNG, WebP).
- Buat nama file acak, jangan memakai nama asli file sebagai identitas.
- Hanya pemilik laporan/admin yang boleh mengunggah atau menghapus foto laporan sesuai policy.
- Bukti klaim hanya dapat dibaca claimant terkait dan admin.

## 10. RLS — rancangan kebijakan

Aktifkan RLS pada semua tabel yang terekspos melalui API. Kebijakan berikut adalah kebutuhan perilaku; implementasikan dan uji dengan akun user dan admin terpisah.

| Tabel | User | Admin |
|---|---|---|
| profiles | Baca profil publik terbatas; ubah profil sendiri tanpa role | Baca dan kelola sesuai kebutuhan |
| categories | Baca kategori aktif | CRUD |
| reports | Buat dan baca laporan sendiri; baca laporan aktif publik | Baca semua, verifikasi, ubah status |
| report_images | Baca sesuai akses laporan | Kelola |
| report_updates | Baca update laporan sendiri / publik yang aman | Buat dan baca semua |
| claims | Buat dan baca klaim sendiri | Baca dan verifikasi semua |
| handover_records | Baca yang terkait dirinya | Buat dan baca semua |
| user_points | Baca saldo sendiri | Baca semua |
| point_transactions | Baca transaksi sendiri | Baca semua; tulis hanya lewat fungsi aman |
| rewards | Baca hadiah aktif | CRUD |
| reward_redemptions | Buat melalui fungsi aman dan baca milik sendiri | Baca dan proses |
| notifications | Baca dan tandai milik sendiri | Buat untuk user |

**Penting:** Jangan membuat policy `USING (true)` untuk tabel privat. Buat helper `is_admin()` yang memeriksa `profiles.role` dari `auth.uid()` dan pastikan perubahan role hanya dilakukan melalui jalur tepercaya. Hindari policy yang memungkinkan user mengubah kolom role miliknya.

Untuk data profil yang tampil di leaderboard, pertimbangkan view publik yang hanya mengeluarkan `id`, `display_name` dan avatar, bukan seluruh tabel `profiles`.

## 11. Realtime

Aktifkan Realtime hanya untuk kebutuhan:
- `reports` (status laporan).
- `report_updates`.
- `notifications`.

Jangan mengaktifkan Realtime untuk semua tabel tanpa kebutuhan.

## 12. Seed data kategori

```sql
insert into public.categories (name, icon_name) values
('Elektronik', 'devices'),
('Dokumen & Kartu', 'badge'),
('Aksesori', 'watch'),
('Pakaian', 'checkroom'),
('Tas', 'backpack'),
('Alat Tulis', 'edit'),
('Kunci', 'key'),
('Lainnya', 'category')
on conflict (name) do nothing;
```

## 13. Catatan implementasi

- Simpan Supabase URL dan anon/publishable key melalui konfigurasi environment; jangan commit secret.
- `service_role` key tidak boleh berada di aplikasi Flutter.
- Gunakan migration SQL yang terkontrol.
- Uji RLS dengan minimal dua akun user dan satu akun admin.
- Uji race condition penukaran hadiah (dua user menukar stok terakhir).
- Uji duplikasi pemberian poin.
- Validasi file upload dan input pada client serta database.
- Pertimbangkan soft-delete atau status `closed` untuk menjaga riwayat, bukan menghapus laporan yang sudah diproses.
