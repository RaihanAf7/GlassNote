# GlassNote: spesifikasi proyek Flutter

Kamu adalah agent yang membangun aplikasi Android (dan iOS bila memungkinkan) bernama **GlassNote** dengan Flutter. Aplikasi ini adalah pencatat serbaguna yang juga bisa menyimpan akun dan password (sosial media, game, email), dengan tampilan **liquid glass**. Semua teks antarmuka berbahasa Indonesia, kalimat biasa (sentence case).

Prototipe web sebagai acuan alur dan desain: https://claude.ai/artifact/LzHcTGvRMVxxY26eLjs6DK

## Cara kerja

1. Mulai dengan rencana (planning mode): tampilkan daftar langkah sebelum menulis kode.
2. Kerjakan per tahap pada bagian "Tahap pengerjaan". Setelah tiap tahap, jalankan `flutter analyze` dan `flutter run`, lalu perbaiki error sebelum lanjut.
3. Gunakan versi terbaru paket dari pub.dev dan baca dokumentasinya. API `google_sign_in` dan `firebase_auth` berubah antarversi, jangan menebak dari ingatan.
4. Jangan menyimpan password dalam teks polos di database.

## Teknologi

- Flutter stable terbaru, Dart null safety
- State management: `flutter_riverpod`
- Navigasi: `go_router`
- Penyimpanan lokal: `hive_flutter`
- Kunci enkripsi dan password pemilik: `flutter_secure_storage`, `crypto` (hash SHA-256 dengan salt), `encrypt` (AES) untuk isi catatan terkunci dan kolom password akun
- Login dan cloud: `firebase_core`, `firebase_auth`, `google_sign_in`, `cloud_firestore`
- Lainnya: `intl` (locale id_ID), `uuid`, `shared_preferences` (pengaturan ringan), `home_widget` (widget layar utama, tahap akhir)

## Struktur folder

```
lib/
  main.dart
  app/            router.dart, theme.dart
  core/glass/     glass_container.dart, glass_background.dart, glass_tab_bar.dart
  data/           note.dart, note_repository.dart, settings_repository.dart, crypto_service.dart, sync_service.dart
  features/
    notes/        notes_page.dart, note_editor_page.dart, note_card.dart
    search/       search_page.dart
    account/      account_page.dart, sync_info_sheet.dart
    library/      all_notes_page.dart, archive_page.dart, trash_page.dart
    theme/        theme_page.dart
    settings/     settings_page.dart, owner_password_sheet.dart
```

## Model data

`Note`: `id`, `title`, `body`, `color` (none, rose, amber, mint, sky, violet), `type` (biasa, akun), `platform`, `email`, `password` (terenkripsi), `locked`, `archived`, `trashed`, `updatedAt`, `syncedAt`.

`AppSettings`: `onlineBackup`, `syncOnStart`, `themeMode` (light, dark, system), `accent`, `fontSize` (small 14, medium 16, large 18), `sortMode` (default, color), `glassOpacity` (0.12 sampai 0.8), `autoBackup`, `secureBackup`, `lastSync`, `lastSyncCount`.

## Layar dan alur

**Navigasi utama:** 3 tab di bawah berupa bar kaca melayang: Catatan, Cari, Akun. Tombol + (FAB kaca) hanya di Catatan dan Semua catatan.

**1. Catatan (halaman pertama saat aplikasi dibuka)**
- Daftar kartu catatan, diurutkan sesuai pengaturan (terbaru, atau berdasarkan warna).
- Kartu menampilkan judul, pratinjau, tanggal, dan tint warna catatan.
- Catatan terkunci menampilkan ikon gembok dan teks "Isi disembunyikan", tanpa pratinjau. Ketuk catatan terkunci meminta password pemilik dulu.
- Tombol + membuka bottom sheet: "Catatan biasa" atau "Akun dan password".
- Keadaan kosong: "Belum ada catatan. Ketuk + untuk mulai menulis."

**2. Editor catatan**
- Judul besar, isi bebas. Untuk tipe akun: kolom Layanan, Email atau username, Password (disembunyikan, tombol lihat dan salin).
- Toolbar atas: kunci, warna, menu (arsipkan, pindah ke tong sampah).
- Simpan otomatis saat mengetik. Catatan yang kosong dihapus saat editor ditutup.
- Catatan di tong sampah: mode baca saja dengan aksi Pulihkan dan Hapus permanen.
- Setelah editor ditutup, catatan terkunci harus minta password lagi.

**3. Cari**
- Kolom pencarian kaca. Cari di judul, isi, dan layanan. Isi catatan terkunci tidak dicari, hanya judulnya.

