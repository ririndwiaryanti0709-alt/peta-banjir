# PetaBanjir — Pemetaan Banjir Berbasis Laporan Warga

Aplikasi mobile Flutter (Android & iOS) untuk memetakan titik banjir secara *real-time* berbasis laporan warga, dibangun dengan arsitektur **MVVM murni**, *state management* **Provider** (`ChangeNotifier`), peta OpenStreetMap (`flutter_map`), serta backend Firebase (Auth, Cloud Firestore, FCM) yang 100% gratis pada paket Spark dan memiliki abstraksi *repository* siap migrasi ke Supabase.

---

## Anggota Kelompok & NIM

| No | Nama | NIM |
|---:|---|---|
| 1 | Bagas Syahputra Pratama | `09010582529101` |
| 2 | M. Akbar Al Faris | `09010582529112` |
| 3 | Thoha Adhiyaksa | `09010582529096` |
| 4 | Ririn Dwi Aryanti | `09010282529082` |
| 5 | Kheyla Arrya Putri Leonardo | `09010582529094` |
| 6 | Rahma Yuliana | `09010582529119` |

---

## Fitur Utama

- **Peta Banjir Real-time & Geofencing 500 m**:
  - Menampilkan posisi pengguna (`geolocator` — single read + live stream `distanceFilter: 25 m`) dan marker banjir dari Cloud Firestore secara *real-time*.
  - Penanganan lengkap izin lokasi ditolak sementara, ditolak permanen (*Buka Pengaturan*), dan GPS mati (*Aktifkan GPS*).
  - Warna marker berdasarkan keparahan: **Ringan** (`< 30 cm`, Kuning), **Sedang** (`30–70 cm`, Oranye), **Berat** (`> 70 cm`, Merah), dan **Surut / Selesai** (Hijau).
  - *Marker clustering* otomatis saat *zoom out* (`flutter_map_marker_cluster`), layer **Heatmap**, **Pencarian Alamat/Wilayah** (Nominatim OSM), info **Curah Hujan Terkini** (Open-Meteo), serta **Banner Peringatan Geofence** bila ada banjir aktif dalam radius 500 m.
- **Lapor Banjir**:
  - Lokasi otomatis dari GPS dan dapat digeser manual di peta interaktif.
  - Pemilihan tinggi air via slider maupun preset kondisi darurat (*Mata kaki*, *Lutut*, *Pinggang*, *Dada*).
  - Unggah 1–3 foto (kamera/galeri) dengan kompresi otomatis (`flutter_image_compress`) + mode *inline base64 Data URI* agar tetap gratis tanpa Firebase Storage.
  - Kedaluwarsa otomatis setelah **24 jam** tanpa konfirmasi terbaru.
- **Konfirmasi & Verifikasi Warga**:
  - Tombol **Masih banjir** atau **Sudah surut** (otomatis menandai surut jika `recedeCount >= 3` dan `recedeCount > confirmCount`), dibatasi **1 konfirmasi per pengguna per laporan**.
- **Daftar Laporan dengan Infinite Scroll & Cache-First TTL**:
  - Pencarian kata kunci, ringkasan aktif/berat, urutan *Terbaru* / *Terdekat*, *pull-to-refresh*, *pagination* (*infinite scroll* + tombol *Muat Lebih Banyak*), *loading skeleton*, error state ramah dengan tombol **Coba Lagi**, serta **Cache-First TTL 5 menit** dengan fallback offline di `SharedPreferences`.
- **Riwayat Saya & Pengaturan**:
  - Edit tinggi air/deskripsi, tandai sudah surut, atau hapus laporan milik sendiri.
  - Tema Terang / Gelap / Sistem, penautan akun anonim ke email, tombol **Hapus Cache Laporan**, serta integrasi **FCM** lengkap (`@pragma('vm:entry-point') firebaseMessagingBackgroundHandler`, *foreground/background/terminated handlers*, langganan topik `flood_alerts_<geohash4>`, dan **Riwayat Notifikasi FCM**).

---

