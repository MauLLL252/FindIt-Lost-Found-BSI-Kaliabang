<div align="center">
  <img src="assets/images/findit_logo.png" alt="FindIt BSI Kaliabang Logo" width="110" />
  <h1>FindIt - BSI Kaliabang</h1>
  <p>
    <strong>Aplikasi Lost &amp; Found Kampus Universitas Bina Sarana Informatika (UBSI) Kampus Kaliabang</strong>
  </p>
  <p>
    <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Supabase-PostgreSQL%20%26%20Realtime-3ECF8E?logo=supabase&logoColor=white" alt="Supabase" />
    <img src="https://img.shields.io/badge/Firebase-Cloud%20Messaging-FFCA28?logo=firebase&logoColor=black" alt="Firebase FCM" />
    <img src="https://img.shields.io/badge/Design-Neo--Brutalism-1D5AEF" alt="Neo-Brutalism" />
  </p>
</div>

---

## Tentang Aplikasi

**FindIt - BSI Kaliabang** adalah aplikasi mobile berbasis Flutter untuk membantu civitas akademika UBSI Kampus Kaliabang melaporkan barang hilang, menitipkan barang temuan, mengajukan klaim kepemilikan, serta mencatat serah terima barang secara transparan melalui **Posko BAAK**.

---

## Fitur Utama

### Mahasiswa & Civitas

- **Beranda & Feed Aktif:** Menampilkan laporan kehilangan dan temuan barang yang sedang aktif.
- **Lapor Hilang & Titip Temuan:** Formulir pelaporan lengkap dengan kategori, lokasi, waktu kejadian, dan unggah foto.
- **Konfirmasi Menemukan Barang:** Tombol _Saya Menemukan Ini_ langsung terhubung ke laporan kehilangan terkait tanpa membuat laporan ganda.
- **Klaim & Lacak Progres:** Pengajuan klaim kepemilikan dengan bukti dan pelacakan status secara _real-time_.
- **Notifikasi In-App & Push HP (FCM):** Pemberitahuan otomatis dengan logo FindIt saat status laporan berubah, termasuk saat aplikasi ditutup.
- **Riwayat Kasus Kampus:** Transparansi tingkat penyelesaian kasus kehilangan dan temuan di kampus.
- **Peringkat Kejujuran & Katalog Hadiah:** Sistem poin kejujuran, _leaderboard_ civitas, dan penukaran kupon cinderamata kampus.

### Admin Posko BAAK

- **Command Center Pos BAAK:** Ringkasan antrean verifikasi laporan, klaim tertunda, dan catatan shift petugas.
- **Verifikasi, Pencocokan & Loker:** Manajemen status laporan, pencocokan barang hilang–temuan, serta pengelolaan loker penyimpanan (`BOX 01–08`).
- **Serah Terima Walk-In & Online:** Pencatatan serah terima barang langsung di loket BAAK maupun via klaim terverifikasi.
- **Kelola Hadiah & Kupon:** Pengelolaan stok, gambar cinderamata, dan validasi penukaran kupon mahasiswa.

---

## Tampilan Aplikasi


|            Beranda & Feed             |                       Riwayat Kasus                       |                     Katalog Hadiah                      |           Peringkat Kejujuran           |
| :-----------------------------------: | :-------------------------------------------------------: | :-----------------------------------------------------: | :-------------------------------------: |
| ![Beranda](docs/screenshots/home.png) | ![Jelajahi Laporan](docs/screenshots/explore_reports.png) | ![Aktivitas Klaim](docs/screenshots/claim_activity.png) | ![Profil](docs/screenshots/profile.png) |

---

## Dokumentasi Database & Flowchart

- **Skema Database, ERD & Storage Buckets:** [docs/DATABASE.md](docs/DATABASE.md)
- **Flowchart Alur User & Admin:** [docs/FLOWCHART.md](docs/FLOWCHART.md)

---

## Struktur Proyek

```text
findit_bsi_kla/
├── android/                     # Konfigurasi Android, Gradle, google-services.json, ikon aplikasi
├── assets/images/               # Logo FindIt dan ikon fitur
├── docs/
│   ├── DATABASE.md              # Dokumentasi skema database & ERD
│   └── screenshots/             # Folder screenshot aplikasi untuk README
├── lib/
│   ├── app/                     # Tema Neo-Brutalism & GoRouter
│   ├── core/                    # Konfigurasi Supabase, notifikasi lokal & FCM, widget bersama
│   ├── features/                # Modul auth, home, reports, claims, notifications, leaderboard, rewards, profile, admin
│   └── shared/                  # Provider umum & sinkronisasi realtime
├── supabase/
│   ├── functions/               # Edge Function send-push-notification (FCM v1)
│   └── migrations/              # Skrip migrasi SQL PostgreSQL berurutan
└── test/                        # Unit & widget test Flutter
```

---

## Cara Menjalankan & Build APK

1. **Install dependensi:**
   ```bash
   flutter pub get
   ```
2. **Jalankan di perangkat / emulator:**
   ```bash
   flutter run --dart-define=SUPABASE_URL=<URL_SUPABASE> --dart-define=SUPABASE_ANON_KEY=<ANON_KEY>
   ```
3. **Build APK Release:**
   ```bash
   flutter build apk --release --dart-define=SUPABASE_URL=<URL_SUPABASE> --dart-define=SUPABASE_ANON_KEY=<ANON_KEY>
   ```
4. **Verifikasi analisis & test:**
   ```bash
   dart analyze lib test
   flutter test
   ```
