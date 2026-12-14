# 01 — STITCH DESIGN BRIEF
## FindIt — Lost & Found BSI Kaliabang

**Dokumen:** Panduan UI/UX untuk Google Stitch  
**Platform:** Mobile app, Android-first, Flutter + Material 3  
**Bahasa antarmuka:** Bahasa Indonesia  
**Status:** Design brief awal; gunakan sebagai sumber kebenaran desain.

---

## 1. Ringkasan produk

FindIt adalah aplikasi Lost & Found untuk lingkungan Universitas Bina Sarana Informatika (UBSI) Kampus Kaliabang. Aplikasi membantu mahasiswa melaporkan barang hilang, melaporkan barang temuan, mencari barang, mengajukan klaim kepemilikan, dan memantau proses pengembalian melalui admin.

Aplikasi juga memiliki reward sederhana: pengguna memperoleh poin ketika laporan barang temuan diverifikasi dan barang berhasil dikembalikan. Poin dapat ditukarkan dengan hadiah kampus yang tersedia. Leaderboard menampilkan kontributor dengan jumlah barang berhasil dikembalikan terbanyak.

**Prinsip utama:** fokus pada penyelesaian kehilangan dan pengembalian barang. Jangan menambahkan fitur sosial, chat, marketplace, misi harian, level kompleks, atau gamifikasi berlebihan.

## 2. Target pengguna dan role

### Mahasiswa / User
- Membuat laporan barang hilang.
- Membuat laporan barang ditemukan.
- Menjelajahi dan mencari laporan.
- Mengajukan klaim terhadap barang temuan.
- Memantau status laporan dan klaim.
- Melihat poin, menukar hadiah, dan melihat leaderboard.

### Admin
- Memverifikasi laporan kehilangan dan temuan.
- Memeriksa klaim kepemilikan.
- Memperbarui proses serah terima.
- Mengelola hadiah dan stok.
- Memproses penukaran hadiah.

Admin menggunakan aplikasi Flutter yang sama dengan mahasiswa, tetapi navigasi dan halaman admin hanya muncul untuk role admin.

## 3. Arah visual

Buat antarmuka yang:
- Modern, bersih, ramah mahasiswa, dan profesional.
- Menggunakan Material 3.
- Mengutamakan keterbacaan, hierarki informasi, dan navigasi sederhana.
- Menggunakan warna biru sebagai warna utama, putih / surface netral sebagai latar, dan warna status yang konsisten.
- Menghindari tampilan terlalu ramai, gradient berlebihan, dekorasi 3D, dan gaya yang terlihat seperti template generik AI.

### Design tokens awal
Gunakan token berikut sebagai titik awal dan sesuaikan secara konsisten:
- Primary: `#2457C5` (biru)
- Primary dark: `#173B8F`
- Secondary: `#20A4A8` (teal)
- Background: `#F7F8FA`
- Surface: `#FFFFFF`
- Text primary: `#172033`
- Text secondary: `#667085`
- Success: `#168A55`
- Warning: `#D98A16`
- Error: `#D14343`
- Border: `#E6E9EF`

Gunakan font sans-serif yang mudah dibaca (misalnya Inter atau font bawaan Material 3). Radius card 12–16 px, tombol utama 12 px, dan spacing berbasis kelipatan 4/8.

## 4. Navigasi mahasiswa

Gunakan bottom navigation maksimal 4 item:
1. **Beranda** — ringkasan, pintasan, dan laporan terbaru.
2. **Jelajahi** — daftar laporan hilang dan ditemukan, pencarian, filter.
3. **Laporan Saya** — laporan milik pengguna dan statusnya.
4. **Profil** — profil, poin, reward, leaderboard, dan pengaturan.

Tombol aksi utama “Buat Laporan” dapat ditampilkan sebagai tombol prominent di Beranda, bukan tab tambahan.

## 5. Daftar layar yang harus didesain