## Arsitektur Aplikasi (MVVM + Dependency Injection)

Seluruh kode dipisahkan per layer pada `lib/`:

- `lib/models/` — Model data *immutable* (`FloodReport`, `FloodSeverity`, `ReportFilter`, `AuthUser`, `AppSettings`, `NotificationItem`, `WeatherSnapshot`, `PlaceSearchResult`) dengan `copyWith()`, `toJson()`, dan `fromJson()` tanpa ketergantungan UI (`material.dart`).
- `lib/core/` — Konstanta, fungsi murni (`FloodLogic` di `lib/core/utils/flood_logic.dart`), tema, router (`go_router`), error mapping, dan widget generik.
- `lib/services/` — Abstraksi & implementasi layanan perangkat/eksternal (`LocationService`, `ImageService`, `LocalStorageService`, `NotificationService`, `WeatherService`, `PlaceSearchService`).
- `lib/repositories/` — Abstraksi & implementasi sumber data (`AuthRepository`, `FloodReportRepository`, `MediaStorageRepository` beserta implementasi Firebase dan Mock).
- `lib/viewmodels/` — `ChangeNotifier` murni (`AuthViewModel`, `MapViewModel`, `ReportListViewModel`, `CreateReportViewModel`, `HistoryViewModel`, `SettingsViewModel`) dengan *constructor DI*, guard `_disposed`, dan pembersihan `StreamSubscription` di `dispose()`.
- `lib/views/` — UI deklaratif yang hanya mengamati state (`context.watch`, `Consumer`, `context.read`) dan meneruskan aksi pengguna ke ViewModel.

```mermaid
flowchart LR
    V["Views<br/>(lib/views/*)<br/>context.watch / read"] -->|"aksi pengguna"| VM["ViewModels<br/>(lib/viewmodels/*)<br/>ChangeNotifier + notifyListeners()"]
    VM -->|"state & notifikasi"| V
    VM -->|"abstraksi DI"| R["Repositories & Services<br/>(lib/repositories/*, lib/services/*)"]
    R -->|"implementasi konkret"| DS["Data Sources<br/>(Cloud Firestore, Firebase Auth, FCM,<br/>SharedPreferences, Geolocator, Open-Meteo, OSM)"]
```

---

## Daftar Package & Alasan Penggunaan

| Package | Peran & Alasan |
|---|---|
| `provider` | *State management* MVVM (`MultiProvider` + `ChangeNotifierProvider`) + injeksi dependensi |
| `go_router` | Navigasi deklaratif berbasis URL & `StatefulShellRoute` untuk 4 tab utama |
| `flutter_map` & `latlong2` | Peta interaktif berbasis OpenStreetMap gratis tanpa memerlukan API key |
| `flutter_map_marker_cluster` | Pengelompokan (*clustering*) marker banjir saat peta di-*zoom out* |
| `geolocator` & `permission_handler` | Pembacaan GPS sekali baca, stream lokasi (`distanceFilter`), dan penanganan izin |
| `shared_preferences` | Persistensi pengaturan tema, riwayat notifikasi, dan cache-first laporan (TTL 5 menit) |
| `http` | Integrasi API curah hujan Open-Meteo dan pencarian lokasi Nominatim OSM |
| `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`, `firebase_messaging` | Autentikasi warga, database laporan *real-time*, penyimpanan media opsional, & push alert FCM |
| `image_picker` & `flutter_image_compress` | Pengambilan foto kamera/galeri dan kompresi gambar sebelum dikirim |
| `cached_network_image` | Cache gambar jaringan yang efisien |
| `intl` & `uuid` | Format tanggal bahasa Indonesia (`id_ID`) & ID unik laporan |
| `mocktail` *(dev)* | *Mocking* service pada pengujian widget & unit test |

---

## Screenshot Aplikasi

Simpan hasil tangkapan layar aplikasi dari emulator/perangkat ke folder `docs/screenshots/`:

