# Materi Presentasi (PPT & Bahan Penjelasan) — FindIt BSI Kaliabang

Dokumen ini disusun per slide berisi **Poin Slide (untuk ditampilkan di PPT)** dan **Teks Penjelasan / Naskah Bicara (untuk acuan presentasi)** agar mudah dijelaskan di depan dosen/penguji.

---

## Slide 1: Judul & Latar Belakang Masalah

### Poin untuk Slide PPT
- **Judul:** *FindIt - BSI Kaliabang: Aplikasi Lost & Found Kampus Terintegrasi Posko BAAK*
- **Masalah di Lapangan:**
  - Informasi barang hilang/temuan masih tersebar di grup chat dan mudah tertimbun.
  - Tidak ada alur verifikasi kepemilikan yang terstruktur dan transparan.
  - Sulit melacak apakah barang sudah ditemukan atau masih dicari.
  - Minimnya apresiasi bagi civitas yang jujur mengembalikan barang.

### Teks Penjelasan (Acuan Bicara)
> *"Assalamualaikum / selamat pagi Bapak/Ibu. Saya akan mempresentasikan aplikasi **FindIt - BSI Kaliabang**, yaitu aplikasi Lost & Found berbasis mobile untuk civitas akademika UBSI Kampus Kaliabang. Aplikasi ini lahir dari permasalahan di kampus: saat mahasiswa kehilangan atau menemukan barang, informasinya biasanya hanya disebar lewat grup WhatsApp sehingga cepat tenggelam, rawan salah klaim, dan tidak ada catatan resmi di Posko BAAK. FindIt hadir untuk memusatkan pelaporan, verifikasi, penyimpanan loker, hingga serah terima barang dalam satu sistem yang transparan."*

---

## Slide 2: Tujuan & Konsep Desain Aplikasi

### Poin untuk Slide PPT
- **Platform:** Android Mobile App (**Flutter** + **Riverpod** + **GoRouter**).
- **Konsep UI:** **Neo-Brutalism** (kontras tinggi, border tegas, tipografi jelas agar cepat dibaca).
- **2 Peran Utama:** **User (Mahasiswa / Civitas)** dan **Admin (Petugas Posko BAAK)**.

### Teks Penjelasan (Acuan Bicara)
> *"Aplikasi FindIt dibangun menggunakan Flutter agar ringan dan responsif di Android. Tampilannya mengusung gaya Neo-Brutalism yang bersih dan kontras sehingga mahasiswa maupun petugas Pos BAAK dapat membedakan status barang hilang, barang temuan, dan tombol aksi dengan cepat. Sistem membagi akses secara otomatis menjadi dua portal berdasarkan role akun: portal Mahasiswa/Civitas dan portal Admin Posko BAAK."*

---

## Slide 3: Fitur Utama (User vs Admin)

### Poin untuk Slide PPT
- **User (Mahasiswa / Civitas):**
  - Beranda aktif (hanya menampilkan laporan yang masih berjalan).
  - Lapor Hilang & Titip Temuan (kategori, lokasi, waktu kejadian WIB, foto).
  - Tombol **"Saya Menemukan Ini"** (langsung terhubung ke laporan kehilangan tanpa membuat laporan ganda).
  - Pengajuan Klaim dengan bukti kepemilikan + Lacak Progres Real-time.
  - Notifikasi In-App & Pop-up HP (FCM) saat progres berubah.
  - Riwayat Kasus Kampus, Peringkat Kejujuran, & Katalog Hadiah Kampus.
- **Admin (Posko BAAK):**
  - Command Center Posko BAAK.
  - Verifikasi Laporan Masuk, Pencocokan Hilang–Temuan (*Matching*), & Manajemen Loker (`BOX 01–08`).
  - Verifikasi Klaim & Serah Terima (*Online* maupun *Walk-In* langsung di loket).
  - Kelola Stok Hadiah Kampus & Validasi Kupon Penukaran.

### Teks Penjelasan (Acuan Bicara)
> *"Dari sisi User, mahasiswa dapat membuat laporan kehilangan maupun menitipkan barang temuan, melacak progresnya, mengajukan klaim dengan unggah bukti, serta mengumpulkan Poin Kejujuran yang bisa ditukar menjadi cinderamata di Pos BAAK. Sementara dari sisi Admin Posko BAAK, petugas memiliki Command Center untuk memverifikasi keabsahan laporan, menyimpan barang di loker BOX 01 sampai 08, mencocokkan laporan hilang dengan temuan, serta mencatat serah terima secara online maupun walk-in."*

