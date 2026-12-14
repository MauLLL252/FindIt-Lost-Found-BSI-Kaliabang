# 03 — ANTIGRAVITY IMPLEMENTATION SPEC
## FindIt — Lost & Found BSI Kaliabang

**Project:** Flutter mobile application  
**Backend:** Supabase  
**Design source:** `01_STITCH_DESIGN.md`  
**Database source:** `02_DATABASE_SUPABASE.md`

---

## 1. Instruksi utama untuk coding agent

Bangun aplikasi Flutter bernama **FindIt — Lost & Found BSI Kaliabang** berdasarkan spesifikasi ini dan desain Stitch yang diberikan.

Prioritas:
1. Aplikasi benar-benar berjalan dan terhubung ke Supabase.
2. Autentikasi, role, CRUD laporan, verifikasi admin, klaim, dan tracking berfungsi.
3. Poin, reward redemption, dan leaderboard sederhana berfungsi aman.
4. UI mengikuti desain Stitch dan konsisten.
5. Kode modular, mudah dipahami mahasiswa, dan tidak over-engineered.

Jangan:
- Membuat backend server terpisah kecuali benar-benar diperlukan.
- Menambahkan chat, marketplace, pembayaran, pengiriman, AI matching, misi harian, level, atau fitur sosial.
- Menaruh Supabase service role key di Flutter.
- Mengizinkan user mengubah role, status verifikasi, saldo poin, atau hasil klaim melalui client.
- Mengarang data produksi. Data dummy hanya untuk preview/dev dan harus diberi label.

Jika ada detail yang belum ditentukan, gunakan keputusan default dalam dokumen ini dan jangan menghentikan implementasi untuk pertanyaan kecil.

## 2. Keputusan default produk

| Area | Keputusan |
|---|---|
| Nama | FindIt |
| Kampus | BSI Kaliabang |
| Login | Email + password Supabase Auth |
| Role | `user` dan `admin` |
| Aplikasi admin | Flutter app yang sama, navigasi berdasarkan role |
| Pengembalian | Melalui admin sebagai perantara |
| Pencarian | Search dan filter manual; tanpa AI |
| Leaderboard | Jumlah barang berhasil dikembalikan |
| Periode leaderboard | Bulan ini dan sepanjang masa |
| Reward | Stiker, alat tulis, totebag, tumbler; pengambilan di kampus |
| Notifikasi | In-app notification; push notification bukan scope awal |

Registrasi mengumpulkan nama lengkap, NIM, email, password. Email harus valid. NIM unik jika digunakan. Akun baru selalu mendapat role `user`. Pemberian role admin dilakukan manual melalui Supabase SQL Editor atau jalur admin tepercaya.

## 3. Stack teknis

- Flutter stable dan Dart null safety.
- Supabase Flutter SDK.
- Riverpod untuk state management.
- GoRouter untuk navigasi dan route guard.
- Image Picker untuk memilih foto.
- `intl` untuk format tanggal/waktu.
- Material 3 untuk komponen UI.

Gunakan versi package stabil yang kompatibel pada saat implementasi. Jangan menambahkan dependency yang tidak diperlukan.

## 4. Arsitektur folder yang disarankan

```text
lib/
  main.dart
  app/
    app.dart
    router.dart
    theme/
      app_theme.dart
      app_colors.dart
  core/
    config/
      supabase_config.dart
    constants/
      app_constants.dart
    errors/
      app_exception.dart
    utils/
      date_formatter.dart
      validators.dart
    widgets/
      app_button.dart
      app_text_field.dart
      loading_view.dart
      error_view.dart
      empty_state.dart
      status_chip.dart
  features/
    auth/
      data/
      domain/
      presentation/
    home/
      data/
      presentation/
    reports/
      data/
      domain/
      presentation/
    claims/
      data/
      presentation/
    notifications/
      data/
      presentation/
    rewards/
      data/
      presentation/
    leaderboard/
      data/
      presentation/
    profile/
      data/
      presentation/
    admin/
      data/
      presentation/
  shared/
    models/
    providers/
```