| Halaman | Lokasi Berkas | Keterangan |
|---|---|---|
| 1. Beranda Peta & Geofencing | `docs/screenshots/01_map_home.png` | Peta OSM, cluster marker, cuaca & ringkasan aktif |
| 2. Daftar Laporan (Pagination) | `docs/screenshots/02_report_list.png` | Pencarian, urut Terbaru/Terdekat, & infinite scroll |
| 3. Form Lapor Banjir | `docs/screenshots/03_create_report.png` | Picker peta, preset ketinggian air, & lampiran foto |
| 4. Riwayat Laporan Saya | `docs/screenshots/04_my_history.png` | Ubah status surut, edit detail, atau hapus laporan |
| 5. Pengaturan, Cache & FCM | `docs/screenshots/05_settings.png` | Tema terang/gelap, toggle FCM, riwayat notifikasi & hapus cache |

---

## Skenario Pengujian (Otomatis & Manual)

Seluruh logika murni dan ViewModel diuji otomatis di folder `test/` (`test/models/`, `test/repositories/`, `test/services/`, `test/viewmodels/`, `test/views/`, `test/widget_test.dart`):

| Skenario | Kondisi / Aksi | Hasil yang Diharapkan | Hasil |
|---|---|---|---|
| **Normal (Online & Izin Aktif)** | Buka Beranda dengan koneksi aktif & izin lokasi diberikan | Peta memusat ke lokasi GPS, laporan aktif tampil, cuaca & alamat termuat, geofence 500 m terhitung otomatis | Lulus (Otomatis & UI) |
| **Offline / Jaringan Gagal (Cache-First)** | Putuskan internet atau stream Firestore melempar `NetworkFailure` sementara cache lokal ada | Data terakhir dari `SharedPreferences` ditampilkan dengan banner *"Mode offline"* dan tombol **Coba Lagi** | Lulus (`map_viewmodel_test.dart`, `report_list_viewmodel_test.dart`) |
| **Izin Lokasi Ditolak / GPS Mati** | Lokasi melempar `PermissionFailure(isPermanentlyDenied: true)` atau GPS mati | Aplikasi tidak *crash*; `locationPermanentlyDenied` bernilai `true`, pesan ramah & tombol **Pengaturan / Aktifkan GPS** tampil | Lulus (`map_viewmodel_test.dart`) |
| **Data Kosong** | Filter atau pencarian tidak cocok / pengguna belum pernah melapor | `AppEmptyState` tampil dengan pesan jelas serta tombol aksi (*Reset Filter* / *Buat Laporan*) | Lulus (`report_list_view.dart`, `my_history_view.dart`) |
| **Validasi Form & Batas Konfirmasi** | Kirim form dengan deskripsi < 10 karakter / 0 foto, atau konfirmasi laporan > 1x | Pesan error validasi tampil sebelum submit; konfirmasi kedua ditolak dengan `ValidationFailure` | Lulus (`create_report_viewmodel_test.dart`, `create_report_view_test.dart`, `flood_report_repository_test.dart`) |

---

## Refleksi Teknis

1. **Mengapa memisahkan logika ke ViewModel daripada menulisnya langsung di Widget?**
   Menempatkan aturan bisnis, manajemen *stream*, cache-first TTL, dan validasi di `ChangeNotifier` ViewModel menjaga Widget (`lib/views/`) tetap tipis dan deklaratif (`context.watch` / `context.read`). Selain menghindari file raksasa dan *memory leak* akibat pemanggilan API berulang saat `build()`, ViewModel juga dapat diuji langsung di Dart VM dalam hitungan milidetik tanpa harus merender pohon widget UI.

2. **Bagaimana Dependency Injection (DI) memudahkan pengujian?**
   Setiap ViewModel menerima antarmuka abstrak (`abstract class FloodReportRepository`, `LocationService`, `LocalStorageService`, `NotificationService`) lewat konstruktor dan dikelola oleh `MultiProvider`. Saat menjalankan `flutter test`, dependensi nyata (GPS, HTTP, Firebase) cukup diganti dengan implementasi palsu (*fake* / `InMemoryLocalStorageService` / `MockFloodReportRepository`) sehingga pengujian deterministik, bebas jaringan, dan tidak membutuhkan perangkat GPS fisik.