---

## Slide 4: Alur Sistem & Flowchart (User ↔ Admin)

### Poin untuk Slide PPT
1. **Alur Lapor Hilang / Titip Temuan:**
   `User kirim laporan (Pending)` → `Admin verifikasi` → `Active (Tayang di Beranda)` / `Rejected`.
2. **Alur Penemuan Barang Hilang:**
   `User lain klik "Saya Menemukan Ini"` → `Status laporan langsung menjadi Matched + Notif ke pelapor` *(tanpa membuat postingan ganda)*.
3. **Alur Klaim & Serah Terima:**
   `Pemilik ajukan klaim + bukti` → `Admin verifikasi bukti & cocokkan catatan rahasia` → `Serah Terima di Pos BAAK` → `Completed (+Poin Kejujuran untuk penemu)`.

### Teks Penjelasan (Acuan Bicara)
> *"Pada alur flowchart sistem kami, semua laporan baru berstatus Pending terlebih dahulu agar Admin Pos BAAK dapat memfilter laporan valid sebelum tayang ke Beranda. Jika ada mahasiswa yang menemukan barang yang sedang dicari, ia cukup menekan tombol 'Saya Menemukan Ini' pada laporan tersebut, sehingga status laporan langsung berubah menjadi Matched dan notifikasi otomatis terkirim ke pemilik—tidak membuat laporan baru yang membingungkan Admin. Terakhir, setelah bukti kepemilikan cocok dan barang diserahkan di Pos BAAK, status menjadi Completed, kasus tercatat di Riwayat Kasus Kampus, dan penemu memperoleh Poin Kejujuran."*

---

## Slide 5: Arsitektur Teknologi & API yang Digunakan

### Poin untuk Slide PPT
- **Frontend:** Flutter (`flutter_riverpod`, `go_router`, `image_picker`, `flutter_local_notifications`).
- **Backend & API (Supabase):**
  1. **Supabase Auth API:** Login, Register, Reset Password, & Session JWT.
  2. **PostgREST & RPC API:** CRUD tabel + fungsi `SECURITY DEFINER` (`report_found_for_lost_item`, `admin_walkin_handover`, `upsert_my_push_token`, dll.).
  3. **Supabase Storage API:** Upload/ambil gambar barang & signed URL bukti klaim.
  4. **Supabase Realtime (WebSocket / Postgres Changes):** Sinkronisasi live status laporan, klaim, poin, dan notifikasi saat aplikasi dibuka.
  5. **Supabase Edge Function (`send-push-notification`) + Database Webhook (`pg_net`):** Mengirim push notification otomatis saat ada baris baru di `notifications`.
- **Push Notification API:**
  - **Firebase Cloud Messaging (FCM v1 HTTP API):** Mengirim pop-up notifikasi langsung ke HP user meskipun aplikasi sedang ditutup total.

### Teks Penjelasan (Acuan Bicara)
> *"Untuk sisi backend dan API, FindIt memanfaatkan ekosistem Supabase dan Firebase. Pertama, Supabase Auth menangani autentikasi akun civitas dan admin. Kedua, PostgREST dan fungsi RPC menangani transaksi data yang membutuhkan keamanan tinggi seperti pencocokan laporan dan pemberian poin. Ketiga, Supabase Storage menyimpan foto barang dan bukti klaim. Keempat, Supabase Realtime menyinkronkan perubahan status secara langsung tanpa perlu refresh manual. Dan kelima, agar notifikasi tetap masuk saat aplikasi ditutup, kami menghubungkan Database Webhook Supabase dengan Edge Function yang memanggil Firebase Cloud Messaging (FCM) v1 API."*

---

## Slide 6: Struktur Database (13 Tabel PostgreSQL & 3 Buckets)