### A. Autentikasi
1. Splash screen — logo FindIt dan identitas “Lost & Found BSI Kaliabang”.
2. Login — email dan password, validasi, lupa password.
3. Registrasi — nama lengkap, NIM, email, password, konfirmasi password.
4. Lupa password — input email dan instruksi reset.

### B. Area mahasiswa
5. Beranda:
   - Sapaan dan nama pengguna.
   - Ringkasan laporan aktif milik pengguna.
   - Tombol “Laporkan Barang Hilang” dan “Laporkan Barang Temuan”.
   - Laporan barang terbaru.
   - Ringkasan poin pengguna dan tautan ke Reward.
6. Jelajahi:
   - Search bar.
   - Segmented filter “Semua”, “Hilang”, “Ditemukan”.
   - Filter kategori dan lokasi (gunakan bottom sheet).
   - Card laporan berisi foto, nama barang, lokasi, tanggal, dan status.
   - Empty state jika belum ada hasil.
7. Detail laporan:
   - Foto barang.
   - Nama, kategori, deskripsi, lokasi, tanggal kejadian.
   - Tipe laporan dan status.
   - Informasi publik yang aman.
   - Tombol “Ajukan Klaim” hanya untuk laporan barang ditemukan yang masih aktif.
   - Jangan tampilkan informasi sensitif atau bukti rahasia pemilik.
8. Form laporan:
   - Pilihan tipe: barang hilang / barang ditemukan.
   - Nama barang, kategori, deskripsi, lokasi, tanggal kejadian.
   - Upload foto (wajib disarankan untuk barang temuan; opsional untuk kehilangan).
   - Catatan tambahan opsional.
   - Ringkasan sebelum kirim dan konfirmasi berhasil.
9. Laporan Saya:
   - Tab “Semua”, “Hilang”, “Ditemukan”.
   - Status badge dan tanggal.
   - Masuk ke detail tracking.
10. Tracking laporan:
   - Progress stepper: Laporan dibuat → Menunggu verifikasi → Aktif dipublikasikan → Proses klaim / pencarian → Selesai.
   - Timeline riwayat status dengan waktu dan catatan admin.
   - Durasi pencarian dihitung sejak laporan disetujui admin, bukan sejak dibuat.
   - Jika ditolak, tampilkan alasan penolakan dan status terminal.
11. Ajukan klaim:
   - Form bukti kepemilikan yang tidak dipublikasikan.
   - Pertanyaan pembeda yang hanya diketahui pemilik (misalnya ciri khusus, isi, atau detail).
   - Upload bukti opsional.
   - Peringatan bahwa klaim akan diperiksa admin.
12. Detail klaim:
   - Status menunggu / disetujui / ditolak.
   - Catatan admin yang aman ditampilkan.
13. Notifikasi:
   - Daftar notifikasi terkait verifikasi, klaim, pengembalian, dan penukaran reward.
14. Profil:
   - Nama, NIM, email.
   - Ringkasan barang berhasil dikembalikan.
   - Total poin.
   - Pintasan Reward dan Leaderboard.
   - Logout.

### C. Reward dan leaderboard (fitur sederhana)
15. Reward:
   - Saldo poin.
   - Daftar hadiah aktif dengan foto/ikon, nama, deskripsi singkat, poin yang diperlukan, dan stok.
   - Tombol “Tukarkan” aktif jika poin dan stok mencukupi.
   - Konfirmasi penukaran.
16. Riwayat penukaran:
   - Kode penukaran.
   - Nama hadiah, poin yang dipakai, tanggal, status.
   - Instruksi pengambilan hadiah langsung di kampus.
17. Leaderboard:
   - Peringkat berdasarkan jumlah barang yang berhasil dikembalikan, bukan jumlah laporan yang dibuat.
   - Tampilkan nama singkat/inisial, avatar opsional, jumlah pengembalian, dan peringkat.
   - Tab periode “Bulan ini” dan “Sepanjang masa”.
   - Tampilkan posisi pengguna sendiri.
   - Jangan menampilkan NIM, email, nomor telepon, atau detail pribadi.

