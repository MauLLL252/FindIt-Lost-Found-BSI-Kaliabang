# MANUAL BOOK & PANDUAN PENGGUNA LENGKAP
# FINDIT — LOST & FOUND BSI KALIABANG

> **Aplikasi Pelaporan, Penemuan, Klaim Kepemilikan, dan Reward Barang Hilang Kampus UBSI Kaliabang**  
> Dibuat untuk Tugas Akhir Mata Kuliah *Mobile Programming*  
> Berbasis **Flutter (Material 3 Stitch)**, **Riverpod 3.x**, **GoRouter**, dan **Supabase Backend (PostgreSQL, Auth, RLS, Storage)**.

---

## DAFTAR ISI

1. [Tentang Aplikasi FindIt](#1-tentang-aplikasi-findit)
2. [Peran Pengguna & Sistem Hak Akses (Role System)](#2-peran-pengguna--sistem-hak-akses-role-system)
   - [Role Mahasiswa (user)](#a-role-mahasiswa-user)
   - [Role Administrator (admin)](#b-role-administrator-admin)
   - [TATA CARA MENGUBAH / PINDAH ROLE PENGGUNA](#c-tata-cara-mengubah--pindah-role-pengguna)
3. [Prasyarat & Konfigurasi Lingkungan (Environment)](#3-prasyarat--konfigurasi-lingkungan-environment)
4. [Panduan Menjalankan Aplikasi (Step-by-Step)](#4-panduan-menjalankan-aplikasi-step-by-step)
   - [Menjalankan di Google Chrome (Web)](#a-menjalankan-di-google-chrome-web)
   - [Menjalankan di Android Emulator / HP Fisik](#b-menjalankan-di-android-emulator--hp-fisik)
   - [Menjalankan di Desktop Windows](#c-menjalankan-di-desktop-windows)
5. [Panduan Fitur Aplikasi (Untuk Apa & Bagaimana Menggunakannya)](#5-panduan-fitur-aplikasi-untuk-apa--bagaimana-menggunakannya)
   - [Modul 1: Autentikasi & Akun Kampus](#modul-1-autentikasi--akun-kampus)
   - [Modul 2: Pelaporan Barang (Hilang & Temuan)](#modul-2-pelaporan-barang-hilang--temuan)
   - [Modul 3: Jelajahi Laporan & Filter Kategori](#modul-3-jelajahi-laporan--filter-kategori)
   - [Modul 4: Tracking Riwayat & Timeline Status Laporan](#modul-4-tracking-riwayat--timeline-status-laporan)
   - [Modul 5: Pengajuan Klaim Kepemilikan Rahasia](#modul-5-pengajuan-klaim-kepemilikan-rahasia)
   - [Modul 6: Status & Bukti Klaim Mahasiswa](#modul-6-status--bukti-klaim-mahasiswa)
   - [Modul 7: Dashboard Administrator](#modul-7-dashboard-administrator)
   - [Modul 8: Antrean Moderasi Laporan (Admin)](#modul-8-antrean-moderasi-laporan-admin)
   - [Modul 9: Validasi Klaim Kepemilikan (Admin)](#modul-9-validasi-klaim-kepemilikan-admin)
   - [Modul 10: Konfirmasi Serah Terima Fisik / Handover (Admin)](#modul-10-konfirmasi-serah-terima-fisik--handover-admin)
   - [Modul 11: Sistem Poin Kejujuran (Honesty Points)](#modul-11-sistem-poin-kejujuran-honesty-points)
   - [Modul 12: Katalog & Penukaran Hadiah Kampus (Reward)](#modul-12-katalog--penukaran-hadiah-kampus-reward)
   - [Modul 13: Papan Peringkat Kejujuran (Leaderboard)](#modul-13-papan-peringkat-kejujuran-leaderboard)
6. [Struktur Database & Keamanan Data (RLS & Buckets)](#6-struktur-database--keamanan-data-rls--buckets)
7. [Troubleshooting & Solusi Masalah Umum (FAQ)](#7-troubleshooting--solusi-masalah-umum-faq)

---

## 1. TENTANG APLIKASI FINDIT

### Latar Belakang
Kehilangan barang (seperti KTM, dompet, kunci kendaraan, flashdisk, tumbler, jaket, dan alat tulis) merupakan peristiwa yang sangat sering terjadi di lingkungan **Universitas Bina Sarana Informatika (UBSI) Kampus Kaliabang**. Selama ini, proses pengumuman masih bergantung pada grup chat pesan instan yang tidak terstruktur, mudah tertimbun, dan tidak memiliki mekanisme pembuktian kepemilikan yang sah.

### Tujuan Aplikasi
**FindIt** hadir sebagai sistem terpusat, aman, dan transparan untuk:
1. Memfasilitasi mahasiswa melaporkan kehilangan barang dan penemuan barang secara terstruktur.
2. Memfasilitasi proses klaim kepemilikan yang adil dengan **bukti rahasia** yang tidak dipublikasikan ke umum.
3. Memberikan peran sentral bagi **Petugas Kampus (Admin Loket BAAK/Kemahasiswaan Gedung A Lt. 1)** sebagai pihak ketiga tepercaya (*trusted escrow*) yang memverifikasi kecocokan barang dan memfasilitasi serah terima fisik.
4. Mendorong budaya kejujuran melalui **Poin Kejujuran** yang dapat ditukarkan dengan cinderamata resmi kampus.

---

## 2. PERAN PENGGUNA & SISTEM HAK AKSES (ROLE SYSTEM)

Aplikasi FindIt menerapkan model keamanan **Role-Based Access Control (RBAC)** dengan dua role utama:

### A. Role Mahasiswa (`user`)
- **Untuk Siapa:** Seluruh mahasiswa aktif UBSI Kampus Kaliabang.
- **Tampilan Antarmuka:** *Shell Mahasiswa* dengan 4 tab navigasi bawah:
  1. **Beranda:** Ringkasan poin, tombol lapor cepat, dan barang temuan terbaru.
  2. **Jelajahi:** Katalog publik barang hilang dan temuan dengan pencarian & filter kategori.
  3. **Aktivitas Saya:** Tab *Laporan Saya* dan *Klaim Kepemilikan Saya*.
  4. **Profil:** Informasi data diri, NIM, pintasan Reward & Leaderboard, serta tombol keluar (*logout*).
- **Hak Akses:**
  - Membuat laporan baru (status awal wajib `pending`).
  - Mengunggah hingga 3 foto barang ke bucket publik `report-images`.
  - Mengajukan klaim kepemilikan atas barang temuan yang aktif.
  - Mengunggah foto bukti privat ke bucket `claim-proofs` (hanya bisa dibaca dirinya dan admin).
  - Menukarkan poin kejujuran dengan kupon hadiah kampus.
  - Membaca papan peringkat (*leaderboard*).
- **Batasan Keamanan:**
  - Mahasiswa **TIDAK BISA** melihat bukti rahasia yang diajukan mahasiswa lain.
  - Mahasiswa **TIDAK BISA** memverifikasi laporannya sendiri atau laporan orang lain.
  - Mahasiswa **TIDAK BISA** mengubah saldo poin secara mandiri.
  - Mahasiswa **TIDAK BISA** mengakses menu dan rute `/admin/*` (otomatis di-redirect oleh GoRouter).

---

### B. Role Administrator (`admin`)
- **Untuk Siapa:** Petugas bagian Kemahasiswaan / BAAK / Satpam Utama Kampus UBSI Kaliabang.
- **Tampilan Antarmuka:** *Portal Administrator* (`/admin`):
  1. Kartu metrik antrean *real-time* (Laporan Menunggu, Laporan Aktif, Klaim Menunggu, Hadiah Menunggu).
  2. **Antrean Moderasi Laporan Masuk (`/admin/reports`)**: Menyetujui atau menolak laporan mahasiswa.
  3. **Antrean Validasi Klaim Kepemilikan (`/admin/claims`)**: Menguji keabsahan bukti rahasia yang dikirim mahasiswa penuntut.
  4. **Konfirmasi Serah Terima Fisik / Handover (`/admin/handover/:claimId`)**: Berita acara serah terima langsung di loket posko kampus.
  5. **Pengelolaan Stok Reward & Validasi Voucher Hadiah (`/admin/rewards`)**: Manajemen cinderamata kampus.
- **Hak Akses:**
  - Membaca seluruh laporan (termasuk status `pending`, `rejected`, dan `closed`).
  - Mengubah status laporan menjadi `active` (menyetujui) atau `rejected` (menolak dengan alasan wajib).
  - Membaca bukti rahasia dan melihat foto privat klaim kepemilikan.
  - Menyetujui klaim (mengubah status laporan jadi `matched`) atau menolaknya.
  - Memproses serah terima fisik barang dan menerbitkan poin ke penemu.
  - Memvalidasi dan menyerahkan voucher hadiah kampus (*fulfillment*).

---

### C. TATA CARA MENGUBAH / PINDAH ROLE PENGGUNA

> [!IMPORTANT]
> **Prinsip Keamanan Tingkat Tinggi:**  
> Pengubahan role **TIDAK BOLEH** disediakan melalui tombol di aplikasi sisi pengguna (client Flutter). Jika user bisa mengubah rolenya sendiri menjadi admin melalui UI, aplikasi akan sangat rentan disusupi.  
> Sesuai standar industri dan pedoman tugas akhir, pengangkatan akun menjadi Admin dilakukan melalui jalur tepercaya (**Supabase Dashboard / SQL Editor**).

Berikut panduan langkah demi langkah mengubah role akun:

#### Langkah 1: Buka Supabase Dashboard
1. Buka browser dan kunjungi: [https://supabase.com/dashboard](https://supabase.com/dashboard)
2. Masuk ke project Supabase Anda (`affibnmpnqvzxhxebbij`).
3. Di bilah menu sebelah kiri, klik menu **SQL Editor**.

#### Langkah 2: Cek Daftar Pengguna & Role Saat Ini
Jalankan query SQL berikut:
```sql
SELECT id, full_name, nim, email, role, created_at 
FROM public.profiles 
ORDER BY created_at DESC;
```
Anda akan melihat daftar pengguna berserta kolom `role` (`user` atau `admin`).

#### Langkah 3: Mengubah Akun Mahasiswa Menjadi Admin
Gunakan email akun yang ingin dijadikan admin (misal `admin@bsi.ac.id`):
```sql
UPDATE public.profiles
SET role = 'admin', updated_at = now()
WHERE email = 'admin@bsi.ac.id';
```
*(Atau jika menggunakan NIM)*:
```sql
UPDATE public.profiles
SET role = 'admin', updated_at = now()
WHERE nim = '12210001';
```

#### Langkah 4: Mengembalikan Akun Admin Menjadi Mahasiswa Biasa
Jika ingin menguji kembali tampilan mahasiswa biasa:
```sql
UPDATE public.profiles
SET role = 'user', updated_at = now()
WHERE email = 'admin@bsi.ac.id';
```

#### Langkah 5: Efek di Aplikasi Flutter
1. Setelah query dijalankan, buka aplikasi FindIt.
2. Jika akun sedang login, lakukan **Logout** lalu **Login kembali** (atau tekan tombol reload).
3. **GoRouter Guard** secara otomatis mendeteksi kolom `role`:
   - Jika role = `admin` $\rightarrow$ langsung diarahkan ke `/admin` (Portal Administrator).
   - Jika role = `user` $\rightarrow$ langsung diarahkan ke `/home` (Beranda Mahasiswa).

---

## 3. PRASYARAT & KONFIGURASI LINGKUNGAN (ENVIRONMENT)

Sebelum menjalankan aplikasi, pastikan perangkat Anda telah terpasang:
- **Flutter SDK:** Versi 3.22.0 atau lebih baru.
- **Dart SDK:** Versi 3.4.0 atau lebih baru.
- **Git** dan **Web Browser (Google Chrome / Microsoft Edge)** atau **Android Studio + Emulator**.

### Kredensial Supabase
Aplikasi menggunakan mekanisme aman `--dart-define` sehingga API Key tidak di-hardcode ke repositori publik:
- **`SUPABASE_URL`**: `https://affibnmpnqvzxhxebbij.supabase.co`
- **`SUPABASE_ANON_KEY`**: `sb_publishable_aKFFHbqu1qKkd4s4lpfamQ_wC7pm98Y`

> [!WARNING]
> Jangan pernah menggunakan `service_role key` pada perintah jalankan Flutter. Hanya gunakan `SUPABASE_ANON_KEY`.

---

## 4. PANDUAN MENJALANKAN APLIKASI (STEP-BY-STEP)

Buka terminal (PowerShell, Command Prompt, atau Terminal VS Code) di folder project: `d:\FindIt\findit_bsi_kla`.

### A. Menjalankan di Google Chrome (Web)
Pilihan tercepat untuk pengujian dan demonstrasi antarmuka:

```powershell
flutter run -d chrome `
  --dart-define=SUPABASE_URL=https://affibnmpnqvzxhxebbij.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_aKFFHbqu1qKkd4s4lpfamQ_wC7pm98Y
```

### B. Menjalankan di Android Emulator / HP Fisik
1. Pastikan emulator berjalan atau HP Android terhubung via USB Debugging (`flutter devices`).
2. Jalankan perintah:

```powershell
flutter run -d android `
  --dart-define=SUPABASE_URL=https://affibnmpnqvzxhxebbij.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_aKFFHbqu1qKkd4s4lpfamQ_wC7pm98Y
```

### C. Menjalankan di Desktop Windows
```powershell
flutter run -d windows `
  --dart-define=SUPABASE_URL=https://affibnmpnqvzxhxebbij.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_aKFFHbqu1qKkd4s4lpfamQ_wC7pm98Y
```

### D. Menguji Kesehatan Koneksi Database (Diagnostik Backend)
1. Setelah aplikasi terbuka, di halaman Login terdapat tombol sekunder bertuliskan **"Periksa Koneksi Database"** (atau ikon awan di pojok kanan atas Dashboard Admin).
2. Tekan tombol tersebut untuk membuka halaman `/connection-test`.
3. Sistem akan secara otomatis menguji 7 komponen:
   - Pembacaan konfigurasi `--dart-define`
   - Gerbang REST API Supabase
   - Kesiapan Tabel Master Categories
   - Kesiapan Tabel Profiles & Trigger Auth
   - Kesiapan Tabel Reports & Images
   - Kesiapan Tabel Claims & Handover
   - Kesiapan 3 Storage Buckets (`report-images`, `claim-proofs`, `reward-images`)

---

## 5. PANDUAN FITUR APLIKASI (UNTUK APA & BAGAIMANA MENGGUNAKANNYA)

### Modul 1: Autentikasi & Akun Kampus
- **Fitur Register (`/register`):**
  - **Untuk apa:** Mahasiswa baru mendaftarkan akun menggunakan Nama Lengkap, NIM, Email (@bsi.ac.id atau umum), dan Kata Sandi.
  - **Alur kerja:** Saat registrasi sukses, trigger database otomatis membuat entri di tabel `public.profiles` dan baris awal di `public.user_points` (saldo 0).
- **Fitur Login (`/login`):**
  - **Untuk apa:** Masuk ke akun menggunakan Email dan Kata Sandi.
  - **Session Restore:** Jika aplikasi ditutup dan dibuka kembali, pengguna tetap dalam status login tanpa harus memasukkan kredensial berulang kali.
- **Fitur Lupa Password (`/forgot-password`):**
  - **Untuk apa:** Mengirim tautan pemulihan kata sandi ke email pengguna.

---

### Modul 2: Pelaporan Barang (Hilang & Temuan)
- **Rute:** `/create-report` (dapat diakses dari Beranda atau tab Aktivitas).
- **Untuk apa:**
  - Melaporkan barang milik mahasiswa yang hilang di area kampus.
  - Melaporkan barang tak bertuan yang ditemukan di area kampus agar segera diamankan.
- **Formulir yang Diisi:**
  1. **Tipe Laporan:** Pilih `Barang Hilang` (merah) atau `Barang Temuan` (hijau).
  2. **Nama Barang:** Contoh *KTM UBSI an. Budi Santoso* atau *Kunci Motor Honda Beat*.
  3. **Kategori Barang:** Memilih 1 dari 8 kategori master kampus (Elektronik, Dokumen, Aksesoris, Pakaian, Kunci, Tas & Dompet, Buku, Lainnya).
  4. **Lokasi Kejadian:** Contoh *Kantin Lt. 1 Gedung A*, *Lab Komputer 3*, *Parkiran Motor Barat*.
  5. **Waktu Kejadian:** Tanggal dan jam perkiraan kehilangan / penemuan.
  6. **Foto Barang:** Dapat mengambil foto langsung dari Kamera atau Galeri (maksimal 3 foto). *Disarankan foto jelas untuk barang temuan*.
  7. **Deskripsi Barang:** Menjelaskan warna, merk, dan kondisi umum.
- **Aturan Keamanan:**
  - Status laporan otomatis dimulai dari `pending` (menunggu pemeriksaan admin).
  - Sistem otomatis membuat kode acak unik (misal `LST-202611-AB12` atau `FND-202611-XY89`).

---

### Modul 3: Jelajahi Laporan & Filter Kategori
- **Rute:** Tab kedua `/explore`.
- **Untuk apa:** Membantu mahasiswa mencari apakah barangnya yang hilang sudah dilaporkan ditemukan oleh orang lain, atau melihat daftar barang yang sedang dicari.
- **Cara Kerja:**
  - Hanya menampilkan laporan yang berstatus publik aman (`active` atau `matched`). Laporan berstatus `pending` atau `rejected` tidak dipublikasikan ke mahasiswa lain.
  - **Pencarian Cepat:** Pencarian teks langsung pada nama barang, lokasi, atau deskripsi.
  - **Filter Segment Tipe:** Semua, Barang Hilang, atau Barang Temuan.
  - **Filter Kategori Kampus:** Tombol filter kategori membuka lembar bawah (*bottom sheet*) untuk menyaring berdasarkan jenis barang.

---

### Modul 4: Tracking Riwayat & Timeline Status Laporan
- **Rute:** `/tracking/:id` (dapat diakses dari Detail Laporan).
- **Untuk apa:** Memberikan transparansi penuh bagi mahasiswa pembuat laporan mengenai posisi dan progres laporannya di loket kampus.
- **Fitur Stepper Progress:**
  1. *Laporan Dibuat* $\rightarrow$ 2. *Menunggu Verifikasi Admin* $\rightarrow$ 3. *Aktif Dipublikasikan* $\rightarrow$ 4. *Klaim / Pencarian* $\rightarrow$ 5. *Selesai*.
- **Timeline Riwayat:** Mencatat setiap perubahan status, waktu perubahan, dan catatan resmi yang ditulis admin loket.
- **Durasi Pencarian:** Durasi pencarian barang hilang dihitung sejak admin menyetujui laporan (*search started at*), bukan sejak laporan dibuat.

---

### Modul 5: Pengajuan Klaim Kepemilikan Rahasia
- **Rute:** `/claim/:reportId` (diakses dengan menekan tombol *"Ajukan Klaim Kepemilikan"* pada barang temuan aktif).
- **Untuk apa:** Mahasiswa yang merasa sebagai pemilik sah barang temuan membuktikan kepemilikannya kepada admin loket secara tertutup tanpa membocorkan ciri rahasia ke publik.
- **Pertanyaan Pembeda (Bukti Rahasia):**
  - Mahasiswa menuliskan ciri-ciri rahasia yang **TIDAK TERCANTUM** pada pengumuman umum.
  - *Contoh pembuktian:* "Di dalam dompet ada kartu Timezone sisa saldo 50rb, foto polaroid di selipan kartu, dan ada sobekan kecil di jahitan resleting dalam."
  - *Foto Bukti Privat (Opsional):* Mengunggah foto tanda kepemilikan pendukung (misal foto lama memegang barang, nota toko, atau dus buku).
- **Penyimpanan Aman:**
  - Foto bukti diunggah ke storage privat `claim-proofs` dengan folder `userId/filename`.
  - Hanya admin dan mahasiswa penuntut yang dapat melihat foto tersebut melalui token sementara (*Signed URL*). Penemu barang tidak akan melihat bukti ini demi menjaga keamanan dan mencegah klaim palsu.

---

### Modul 6: Status & Bukti Klaim Mahasiswa
- **Rute:** `/claim-detail/:claimId` (atau lewat tab *Aktivitas Saya $\rightarrow$ Klaim Kepemilikan*).
- **Untuk apa:** Mahasiswa penuntut memantau hasil pemeriksaan admin.
- **Status yang Ditampilkan:**
  - **Menunggu Pemeriksaan (Kuning):** Bukti sedang diantrekan ke petugas BAAK.
  - **Disetujui (Hijau):** Bukti cocok 100%! Halaman menampilkan petunjuk pengambilan fisik di Ruang BAAK Gedung A Lt. 1 dengan membawa KTM fisik.
  - **Ditolak (Merah):** Bukti tidak cocok dengan barang fisik yang disimpan di lemari posko. Menampilkan alasan penolakan admin.
  - **Selesai (Biru):** Barang fisik telah diserahkan di loket kampus.

---

### Modul 7: Dashboard Administrator
- **Rute:** `/admin`.
- **Untuk apa:** Panel kendali utama bagi petugas admin kampus UBSI Kaliabang.
- **Komponen Utama:**
  - **Banner Petugas:** Nama lengkap admin bertugas.
  - **Kartu Metrik Real-Time (4 Kotak Pintas):** Menghitung jumlah laporan menunggu (`/admin/reports`), laporan aktif (`/admin/active-reports`), klaim menunggu (`/admin/claims`), dan voucher hadiah menunggu (`/admin/rewards`).
  - **Tombol Pintas Antrean:** Langsung menuju antrean tugas moderasi.
  - **Tombol Diagnostik Backend:** Memastikan koneksi database dan storage selalu prima.

---

### Modul 8: Antrean Moderasi Laporan & Update Progres Kasus (Admin)
- **Rute:** `/admin/reports`, `/admin/active-reports`, dan `/admin/reports/:id`.
- **Untuk apa:** Memfilter laporan yang masuk dari mahasiswa sebelum dipublikasikan serta memproses progres laporan kehilangan/penemuan hingga selesai.
- **Aksi Admin:**
  - **Setujui Cepat / Setujui Laporan:** Laporan menjadi `active`. Jika laporan adalah barang temuan, penemu otomatis mendapatkan +10 poin awal secara aman.
  - **Tolak Laporan:** Admin wajib memasukkan alasan penolakan (misal: "Foto blur / bukan area kampus UBSI"). Status laporan menjadi `rejected` dan riwayat tercatat di timeline mahasiswa.
  - **Update Progres Laporan Aktif / Matched (`/admin/reports/:id`):** Admin dapat menandai laporan kehilangan maupun temuan menjadi **`Ada Kecocokan` (`matched`)**, **`Selesai / Sudah Kembali` (`completed`)**, atau **`Tutup / Belum Ditemukan` (`closed`)** sehingga pelapor dan penemu sama-sama melihat progress bar terbaru.

---

### Modul 9: Validasi Klaim Kepemilikan (Admin)
- **Rute:** `/admin/claims` dan `/admin/claims/:id`.
- **Untuk apa:** Admin membandingkan barang fisik yang diamankan di posko loket dengan klaim rahasia yang dikirimkan mahasiswa penuntut.
- **Aksi Admin:**
  - Membaca deskripsi rahasia penuntut.
  - Membuka lampiran foto dokumen privat menggunakan *Signed URL*.
  - **Setujui Klaim:** Status klaim menjadi `approved` dan status laporan menjadi `matched`.
  - **Tolak Klaim:** Memasukkan alasan penolakan agar penuntut mendapatkan notifikasi yang transparan.

---

### Modul 10: Konfirmasi Serah Terima Fisik / Handover (Admin)
- **Rute:** `/admin/handover/:claimId`.
- **Untuk apa:** Mencatat berita acara ketika mahasiswa pemilik sah datang langsung ke loket BAAK Gedung A Lt. 1 untuk mengambil barangnya.
- **Aksi Admin:**
  - Memeriksa KTM asli mahasiswa penuntut.
  - Menuliskan catatan konfirmasi serah terima fisik.
  - Menekan tombol *"Konfirmasi Serah Terima & Terbitkan Poin Finder"*.
  - **Dampak di Database:**
    - Status klaim dan status laporan menjadi `completed` (Selesai).
    - Entri baru dicatat di `public.handover_records`.
    - Mahasiswa yang menemukan barang otomatis mendapatkan tambahan **+20 Poin Kejujuran**.

---

### Modul 11: Sistem Poin Kejujuran (Honesty Points)
- **Untuk apa:** Mengapresiasi kejujuran mahasiswa yang menemukan barang orang lain dan menyerahkannya ke pihak kampus.
- **Skema Perolehan Poin:**
  - Laporan barang temuan diverifikasi & disetujui admin: **+10 Poin**.
  - Barang temuan berhasil diserahkan kepada pemilik sah: **+20 Poin Tambahan**.
  - Total maksimal per barang temuan: **30 Poin**.
  - Laporan barang hilang **TIDAK MENDAPATKAN POIN** (untuk mencegah manipulasi membuat laporan kehilangan palsu demi poin).
  - Laporan yang ditolak **TIDAK MENDAPATKAN POIN**.
- **Anti-Duplikasi:** Database menerapkan *unique constraint index* pada transaksi poin sehingga tidak ada celah bagi pengguna untuk menduplikasi perolehan poin pada satu laporan yang sama.

---

### Modul 12: Katalog & Penukaran Hadiah Kampus (Reward)
- **Rute Mahasiswa:** `/rewards` (Katalog Hadiah) dan `/my-vouchers` (Kupon Aktif & Riwayat).
- **Rute Admin:** `/admin/rewards` (Antrean Validasi Kupon) dan `/admin/rewards/manage` (Kelola Stok Hadiah).
- **Untuk apa:** Mahasiswa menukarkan poin kejujuran yang telah dikumpulkan dengan cinderamata resmi UBSI Kaliabang, dan admin mengelola stok serta menyerahkan hadiah fisik di loket.
- **Contoh Cinderamata:**
  - Gantungan Kunci & Stiker FindIt BSI: 50 Poin
  - Paket Alat Tulis UBSI: 100 Poin
  - Totebag Canvas Kaliabang: 200 Poin
  - Tumbler Stainless Eksklusif: 250 Poin
- **Alur Penukaran Mahasiswa:**
  1. Mahasiswa memilih cinderamata yang stoknya masih tersedia di `/rewards`.
  2. Dialog konfirmasi muncul dengan rincian saldo poin saat ini dan sisa saldo setelah penukaran.
  3. Sistem atomic RPC (`redeem_reward`) memotong saldo poin dan mengurangi stok hadiah secara aman.
  4. Terbit **Kupon Penukaran Unik** (misal `RWD-KLA-7841`) dengan QR Code/kode penukaran di `/my-vouchers`.
- **Alur Validasi & Penyerahan Admin:**
  1. Mahasiswa menunjukkan kupon di loket BAAK Gedung A Lt. 1.
  2. Admin membuka `/admin/rewards`, mencari kode kupon mahasiswa atau melihat daftar antrean `Siap Diambil`.
  3. Admin memverifikasi identitas mahasiswa penukar (NIM & nama) lalu menekan tombol *"Serahkan Hadiah & Validasi Kupon"*.
  4. Status kupon berubah menjadi `fulfilled` (Sudah Diambil) dan tercatat nama admin pemroses serta waktu serah terima.
  5. Admin dapat mengelola jumlah stok fisik hadiah yang tersedia kapan saja di `/admin/rewards/manage`.

---

### Modul 13: Papan Peringkat Kejujuran (Leaderboard & Top 5 Beranda)
- **Rute:** `/home` (Kartu Top 5 Beranda) dan `/leaderboard` (Daftar Lengkap).
- **Untuk apa:** Menghargai dan memotivasi mahasiswa berintegritas tinggi. Di Beranda mahasiswa langsung tampil **Top 5 Pahlawan Kejujuran** dengan **Diagram Batang Vertikal (Podium)** yang menonjolkan Juara 1–3 dan **Diagram Batang Horizontal** untuk peringkat 4–5. Menekan kartu langsung membuka papan peringkat lengkap.
- **Perlindungan Privasi:** Papan peringkat hanya menampilkan Nama Panggilan dan Avatar, tidak pernah menampilkan nomor kontak, email lengkap, atau NIM ke publik.

---

### Modul 14: Riwayat Kasus Kampus (User) & Rekapitulasi Bulanan/Tahunan (Admin)
- **Rute Mahasiswa (`/case-history`):** Halaman *Riwayat Kasus & Hasil Pencarian* untuk memantau transparansi barang yang **Berhasil Ditemukan & Kembali**, **Dalam Pencocokan**, maupun **Belum / Tidak Ditemukan Hingga Kini**.
- **Rute Admin (`/admin/analytics`):** Portal *Rekap & Statistik Kasus* yang dirancang berbeda khusus untuk petugas kampus, dilengkapi filter **Tahun** dan **Bulan**, 6 KPI eksekutif, **Grafik Batang 12 Bulan**, tabel rekapitulasi per bulan, dan daftar kasus resmi.

---

## 6. STRUKTUR DATABASE & KEAMANAN DATA (RLS & BUCKETS)

### Daftar 12 Tabel Database PostgreSQL (Schema `public`):
1. `profiles`: Data pelengkap mahasiswa & admin (nama, NIM, role, avatar).
2. `categories`: 8 master kategori barang kampus.
3. `reports`: Seluruh data laporan kehilangan dan penemuan barang.
4. `report_images`: Foto publik dari laporan.
5. `report_updates`: Riwayat timeline perubahan status laporan.
6. `claims`: Pengajuan klaim kepemilikan rahasia.
7. `handover_records`: Berita acara serah terima barang fisik di kampus.
8. `user_points`: Saldo poin aktif dan akumulasi poin seumur hidup.
9. `rewards`: Katalog hadiah cinderamata kampus.
10. `reward_redemptions`: Transaksi penukaran kupon hadiah.
11. `point_transactions`: Riwayat keluar-masuk mutasi poin (+10, +20, -50, dll).
12. `notifications`: Notifikasi pemberitahuan status bagi pengguna.

### Daftar 3 Storage Buckets:
1. `report-images` (Publik): Foto barang hilang & temuan, dapat diakses semua orang.
2. `claim-proofs` (Privat RLS): Foto bukti rahasia kepemilikan, hanya bisa diakses pemilik klaim dan admin via Signed URL.
3. `reward-images` (Publik): Foto katalog cinderamata kampus.

---

## 7. TROUBLESHOOTING & SOLUSI MASALAH UMUM (FAQ)

### Q1: Kenapa saat mendaftar atau membuka aplikasi muncul tulisan "permission denied (42501)"?
- **Penyebab:** Permission tabel di database Supabase belum diberikan hak akses `SELECT`/`INSERT` untuk peran `authenticated` atau `anon`.
- **Solusi:** Buka Supabase Dashboard $\rightarrow$ SQL Editor, lalu jalankan file skrip `supabase/fix_permissions_and_seeds.sql` yang telah disediakan di repositori.

### Q2: Saya sudah ubah role akun jadi admin di SQL, tapi aplikasi masih menampilkan menu mahasiswa?
- **Penyebab:** Sesi token login lama di HP masih memegang klaim profil lama.
- **Solusi:** Di aplikasi, buka tab **Profil**, tekan tombol merah **"Keluar" (Logout)**, lalu lakukan login kembali. Aplikasi otomatis mendeteksi role baru dan mengarahkan ke `/admin`.

### Q3: Apakah pelapor temuan bisa melihat bukti rahasia yang saya ajukan saat klaim?
- **Jawaban:** **TIDAK BISA.** Kebijakan keamanan RLS database Supabase melarang siapapun selain admin loket dan Anda sendiri untuk melihat data di tabel `claims` dan bucket `claim-proofs`.

### Q4: Apakah mahasiswa bisa mendapatkan poin dengan melaporkan barang miliknya yang hilang?
- **Jawaban:** **TIDAK.** Poin kejujuran dirancang khusus sebagai apresiasi bagi mahasiswa yang **menemukan barang dan mengembalikannya ke posko**. Laporan kehilangan tidak menghasilkan poin untuk mencegah eksploitasi laporan palsu.

---

*Manual book ini disusun sebagai dokumentasi resmi teknis & fungsional aplikasi FindIt — Lost & Found BSI Kaliabang (2026).*
