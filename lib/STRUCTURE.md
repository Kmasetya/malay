# Struktur Folder `lib/`

```
lib/
├── main.dart                        # Entry point → MyApp → CustomNavbar
│
└── src/
    ├── core/
    │   └── navbar.dart              # Bottom navigation bar (CustomNavbar)
    │
    └── pages/
        ├── home/
        │   ├── home.dart            # Halaman Dashboard (index 0)
        │   └── notifkasi.dart       # Halaman notifikasi (push dari home)
        │
        ├── lokasi/
        │   └── lokasi.dart          # Halaman Peta/Maps (index 1)
        │
        ├── scan/
        │   ├── scan.dart            # Halaman Scan Wajah – Full Screen (index 2)
        │   └── hasil_scan.dart      # Hasil deteksi wajah (push dari scan)
        │
        ├── history/
        │   └── history.dart         # Halaman Riwayat (index 3)
        │
        ├── profil/
        │   ├── profil.dart          # Halaman Profil (index 4)
        │   └── ubah_profil.dart     # Edit profil (push dari profil)
        │
        └── obat/
            ├── obat.dart            # Daftar obat (push dari profil)
            ├── minum.dart           # Atur jadwal minum (push dari profil)
            └── atur_jam.dart        # Time picker alarm (push dari obat/minum)
```

## Alur Navigasi

```
MyApp
 └── CustomNavbar  (core/navbar.dart)
      ├── [0] HomePage       ──push──▶ NotifkasiPage
      ├── [1] LokasiPage
      ├── [2] ScanPage       ──push──▶ HasilScanPage ──popUntil──▶ root
      ├── [3] HistoryPage
      └── [4] ProfilPage     ──push──▶ UbahProfilPage
                             ──push──▶ ObatPage  ──push──▶ AturJamPage
                             ──push──▶ MinumPage ──push──▶ AturJamPage
```

## Konvensi Penamaan

| Tipe          | Konvensi           | Contoh              |
|---------------|--------------------|---------------------|
| File halaman  | `snake_case.dart`  | `hasil_scan.dart`   |
| Class widget  | `PascalCasePage`   | `HasilScanPage`     |
| Class private | `_PascalCase`      | `_WaveChartPainter` |
| Method build  | `_buildNamaWidget` | `_buildHeader()`    |
| State class   | `_NamaPageState`   | `_HomePageState`    |