### D. Area admin
18. Admin dashboard:
   - Ringkasan laporan menunggu verifikasi, laporan aktif, klaim menunggu, dan penukaran menunggu.
   - Daftar tugas terbaru.
19. Antrean verifikasi laporan:
   - Filter tipe laporan dan status.
   - Card laporan dan waktu masuk.
20. Detail verifikasi laporan:
   - Semua detail dan foto laporan.
   - Tombol Setujui / Tolak.
   - Alasan penolakan wajib jika ditolak.
21. Antrean klaim:
   - Daftar klaim menunggu.
22. Detail verifikasi klaim:
   - Detail barang dan jawaban/bukti klaim.
   - Tombol Setujui / Tolak dengan catatan.
23. Konfirmasi pengembalian:
   - Ringkasan laporan dan klaim.
   - Konfirmasi barang telah diserahkan.
   - Tanggal serah terima dan catatan.
24. Pengelolaan reward:
   - Daftar hadiah, tambah/edit hadiah, aktif/nonaktif, stok, biaya poin.
25. Antrean penukaran:
   - Kode penukaran, pengguna, hadiah, poin, status.
   - Tombol tandai “Sudah diserahkan”.

## 6. Komponen UI yang reusable

- `AppStatusChip` — status laporan/claim/redemption.
- `ReportCard` — kartu laporan.
- `ReportTypeSelector` — hilang / ditemukan.
- `CategorySelector`.
- `ImagePickerField`.
- `ReportTimeline` — riwayat status.
- `ProgressStepper`.
- `EmptyState`.
- `RewardCard`.
- `PointsBalanceCard`.
- `LeaderboardRow`.
- `AdminQueueCard`.
- `ConfirmActionDialog`.

## 7. Status dan label yang digunakan

### Status laporan
- `pending` → Menunggu verifikasi
- `active` → Aktif / Sedang dicari (untuk laporan hilang) atau Tersedia (untuk barang temuan)
- `rejected` → Ditolak
- `matched` → Ada kecocokan / proses klaim
- `completed` → Selesai / Barang dikembalikan
- `closed` → Ditutup

### Status klaim
- `pending` → Menunggu pemeriksaan
- `approved` → Disetujui
- `rejected` → Ditolak
- `completed` → Pengembalian selesai

### Status penukaran
- `pending` → Menunggu pengambilan
- `fulfilled` → Hadiah sudah diserahkan
- `cancelled` → Dibatalkan / dikembalikan poinnya

## 8. Aturan UX penting

- Selalu tampilkan loading, error, empty, dan success state.
- Form memiliki validasi dan pesan kesalahan yang jelas.
- Jangan mengandalkan warna saja untuk membedakan status; sertakan teks.
- Tindakan penting (hapus, tolak, tukar poin, konfirmasi serah terima) memerlukan dialog konfirmasi.
- Admin harus melihat alasan dan bukti sebelum mengambil keputusan.
- Jangan tampilkan bukti kepemilikan pada halaman publik.
- Jangan tampilkan kontak pribadi pelapor secara publik.
- Hindari chat internal untuk versi awal; gunakan proses klaim dan admin sebagai perantara.
- Buat layout responsif untuk ukuran layar Android umum.

## 9. Output yang diminta dari Stitch

Buat desain high-fidelity untuk seluruh layar utama, dengan prioritas:
1. Login / Register.
2. Beranda mahasiswa.
3. Jelajahi dan detail barang.
4. Form laporan.
5. Tracking.
6. Profil + Reward.
7. Leaderboard.
8. Admin dashboard + verifikasi.

Pastikan semua layar memakai design system yang sama. Gunakan data dummy yang realistis tetapi jangan menganggapnya sebagai data nyata. Hubungkan layar dengan alur prototipe yang masuk akal.

**Catatan handoff:** Hasil Stitch akan menjadi referensi visual untuk implementasi Flutter. Jangan mengubah alur bisnis atau menambah fitur baru tanpa memperbarui spesifikasi produk.