Setiap feature minimal memiliki:
- Model/entity jika diperlukan.
- Repository untuk akses Supabase.
- Provider/controller Riverpod.
- Screen dan widget.

Jangan membuat abstraksi berlapis berlebihan untuk project skala ini.

## 5. Alur autentikasi dan routing

### Registrasi
1. User mengisi nama, NIM, email, password.
2. Validasi form.
3. Panggil Supabase Auth sign up dengan metadata `full_name` dan `nim` bila dibutuhkan.
4. Trigger database membuat `profiles` dan `user_points`.
5. Jika konfirmasi email aktif, tampilkan instruksi verifikasi.
6. Setelah login, baca `profiles.role`.
7. Arahkan ke area user atau admin.

### Login
- Gunakan `signInWithPassword`.
- Tampilkan pesan error yang mudah dipahami.
- Sediakan logout.
- Tangani session restore saat aplikasi dibuka.

### Route guard
- User tanpa session → auth screens.
- User role `user` → user shell.
- User role `admin` → admin shell.
- Jangan percaya role dari local storage atau input UI; baca dari database.
- Jika profile belum tersedia, tampilkan state pemulihan dan jangan menganggap user sebagai admin.

## 6. Navigasi dan halaman mahasiswa

Bottom navigation:
1. Beranda.
2. Jelajahi.
3. Laporan Saya.
4. Profil.

### Beranda
- Sapaan pengguna.
- Tombol laporan hilang dan laporan temuan.
- Ringkasan laporan aktif milik user.
- Laporan terbaru yang publik.
- Saldo poin ringkas.
- Akses ke Reward dan Leaderboard melalui profil atau shortcut.

### Jelajahi
- Cari berdasarkan nama barang.
- Filter `Semua`, `Hilang`, `Ditemukan`.
- Filter kategori.
- Hanya tampilkan laporan publik dengan status sesuai aturan (umumnya `active`/`matched`).
- Pagination atau lazy loading jika daftar panjang.
- Tampilkan loading, error, dan empty state.

### Buat laporan
Field:
- `report_type`: lost/found.
- `item_name`.
- `category_id`.
- `description`.
- `location`.
- `incident_at`.
- Foto (multiple jika diperlukan, batas wajar).

Saat submit:
1. Validasi input.
2. Upload foto ke bucket `report-images`.
3. Simpan path gambar.
4. Insert laporan dengan status `pending`.
5. Jangan menerima status dari input client.
6. Tampilkan halaman sukses dan kode laporan.

### Detail laporan
- Informasi publik.
- Foto dan status.
- Tracking/timeline.
- Tombol klaim hanya untuk laporan `found` aktif/matched dan bukan laporan milik sendiri.
- Jangan menampilkan email, NIM, nomor telepon, atau bukti klaim.
- Hindari menampilkan detail barang yang sengaja dirahasiakan untuk verifikasi pemilik.

### Laporan Saya dan tracking
- Query laporan berdasarkan `user_id`.
- Tampilkan status dan waktu.
- Timeline berasal dari `report_updates`.
- Durasi pencarian dimulai dari `search_started_at` untuk laporan kehilangan.
- Jika `pending`, tampilkan “Menunggu verifikasi admin”, bukan “Sedang dicari”.
- Jika `rejected`, tampilkan alasan yang aman.
- Jika `completed`, tampilkan waktu selesai.

## 7. Klaim dan serah terima

### Ajukan klaim
- Hanya pada laporan barang temuan yang masih aktif/matched.
- Form meminta bukti deskriptif privat dan optional upload.
- Bukti tidak boleh tampil pada halaman publik.
- User tidak dapat mengubah status klaim.

### Admin memeriksa klaim
- Admin melihat informasi laporan dan bukti.
- Admin menyetujui atau menolak dengan catatan.
- Jika disetujui, jadwalkan proses pengambilan/serah terima melalui admin.
- Jangan menganggap barang selesai hanya karena klaim disetujui.

### Konfirmasi pengembalian
- Admin mengonfirmasi barang telah diserahkan kepada pemilik.
- Buat `handover_records`.
- Ubah claim menjadi `completed` dan report menjadi `completed`.
- Catat `report_updates`.
- Berikan poin kepada finder melalui fungsi database aman.
- Pastikan fungsi idempotent agar tidak ada poin ganda.