### Poin untuk Slide PPT
*(Tampilkan gambar `docs/images/erd_findit.jpg` di slide ini)*
- **Inti Laporan:** `profiles`, `categories`, `reports`, `report_images`, `report_updates`.
- **Klaim & Serah Terima:** `claims`, `handover_records`.
- **Gamifikasi & Hadiah:** `user_points`, `point_transactions`, `rewards`, `reward_redemptions`.
- **Notifikasi & Push HP:** `notifications`, `user_push_tokens`.
- **Storage Buckets:**
  - `report-images` *(Publik)* — foto barang laporan & avatar.
  - `claim-proofs` *(Privat / Signed URL)* — bukti kepemilikan klaim agar tidak disalahgunakan orang lain.
  - `reward-images` *(Publik)* — gambar katalog hadiah.
- **Keamanan & Otomatisasi:** Row Level Security (RLS) + Trigger `trg_notify_user_on_report_status_change`.

### Teks Penjelasan (Acuan Bicara)
> *"Database FindIt menggunakan PostgreSQL di Supabase yang terdiri dari 13 tabel yang saling berelasi. Tabel utama adalah `profiles` dan `reports`, yang terhubung ke `report_images` untuk foto dan `report_updates` untuk riwayat status. Proses pengembalian barang dicatat di `claims` dan `handover_records`, sedangkan sistem poin dan penukaran cinderamata dikelola oleh `user_points`, `point_transactions`, `rewards`, dan `reward_redemptions`. Untuk file gambar, kami memisahkan 3 Storage Bucket: `report-images` dan `reward-images` bersifat publik, sedangkan `claim-proofs` dibuat privat dengan Signed URL agar bukti kepemilikan barang hanya bisa dilihat oleh pengaju dan Admin Pos BAAK. Seluruh akses tabel juga dilindungi Row Level Security (RLS) dan dilengkapi trigger otomatis untuk mencatat notifikasi ke tabel `notifications` setiap status laporan berubah."*

---

## Slide 7: Keunggulan Sistem & Pengujian

### Poin untuk Slide PPT
- **Anti Laporan Ganda:** Penemuan barang hilang langsung mengupdate laporan pemiliknya.
- **Privasi Bukti Klaim:** Bucket `claim-proofs` bersifat privat + fitur `secret_note` untuk verifikasi fisik di Pos BAAK.
- **Notifikasi Sinkron (In-App + Push FCM):** Pesan di halaman Notifikasi aplikasi sama persis dengan pop-up notifikasi di HP.
- **Teruji Otomatis:** `dart analyze` bersih tanpa error dan **46 unit & widget test lulus** (`flutter test`).

### Teks Penjelasan (Acuan Bicara)
> *"Keunggulan utama FindIt dibanding sistem manual adalah keamanan verifikasi dan keandalan notifikasi. Bukti klaim mahasiswa tersimpan privat, admin memiliki catatan rahasia barang untuk verifikasi tatap muka di loker Pos BAAK, dan notifikasi HP selalu sinkron dengan riwayat notifikasi di dalam aplikasi. Dari sisi kualitas perangkat lunak, aplikasi juga sudah diverifikasi dengan static analysis tanpa issue serta 46 skenario unit dan widget test yang seluruhnya lulus."*

---

## Slide 8: Kesimpulan & Tips Tanya-Jawab (Q&A)

### Poin untuk Slide PPT
- **Kesimpulan:** FindIt mempermudah pelaporan, meningkatkan transparansi kasus kampus, dan mendorong budaya kejujuran civitas UBSI Kaliabang.

### Jawaban Cepat jika Ditanya Penguji
- **Q: Bagaimana jika orang mengaku-ngaku sebagai pemilik barang?**
  - **A:** *Pemilik harus mengunggah bukti kepemilikan ke bucket privat `claim-proofs`, lalu Admin mencocokkan bukti tersebut dan `secret_note` barang secara langsung di Pos BAAK sebelum menekan tombol Serah Terima.*
- **Q: Kenapa pakai Firebase FCM padahal sudah ada Supabase Realtime?**
  - **A:** *Supabase Realtime hanya aktif selama aplikasi dibuka. Agar pop-up notifikasi tetap muncul instan saat aplikasi ditutup total oleh user, kami menggabungkannya dengan Database Webhook + Edge Function ke Firebase Cloud Messaging (FCM).*
- **Q: Bagaimana mencegah satu barang diklaim berkali-kali oleh user yang sama?**
  - **A:** *Pada tabel `claims` terdapat constraint `unique (report_id, claimant_id)` di level database serta validasi status di aplikasi.*
