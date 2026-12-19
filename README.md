# GlassNote

**Catatan Pribadi yang Jernih, Aman, dan Terenkripsi.**

Aplikasi catatan Android berbasis Flutter dengan antarmuka *frosted liquid glass*, enkripsi lokal **AES-256-GCM**, autentikasi biometrik, dan sinkronisasi cloud otomatis via Firebase.

[**Download APK v1.0.0**](https://github.com/RaihanAf7/GlassNote/releases/download/v1.0.0/app-release.apk) •
[**Lihat Releases**](https://github.com/RaihanAf7/GlassNote/releases)

## Tampilan Aplikasi (Screenshot)

> Pastikan ke-5 file screenshot sudah diunggah ke folder yang sama dengan `README.md` (atau sesuaikan path-nya jika diletakkan di dalam folder `assets/screenshots/`).

| Catatan | Cari | Akun | Tema | Pengaturan |
| :---: | :---: | :---: | :---: | :---: |
| <img src="WhatsApp%20Image%202026-12-19%20at%2018.27.30_2.jpeg" width="180" alt="Catatan GlassNote" /> | <img src="WhatsApp%20Image%202026-12-19%20at%2018.27.31_2.jpeg" width="180" alt="Cari GlassNote" /> | <img src="WhatsApp%20Image%202026-12-19%20at%2018.27.31%20(1)_2.jpeg" width="180" alt="Akun GlassNote" /> | <img src="WhatsApp%20Image%202026-12-19%20at%2018.27.32%20(1)_2.jpeg" width="180" alt="Tema GlassNote" /> | <img src="WhatsApp%20Image%202026-12-19%20at%2018.27.32_2.jpeg" width="180" alt="Pengaturan GlassNote" /> |

## Fitur Utama

* **Enkripsi End-to-End di Perangkat** — Catatan yang dikunci dienkripsi langsung secara lokal sebelum disimpan atau disinkronkan ke cloud. Kunci enkripsi dilindungi oleh *password pemilik*.

* **Kunci Biometrik** — Buka catatan sensitif dengan cepat menggunakan sidik jari / biometrik perangkat tanpa perlu mengetik ulang password setiap saat.

* **Antarmuka Liquid Glass** — Desain modern dengan efek *frosted glass*, dukungan **Mode Sistem / Terang / Gelap**, **8 pilihan warna aksen**, serta slider **transparansi kaca** real-time.

* **Offline-First & Sinkronisasi Cloud** — Semua catatan tersimpan cepat di penyimpanan lokal (**Hive**) dan otomatis disinkronkan ke **Firebase Realtime Database** saat terhubung internet.

* **Pencarian Cepat & Aman** — Cari judul catatan secara instan tanpa membuka isi catatan yang sedang terkunci.

* **Manajemen Lengkap** — Dilengkapi fitur **Arsip**, **Tong sampah**, pengurutan **Terbaru / Per warna**, serta **Widget layar utama** Android.

## Stack Teknologi

| Kategori | Teknologi | 
| ----- | ----- | 
| **Framework** | Flutter & Dart | 
| **State Management** | Riverpod | 
| **Penyimpanan Lokal** | Hive | 
| **Backend & Cloud** | Firebase Auth & Firebase Realtime Database | 
| **Autentikasi** | `google_sign_in` & `local_auth` (Biometrik) | 
| **Keamanan** | `flutter_secure_storage` & enkripsi perangkat | 

## Instalasi (Pengguna Android)

1. Unduh file **`app-release.apk`** dari halaman [GlassNote v1.0.0 Release](https://github.com/RaihanAf7/GlassNote/releases/download/v1.0.0/app-release.apk) (55,2 MB).

2. Buka file APK yang sudah diunduh di HP Android (Android 8.0+).

3. Jika muncul peringatan *"Install unknown apps"*, aktifkan izin instalasi dari browser/file manager lalu lanjutkan pemasangan.

## Menjalankan dari Source Code (Developer)

### Prasyarat

* Flutter SDK (versi stabil terbaru)

* Android Studio / VS Code dengan Android SDK

* Proyek Firebase yang sudah dikonfigurasi (`google-services.json` di `android/app/`)

### Langkah-langkah

```bash
# 1. Clone repository
git clone https://github.com/RaihanAf7/GlassNote.git
cd GlassNote

# 2. Pasang dependencies
flutter pub get

# 3. Jalankan aplikasi di perangkat/emulator
flutter run
```

### Build APK Release

```bash
# Pastikan release keystore & android/key.properties sudah dikonfigurasi
flutter clean
flutter pub get
flutter build apk --release
```

File hasil build akan tersedia di:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Struktur Proyek Singkat

```text
GlassNote/
├── android/          # Konfigurasi build & signing Android
├── assets/           # Ikon, gambar, dan aset aplikasi
├── ios/              # Konfigurasi iOS
├── lib/              # Source code utama Flutter (UI, Riverpod, Services)
├── database.rules.json
├── pubspec.yaml
└── README.md
```

## Catatan Keamanan

* `password pemilik` digunakan untuk membungkus kunci enkripsi catatan yang terkunci. Pastikan kamu mengingatnya saat berpindah perangkat baru karena password ini **tidak dapat dipulihkan jika lupa**.

* Jangan pernah mengunggah file `upload-keystore.jks` atau `android/key.properties` ke repository publik.

## Pengembang

**Raihan Akhdan Fadhillah** — [@RaihanAf7](https://github.com/RaihanAf7)