**4. Akun**
- Kartu profil: label "Sudah login Google", nama, dan Gmail di bawah nama. Ada ikon titik tiga di samping kartu yang membuka sheet: sinkron terakhir dan jumlah catatan yang disinkronkan.
- Di bawah kartu: tombol **Sinkron** (dengan status "Menyinkronkan…").
- Titik tiga di kanan atas halaman: **Setelan akun** (ubah nama tampilan) dan **Keluar**.
- Belum login: tampilkan tombol "Masuk dengan Google".
- Di bawahnya daftar menu: Semua catatan, Arsip, Tong sampah (dengan aksi Kosongkan), Tema, Pengaturan. Tiap baris menampilkan jumlah catatan.

**5. Tema:** pilih Terang, Gelap, atau Otomatis, dan warna aksen (5 pilihan).

**6. Pengaturan** (urutan dan isi harus sama)
- Cadangan online: saklar, dan centang "Sinkron saat memulai".
- Umum: Layar dan warna bawaan (menuju Tema), Ukuran font bawaan (Kecil, Sedang, Besar).
- Urutkan: Urutan bawaan, Urutkan berdasarkan warna.
- Widget transparan: slider tingkat bening kartu kaca. Pada tahap akhir hubungkan juga ke widget layar utama Android.
- Keamanan: Buat atau ulang password pemilik (minta password lama dulu), Hapus password pemilik (membuka semua kunci setelah konfirmasi).
- Cadangkan: Cadangkan sekarang, Pulihkan cadangan, Cadangkan otomatis, Amankan cadangan otomatis dengan sandi pengguna.
- Tentang: Versi aplikasi (ambil dari `package_info_plus`).

## Desain liquid glass

- Gaya: modern dan tenang. Kaca dipakai hemat, hanya untuk tab bar melayang dan sheet. Kartu hampir solid, bukan kaca yang mencolok. Jangan memakai kilap gradien, highlight tepi mengilap, atau warna jenuh.
- Latar: abu-putih netral (terang `#F4F5F9`) dan hampir hitam (gelap `#0E1015`), dengan semburat warna sangat samar di sudut. Tanpa blob warna besar.
- `GlassContainer`: `ClipRRect` + `BackdropFilter(ImageFilter.blur(sigmaX: 18, sigmaY: 18))` + fill transparan sesuai `glassOpacity` (default 0.72) + border 1 px tipis + bayangan lembut. Tidak ada gradien kilap.
- Radius: kartu 18, grup pengaturan 18, sheet 24 di sudut atas, tab bar 24, tombol 14, FAB 18 (bentuk squircle, bukan lingkaran).
- Tint warna catatan: garis warna 3 px di sisi kiri kartu, ditambah tint 10 persen. Tombol utama berwarna aksen solid, tanpa gradien.
- Aksen default `#4F6BED`. Pilihan lain: `#E0558A`, `#12A37A`, `#E8890C`, `#7C5CE0`.
- Font: Plus Jakarta Sans (paket `google_fonts`), judul halaman 800, isi 400 sampai 600.
- Animasi hanya sebagai respons aksi: sheet naik, saklar bergeser. Hormati pengaturan "kurangi animasi".
- Kontras teks harus terbaca di atas kaca pada mode terang dan gelap. Kurangi blur bila performa buruk di perangkat murah.

## Animasi dan motion

Prinsip: gerakan harus menjawab aksi pengguna dan menunjukkan apa yang berubah. Singkat, halus, tidak menghalangi. Semua animasi dimatikan atau dipersingkat bila `MediaQuery.of(context).disableAnimations` bernilai true.

| Momen | Perilaku | Durasi dan kurva |
|---|---|---|
| Pindah halaman utama | Konten naik 12 px sambil memudar masuk, anak-anak daftar muncul bergantian dengan jeda 40 ms (maksimal 8 item). Hanya saat pindah halaman, bukan saat data berubah. | 380 ms, `Curves.easeOutCubic` |
| Tab bar | Latar penanda tab bergeser mengikuti tab aktif dengan sedikit membal. | 450 ms, `Curves.easeOutBack` |
| Buka dan tutup editor | Masuk dari kanan (geser 36 px plus memudar), keluar dengan arah sebaliknya. Pakai `CustomTransitionPage` di `go_router`. | masuk 340 ms, keluar 200 ms |
| Bottom sheet | Naik dari bawah dengan sedikit membal, latar gelap memudar. Saat ditutup turun dan memudar. | masuk 400 ms, keluar 180 ms |
| Tekan kartu dan tombol | Mengecil ke 0,98 (kartu) atau 0,93 (tombol ikon dan tab) saat ditekan, kembali saat dilepas. Pakai `AnimatedScale`. | 180 ms, `Curves.easeOut` |
| FAB | Mengecil dan berputar sambil memudar saat berpindah ke halaman yang tidak memakainya, dan muncul kembali dengan membal. | 250 ms, `Curves.easeOutBack` |
| Saklar | Bulatan bergeser dengan membal dan melebar sedikit saat ditahan. Jangan membangun ulang widget agar animasinya tetap jalan. | 300 ms, `Curves.easeOutBack` |
| Sinkron | Ikon sinkron berputar terus selama proses berjalan, teks berubah jadi "Menyinkronkan…". | 800 ms per putaran, linear |
| Password salah | Sheet bergetar ke kiri dan kanan dengan amplitudo mengecil, ditambah `HapticFeedback.heavyImpact()`. | 380 ms |
| Kunci catatan | Ikon gembok membal dari kecil dan sedikit miring saat dikunci atau dibuka, ditambah `HapticFeedback.selectionClick()`. | 450 ms, `Curves.elasticOut` |
| Toast | Naik 12 px sambil memudar masuk, hilang otomatis setelah 2 detik. | 250 ms |
| Ganti tema | Warna latar dan kartu berubah halus lewat `AnimatedTheme`. | 300 ms |