3. **Mengapa `async/await`, `Stream`, `dispose()`, dan guard `_disposed`/`mounted` penting dibanding proses sinkron/blocking?**
   Operasi jaringan (Firestore, Open-Meteo, Nominatim), kompresi gambar, dan pembacaan GPS adalah pekerjaan I/O asinkron (`Future` & `Stream`). Jika dijalankan secara sinkron/blocking di main isolate UI, tampilan akan membeku (*UI jank*). Namun karena tugas asinkron bisa selesai setelah pengguna menutup layar, setiap `StreamSubscription` / `TextEditingController` / `AppLifecycleListener` wajib dibersihkan di `dispose()` dan ViewModel wajib memeriksa flag `_disposed` (serta Widget memeriksa `mounted`) setelah setiap `await` agar tidak memanggil `notifyListeners()` atau `setState()` pada objek yang sudah dibuang.

4. **Kapan memilih strategi *Cache-First (TTL)* dibanding *Network-First*?**
   Pada aplikasi darurat bencana seperti **PetaBanjir**, pengguna sering berada di area hujan deras dengan sinyal seluler lemah atau tidak stabil. Strategi *cache-first* dengan `reportsCacheTtl = 5 menit` memungkinkan titik banjir langsung muncul instan saat aplikasi dibuka meski jaringan lambat, lalu disegarkan oleh *stream* di latar belakang dan otomatis fallback ke data terakhir bila koneksi terputus—memberikan keandalan yang lebih tinggi dibanding *network-first* yang memblokir layar dengan *spinner*.

---

## Cara Setup Firebase

> **Mode Demo Tanpa Firebase:** Jika baru meng-clone repositori tanpa konfigurasi Firebase, salin `lib/firebase_options.example.dart` menjadi `lib/firebase_options.dart`:
> ```bash
> cp lib/firebase_options.example.dart lib/firebase_options.dart
> ```
> Aplikasi otomatis masuk ke **Mode Demo Lokal** jika `apiKey` kosong (atau paksa dengan `--dart-define=USE_MOCK=true`).

1. Buat proyek di [Firebase Console](https://console.firebase.google.com/).
2. Aktifkan layanan **(100% gratis pada paket Spark)**:
   - **Authentication** → *Sign-in method*: aktifkan **Anonymous** dan **Email/Password**.
   - **Cloud Firestore** → buat database (mis. region `asia-southeast2` Jakarta).
   - **Cloud Messaging (FCM)** → otomatis aktif melalui konfigurasi proyek Firebase.
3. Jalankan FlutterFire CLI:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   Perintah ini menghasilkan `lib/firebase_options.dart`, `android/app/google-services.json`, dan `ios/Runner/GoogleServiceInfo.plist` *(dikecualikan dari git melalui `.gitignore`)*.
4. Deploy Firestore Security Rules & Composite Index:
   ```bash
   firebase deploy --only firestore:rules,firestore:indexes
   ```

---

## Konfigurasi Izin Android & iOS

- **Android** (`android/app/src/main/AndroidManifest.xml`):
  `INTERNET`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `CAMERA`, `POST_NOTIFICATIONS`.
- **iOS** (`ios/Runner/Info.plist`):
  `NSLocationWhenInUseUsageDescription`, `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`.

---

## Cara Menjalankan & Build APK

1. Instal dependensi:
   ```bash
   flutter pub get
   ```
2. Analisis statis & jalankan seluruh unit/widget test:
   ```bash
   flutter analyze
   flutter test
   ```
3. Jalankan dalam Mode Demo (tanpa Firebase):
   ```bash
   flutter run --dart-define=USE_MOCK=true
   ```
4. Jalankan dengan backend Firebase:
   ```bash
   flutter run
   ```
5. Build APK rilis Android:
   ```bash
   flutter build apk --release
   ```
   Output APK: `build/app/outputs/flutter-apk/app-release.apk`.
