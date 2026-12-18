# Flowchart Alur Kegiatan — FindIt BSI Kaliabang

Flowchart ini menggambarkan alur interaksi utama antara **User (Mahasiswa / Civitas)** dan **Admin (Posko BAAK)** pada aplikasi **FindIt - BSI Kaliabang**.

---

## 1. Diagram Flowchart (User & Admin)

```mermaid
flowchart LR
    subgraph USER["USER (Mahasiswa / Civitas)"]
        U1([Mulai & Login]) --> U2{Pilih Aktivitas}
        U2 -->|Lapor Hilang / Titip Temuan| U3[Isi Form, Kategori & Foto]
        U3 --> U4[Kirim Laporan\nStatus: Pending]
        U2 -->|Temukan Barang Hilang| U5[Klik Saya Menemukan\nIsi Lokasi & Bukti]
        U2 -->|Klaim Barang Temuan| U6[Ajukan Klaim & Bukti Kepemilikan]
        U7[Terima Notifikasi In-App & Push HP] --> U8[Ambil Barang di Pos BAAK /\nTukar Poin di Katalog Hadiah]
        U8 --> U9([Selesai])
    end

    subgraph ADMIN["ADMIN (Posko BAAK)"]
        A1[Terima Antrean Laporan Pending] --> A2{Laporan Valid?}
        A2 -->|Ya| A3[Verifikasi & Tayangkan\nStatus: Active + Loker BOX 01-08]
        A2 -->|Tidak| A4[Tolak Laporan\nStatus: Rejected]
        A5[Verifikasi Klaim / Kecocokan] --> A6{Bukti Cocok?}
        A6 -->|Ya| A7[Serah Terima di Pos BAAK\nOnline / Walk-In\nStatus: Completed + Poin]
        A6 -->|Tidak| A8[Tolak Klaim]
    end

    U4 --> A1
    U5 --> A5
    U6 --> A5
    A3 --> U7
    A4 --> U7
    A7 --> U7
    A8 --> U7
```

---

## 2. Ringkasan Peran

| Aktor | Kegiatan Utama |
|---|---|
| **User (Mahasiswa / Civitas)** | Login, membuat laporan hilang/titip temuan, mengonfirmasi penemuan barang (*Saya Menemukan*), mengajukan klaim dengan bukti, menerima notifikasi in-app & push HP (FCM), serta menukar poin kejujuran di katalog hadiah. |
| **Admin (Posko BAAK)** | Memverifikasi laporan masuk (`active`/`rejected`), mengelola loker penyimpanan (`BOX 01–08`), mencocokkan laporan hilang–temuan, memverifikasi klaim, melakukan serah terima (*Online* maupun *Walk-In*), serta mengelola hadiah & kupon. |