Catatan implementasi:
- Buat satu file `core/motion.dart` berisi konstanta durasi dan kurva di atas, supaya seluruh aplikasi konsisten dan mudah diubah.
- Gunakan animasi implisit (`AnimatedContainer`, `AnimatedScale`, `AnimatedSwitcher`, `AnimatedOpacity`) selama bisa. Pakai `AnimationController` hanya untuk gerakan berulang atau bertahap seperti putaran sinkron dan getaran.
- Daftar catatan memakai `ListView.builder`. Jeda bergantian hanya untuk item yang terlihat saat halaman pertama kali muncul, jangan untuk item yang digulir.
- Jangan menambah animasi dekoratif yang berjalan sendiri (misalnya latar yang bergerak terus), karena boros baterai dan mengganggu.

## Keamanan

- Password pemilik: simpan hash SHA-256 dengan salt acak di `flutter_secure_storage`, jangan simpan password aslinya.
- Kunci AES untuk isi catatan terkunci dan kolom password akun dibuat acak sekali dan disimpan di `flutter_secure_storage`.
- Tambahkan opsi biometrik (`local_auth`) sebagai alternatif membuka catatan terkunci setelah password pemilik dibuat.
- Aktifkan `FLAG_SECURE` pada layar editor catatan terkunci agar tidak bisa di-screenshot.
- Cadangan dengan "sandi pengguna" harus dienkripsi sebelum dikirim ke cloud.

## Sinkron dan cloud

- Login: Google Sign-In lewat Firebase Auth. Data di Firestore pada `users/{uid}/notes/{noteId}`.
- Strategi sinkron: last-write-wins berdasarkan `updatedAt`. Catatan lokal tetap jadi sumber utama, aplikasi harus berfungsi penuh tanpa login dan tanpa internet.
- Tombol Sinkron mengirim perubahan lokal dan mengambil perubahan cloud, lalu memperbarui `lastSync` dan `lastSyncCount`.
- Bila "Sinkron saat memulai" aktif dan sudah login, sinkron berjalan otomatis saat aplikasi dibuka.
- Konfigurasi manual yang harus dibantu ke pengguna: buat proyek Firebase, jalankan `flutterfire configure`, aktifkan provider Google di Authentication, dan daftarkan SHA-1 serta SHA-256 debug key Android.

## Tahap pengerjaan

1. **Fondasi:** buat proyek, tambahkan paket, tema terang dan gelap, `GlassContainer`, latar gradien, tab bar kaca, dan router.
2. **Catatan lokal:** model, Hive, daftar catatan, editor, warna, arsip, tong sampah, pencarian, pengurutan.
3. **Keamanan:** password pemilik, enkripsi, kunci catatan, biometrik.
4. **Pengaturan dan tema:** semua opsi di atas, tersimpan permanen.
5. **Login dan sinkron:** Firebase, Google Sign-In, halaman Akun, sinkron, cadangan.
6. **Widget layar utama dan poles:** `home_widget`, status kosong, aksesibilitas (label semantik, ukuran sentuh minimal 48 dp), uji di perangkat nyata.
7. **Rilis:** ikon aplikasi, nama paket, `flutter build appbundle`.

## Kriteria selesai

- Semua layar dan opsi di atas ada dan berfungsi, kecuali yang bergantung pada konfigurasi Firebase pengguna, yang harus tetap berjalan dalam mode offline.
- Aplikasi bisa dibuka tanpa login dan semua fitur catatan jalan offline.
- `flutter analyze` bersih, tanpa peringatan.
- Tidak ada password atau kunci tertulis di kode atau di repositori.