## 8. Tracking status

Status database:
- `pending`
- `active`
- `matched`
- `completed`
- `rejected`
- `closed`

Terjemahan UI:
- pending: Menunggu verifikasi
- active + lost: Sedang dicari
- active + found: Barang ditemukan
- matched: Proses klaim
- completed: Selesai / Barang dikembalikan
- rejected: Ditolak
- closed: Ditutup

Progress UI adalah representasi tahapan, bukan persentase waktu yang dibuat-buat. Untuk laporan yang ditolak, jangan tampilkan progress normal seolah proses masih berjalan.

## 9. Poin, reward, dan leaderboard

### Poin
Aturan default:
- Laporan barang temuan disetujui admin: +10 poin.
- Barang berhasil dikembalikan dan dikonfirmasi admin: +20 poin tambahan.
- Maksimal 30 poin untuk satu laporan temuan yang selesai.
- Tidak ada poin untuk laporan kehilangan.
- Tidak ada poin jika laporan ditolak.
- Pemberian poin harus dilakukan di database melalui function aman; Flutter hanya memanggil aksi yang diizinkan.

Tampilkan saldo dan riwayat transaksi.

### Reward
Contoh hadiah:
- Stiker: 50 poin.
- Paket alat tulis: 100 poin.
- Totebag: 200 poin.
- Tumbler: 250 poin.

Angka merupakan seed awal dan harus dapat diubah admin.

Alur:
1. User membuka katalog reward.
2. Pilih hadiah.
3. Tampilkan konfirmasi poin dan stok.
4. Panggil RPC redemption yang atomik.
5. Tampilkan kode penukaran.
6. Status `pending` berarti menunggu diambil di kampus.
7. Admin menyerahkan hadiah dan mengubah status menjadi `fulfilled`.
8. Jika dibatalkan, refund hanya melalui proses admin yang aman dan satu kali.

### Leaderboard
- Query jumlah `handover_records` berdasarkan `finder_id`.
- Filter bulan berjalan dan sepanjang masa.
- Urutkan dari jumlah terbanyak.
- Tampilkan nama publik, avatar opsional, jumlah barang dikembalikan, dan peringkat.
- Sediakan posisi pengguna saat ini.
- Jangan menampilkan NIM/email.
- Tidak perlu leaderboard snapshot untuk versi awal.

## 10. Admin area

Admin shell hanya untuk role `admin`.

Halaman:
1. Dashboard ringkas.
2. Antrean laporan pending.
3. Detail laporan dan verifikasi.
4. Antrean klaim pending.
5. Detail klaim dan keputusan.
6. Konfirmasi serah terima.
7. Katalog reward (CRUD sederhana).
8. Antrean penukaran reward.

Aksi admin:
- Setujui laporan: ubah `pending` → `active`, isi `verified_by`, `verified_at`, dan `search_started_at` jika `lost`; catat update; poin +10 jika `found`.
- Tolak laporan: isi alasan, ubah status `rejected`, catat update.
- Setujui klaim: ubah claim menjadi `approved`, simpan reviewer dan waktu.
- Tolak klaim: ubah claim menjadi `rejected`, simpan catatan.
- Konfirmasi serah terima: buat handover record, selesaikan claim/report, catat update, berikan poin +20.
- Proses reward: ubah redemption menjadi `fulfilled` dan simpan admin/waktu.

Semua aksi sensitif wajib divalidasi di database, bukan hanya menyembunyikan tombol di UI.

## 11. Repository dan service yang dibutuhkan

Buat repository/service minimal:
- `AuthRepository`
- `ProfileRepository`
- `ReportRepository`
- `ClaimRepository`
- `NotificationRepository`
- `RewardRepository`
- `LeaderboardRepository`
- `AdminRepository`

Gunakan Supabase client melalui satu konfigurasi terpusat. Hindari query Supabase langsung tersebar di widget.

## 12. Error handling dan keamanan

