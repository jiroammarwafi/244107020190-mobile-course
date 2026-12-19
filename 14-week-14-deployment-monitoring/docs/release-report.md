# Laporan Rilis Beta — Campus Notify `v1.2.0+3`

Dokumen ini mencatat kesiapan kandidat rilis beta **Campus Notify** untuk Jobsheet #14 (Deployment dan Monitoring).

---

## 1. Identitas Kandidat Rilis

| Atribut | Detail |
|---|---|
| **Aplikasi** | `campus_notify` (`com.example.campus_notify`) |
| **Versi / Build Number** | `1.2.0+3` (`pubspec.yaml` naik dari `1.1.0+2`) |
| **Branch & Commit Dasar** | `develop` (berbasis commit `7450379` + implementasi monitoring Week 14) |
| **Artefak Build** | `07-week-7-clean-architecture/campus_notify/build/app/outputs/bundle/release/app-release.aab` (`52.2 MB`) |
| **Project Firebase Lokal** | `pemmob-firebase` (via `android/app/google-services.json`, tidak di-commit ke Git) |
| **Jalur Distribusi** | **Firebase App Distribution** (distribusi privat internal developer, tanpa tester eksternal) |

---

## 2. Hasil Pemeriksaan & Build

| Pemeriksaan | Perintah | Hasil |
|---|---|---|
| Format kode | `dart format --output=none --set-exit-if-changed lib test integration_test` | Lolos (`0 changed`) |
| Analisis statis | `flutter analyze --fatal-infos` | `No issues found!` |
| Unit & Widget Test | `flutter test --coverage` | **33 test lulus** (`519 / 851` baris teruji, `61%`) |
| Integration Test | `flutter test integration_test/app_test.dart -d emulator-5554` | **Lulus (`All tests passed!`)** pada `emulator-5554` |
| Build AAB Rilis | `flutter build appbundle --release` | Berhasil (`52.2 MB`) |

---

## 3. Bukti Distribusi, Telemetry & Keterbatasan

- **Konfigurasi Telemetry di Kode:**
  - `lib/main.dart` memasang `FlutterError.onError` (`recordFlutterFatalError`) dan `PlatformDispatcher.instance.onError` (`recordError(..., fatal: true)`).
  - `lib/core/monitoring/telemetry_service.dart` mengirim event non-sensitif (`beta_feedback_sent`, `announcement_opened`, `ai_assistant_opened`) dan laporan non-fatal setelah melewati `LogSanitizer`.
  - `HomePage` menyediakan dialog **Diagnostik Telemetry Beta** (tombol `Kirim Event Beta`, `Uji Non-Fatal`, dan `Uji Crash Fatal` dengan dialog konfirmasi eksplisit).
- **Status Distribusi & Verifikasi Dashboard (Jujur & Transparan):**
  - Sesuai keputusan pengerjaan, **verifikasi manual di perangkat pengguna/tester serta pengecekan dashboard Firebase Console tidak dijalankan pada sesi ini** (hanya verifikasi otomatis lokal dan build AAB).
  - Oleh karena itu, tangkapan layar dashboard Crashlytics/Analytics dan bukti undangan tester eksternal **tidak disertakan dan tidak dibuat-buat**.
  - **Keterbatasan:**
    1. Build AAB masih memakai `signingConfigs.getByName("debug")` sehingga belum dapat diunggah ke Google Play Store produksi sebelum konfigurasi `key.properties` dan keystore rilis ditambahkan melalui GitHub Secrets.
    2. Pengiriman aktual event ke dashboard Firebase Console (`pemmob-firebase`) dan distribusi file ke **Firebase App Distribution** perlu dijalankan secara manual pada perangkat uji yang memiliki koneksi internet dan akun Firebase Console aktif.

---

## 4. Temuan, Dampak, Keputusan Rilis & Langkah Berikutnya