- Tangani network error, session expired, permission denied, upload gagal, dan data kosong.
- Jangan tampilkan stack trace kepada pengguna.
- Jangan menyimpan password sendiri.
- Jangan pernah memasukkan `service_role` key ke source code Flutter.
- Gunakan RLS untuk semua tabel.
- Validasi input di client dan database.
- Batasi ukuran/format gambar.
- Private storage untuk bukti klaim.
- Jangan mengandalkan client untuk menentukan poin, role, status admin, atau stok hadiah.
- Aksi admin dan redemption harus atomik/idempotent di database.

## 13. Konfigurasi environment

Gunakan `--dart-define` atau konfigurasi environment lokal:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_OR_PUBLISHABLE_KEY
```

Hanya URL dan anon/publishable key yang boleh ada di aplikasi. Jangan gunakan service role key.

## 14. Tahapan implementasi

Kerjakan bertahap dan pastikan setiap tahap bisa dijalankan.

### Tahap 1 — Setup
- Buat project Flutter.
- Pasang dependencies.
- Setup theme dan routing.
- Setup Supabase initialization.
- Buat struktur folder.

### Tahap 2 — Auth dan profil
- Registrasi, login, logout.
- Session restore.
- Role-based navigation.
- Profile screen.

### Tahap 3 — Laporan
- CRUD laporan sesuai hak akses.
- Upload foto.
- Explore, search, filter.
- Detail laporan.
- Laporan saya.

### Tahap 4 — Admin dan tracking
- Dashboard admin.
- Verifikasi/tolak laporan.
- Riwayat status.
- Timeline tracking.

### Tahap 5 — Klaim dan pengembalian
- Form klaim.
- Review admin.
- Konfirmasi handover.
- Pemberian poin aman.

### Tahap 6 — Reward dan leaderboard
- Saldo dan transaksi poin.
- Katalog reward.
- Redemption dan kode penukaran.
- Admin fulfillment.
- Leaderboard bulan ini dan sepanjang masa.

### Tahap 7 — QA dan polishing
- Uji seluruh role.
- Uji RLS.
- Uji upload.
- Uji duplikasi poin.
- Uji stok hadiah dan redemption bersamaan.
- Uji loading/error/empty state.
- Sesuaikan UI dengan desain Stitch.

## 15. Kriteria penerimaan (acceptance criteria)

Aplikasi dianggap memenuhi scope awal jika:
- User dapat registrasi dan login.
- User dapat membuat laporan hilang dan temuan.
- Foto laporan tersimpan di Supabase Storage.
- Laporan baru tidak langsung tampil publik sebelum diverifikasi.
- Admin dapat menyetujui/menolak laporan.
- User dapat melihat status dan timeline.
- User dapat mengajukan klaim barang temuan.
- Admin dapat memproses klaim dan mengonfirmasi serah terima.
- Poin diberikan hanya pada event yang sah dan tidak ganda.
- User dapat melihat katalog hadiah dan menukar poin.
- Admin dapat memproses penyerahan hadiah.
- Leaderboard menghitung barang yang benar-benar dikembalikan.
- User tidak dapat mengakses data privat milik user lain.
- Semua data utama tersimpan dan dibaca dari Supabase, bukan hanya data lokal.

## 16. Panduan kerja untuk coding agent

Sebelum mengubah kode:
1. Periksa struktur project yang sudah ada.
2. Jangan menghapus file atau konfigurasi yang masih digunakan.
3. Cocokkan nama tabel/kolom dengan `02_DATABASE_SUPABASE.md`.
4. Implementasikan satu tahap per tahap.
5. Setelah setiap tahap, jalankan `flutter analyze` dan perbaiki error.
6. Beri ringkasan file yang dibuat/diubah dan cara menjalankan.
7. Jika desain Stitch tersedia, prioritaskan kesetiaan terhadap desain tersebut.
8. Jangan mengisi kredensial palsu. Buat `.env.example` atau instruksi `--dart-define`.
9. Jika schema belum dijalankan di Supabase, siapkan migration dan jelaskan langkah menjalankannya; jangan berpura-pura backend sudah terhubung.