### Temuan & Dampak
1. **Isolasi Test terhadap Firebase Native (`core/no-app`):**
   - *Temuan:* Jika kode UI memanggil `FirebaseAnalytics.instance` atau `FirebaseCrashlytics.instance` secara langsung, seluruh widget test dan integration test yang tidak menginisialisasi Firebase native akan gagal.
   - *Dampak & Solusi:* Dibuat abstraksi `TelemetryService` (`FirebaseTelemetryService` dengan penjagaan `Firebase.apps.isNotEmpty` serta dukungan override Riverpod `telemetryServiceProvider`), sehingga seluruh 33 unit/widget test tetap lulus secara deterministik.
2. **Validasi Tipe Parameter Analytics:**
   - *Temuan:* `FirebaseAnalytics.logEvent` hanya menerima nilai bertipe `String` atau `num` dan berisiko menerima data sensitif bila tidak disaring.
   - *Dampak & Solusi:* `LogSanitizer.sanitizeParameters` membuang key sensitif (`email`, `token`, `password`, `nik`, `user_id`, `payload`, `url`), mengonversi `bool` menjadi `0`/`1`, menyensor pola PII pada string, dan membatasi panjang string maksimal 100 karakter.

### Keputusan Rilis
- **Keputusan:** **Tahan perluasan distribusi (Hold for Manual Telemetry & Signing Check)** — kandidat `v1.2.0+3` siap secara kode, test otomatis, dan build AAB, namun belum boleh diperluas ke tester eksternal sebelum verifikasi manual Firebase App Distribution, pengecekan dashboard Crashlytics/Analytics, dan (untuk Play Console) konfigurasi release keystore diselesaikan.

### Langkah Berikutnya
1. Unggah `app-release.aab` (atau APK rilis) ke **Firebase App Distribution** dan pasang di perangkat uji Android.
2. Jalankan dialog **Diagnostik Telemetry Beta** (`Kirim Event Beta` & `Uji Non-Fatal`), lalu pastikan event `beta_feedback_sent` dan laporan Crashlytics versi `1.2.0+3` muncul di Firebase Console (`pemmob-firebase`).
3. Simpan screenshot bukti dashboard ke `14-week-14-deployment-monitoring/screenshots/` sebelum menaikkan status ke distribusi beta yang lebih luas.

---

## 5. Catatan Penggunaan AI & Sanitasi Log

### Contoh Konteks Log Sebelum vs Sesudah Disamarkan (`LogSanitizer.sanitize`)
Sebelum meminta AI menganalisis error jaringan/inisialisasi, log disaring terlebih dahulu agar tidak membocorkan token, email, NIK, nomor HP, atau URL privat:

- **Log Mentah (Dilarang dikirim ke AI/Telemetry):**
  `DioException pada https://192.168.1.10:8080/api/login?secret=123 header Bearer abc.def_123 user mahasiswa@polinema.ac.id nik=3573012345678901 telp 081234567890 api_key=AIzaSyTest123`
- **Log Tersamarkan (Aman untuk dianalisis AI):**
  `DioException pada [URL_PRIVAT_DISENSOR] header Bearer [TOKEN_DISENSOR] user [EMAIL_DISENSOR] nik=[NIK_DISENSOR] telp [TELEPON_DISENSOR] api_key=[RAHASIA_DISENSOR]`

### Cara Memverifikasi Saran AI
1. **Verifikasi via Kode:** Memeriksa implementasi `LogSanitizer`, `TelemetryService`, dan `FlutterError.onError` / `PlatformDispatcher.instance.onError` di `lib/main.dart`.
2. **Verifikasi via Automated Test:** Menjalankan `test/monitoring_telemetry_test.dart` untuk memastikan seluruh pola sensitif tersensor dan event `beta_feedback_sent` hanya mengirim parameter `{'screen_name': 'home'}`.
3. **Verifikasi via Build & Analisis Statis:** Memastikan `dart format`, `flutter analyze --fatal-infos`, dan `flutter build appbundle --release` lulus tanpa error.
