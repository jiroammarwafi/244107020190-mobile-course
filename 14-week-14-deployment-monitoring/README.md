# #14 | Deployment dan Monitoring — Campus Notify

Penyiapan kandidat rilis beta **Campus Notify** (`07-week-7-clean-architecture/campus_notify`), integrasi **Firebase Crashlytics** & **Firebase Analytics**, sanitasi log/telemetry, serta evaluasi kesiapan rilis melalui [`docs/release-report.md`](docs/release-report.md).

---

## Kandidat Rilis Beta

| Komponen | Nilai / Lokasi | Keterangan |
|---|---|---|
| **Versi Aplikasi (`pubspec.yaml`)** | `1.2.0+3` | Naik dari `1.1.0+2` (build number `+2` → `+3`) |
| **Package Android** | `com.example.campus_notify` | Terhubung ke proyek Firebase lokal (`pemmob-firebase` di `google-services.json`, tidak di-commit ke Git) |
| **Commit Dasar** | `7450379` (branch `develop`) | Dilanjutkan dengan perubahan kode & dokumentasi Week 14 |
| **Artefak AAB Rilis** | `07-week-7-clean-architecture/campus_notify/build/app/outputs/bundle/release/app-release.aab` | `52.2 MB`, dihasilkan melalui `flutter build appbundle --release` (signing debug bawaan untuk uji internal/non-Play Store) |

---

## Konfigurasi Crashlytics, Analytics & Sanitasi Log

1. **Global Error Handler (`lib/main.dart`):**
   - `FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;`
   - `PlatformDispatcher.instance.onError` menangkap error asinkron tak tertangani dan mengirimkannya ke `FirebaseCrashlytics.instance.recordError(..., fatal: true)` setelah disanitasi melalui `LogSanitizer.sanitize(...)`.
2. **Abstraksi Telemetry (`lib/core/monitoring/telemetry_service.dart`):**
   - `TelemetryService` memisahkan UI dari instance statis Firebase sehingga unit/widget/integration test tetap deterministik (`_SpyTelemetryService` / pengecekan `Firebase.apps.isNotEmpty`).
3. **Event Analytics Non-Sensitif (Tanpa PII/Token):**
   - `beta_feedback_sent` (`{'screen_name': 'home'}`): dipicu dari dialog **Diagnostik Telemetry Beta** pada `HomePage`.
   - `announcement_opened` (`{'announcement_id': ..., 'category': ...}`): dipicu saat pengguna membuka detail pengumuman.
   - `ai_assistant_opened` (`{'screen_name': 'home'}`): dipicu saat pengguna membuka halaman Asisten AI Kampus (tanpa isi pertanyaan/payload pengguna).
4. **Sanitasi Log (`lib/core/monitoring/log_sanitizer.dart`):**
   - Menyensor JWT, `Bearer` token, `api_key`/`password`/`secret`, alamat email, NIK 16 digit, nomor telepon (`+62`/`08...`), URL privat (`localhost`, `127.0.0.1`, `192.168.x.x`), dan query string URL sebelum masuk ke telemetry maupun prompt AI.

---

## Jalur Distribusi & Keterbatasan

- **Jalur yang dipilih:** **Firebase App Distribution** (distribusi privat internal developer tanpa tester eksternal/pengguna asli, serta tidak menggunakan Google Play Console Internal Testing).
- **Keterbatasan yang tercatat secara jujur:**
  - `android/app/build.gradle.kts` masih memakai `signingConfigs.getByName("debug")` (belum memakai keystore rilis produksi untuk Google Play Store).
  - Belum ada pengunggahan artefak ke konsol eksternal dengan tester terundang maupun verifikasi manual di dashboard Firebase Console pada sesi ini; bukti distribusi/dashboard eksternal tidak dibuat-buat.

---

## Hasil Pemeriksaan Otomatis

Seluruh pemeriksaan dijalankan pada direktori `07-week-7-clean-architecture/campus_notify`:

- `dart format --output=none --set-exit-if-changed lib test integration_test`: **Lolos (`0 changed`)**
- `flutter analyze --fatal-infos`: **`No issues found!`**
- `flutter test --coverage`: **33 test lulus semua (`All tests passed!`)** — mencakup 28 test lama + 5 test baru di `test/monitoring_telemetry_test.dart` (`LogSanitizer` dan dialog diagnostik beta `HomePage`), dengan cakupan **`519 / 851` baris (`61%`)**.
- `flutter test integration_test/app_test.dart -d emulator-5554`: **Lulus (`All tests passed!`)** pada emulator Android `emulator-5554`.
- `flutter build appbundle --release`: **Berhasil (`app-release.aab`, `52.2 MB`)**.

---

## Dokumentasi Pendukung

- [`docs/release-report.md`](docs/release-report.md) — Laporan kandidat rilis beta, bukti uji, temuan, dampak, keputusan rilis, dan catatan penggunaan AI dengan log yang disamarkan.
- [`screenshots/`](screenshots/) — Direktori penyimpanan screenshot bukti uji manual atau dashboard Firebase apabila dijalankan secara langsung.

---

## Refleksi

1. **Bukti apa yang diperlukan sebelum memperluas distribusi beta?**
   - Hasil CI dan seluruh test suite yang lulus (`dart format`, `flutter analyze --fatal-infos`, `flutter test`, `integration_test`), build `app-release.aab` yang tertelusur ke commit/tag Git, bukti instalasi dan verifikasi alur utama di perangkat uji nyata, konfirmasi event Analytics & laporan Crashlytics masuk dengan versi `1.2.0+3`, serta kepastian tidak ada kebocoran PII/kredensial di telemetry.
2. **Bagaimana Anda memutuskan untuk menahan atau melanjutkan rilis?**
   - **Lanjutkan** jika alur utama (login, daftar & detail pengumuman, notifikasi, Asisten AI) berjalan normal, tingkat *crash-free sessions* tinggi, dan tidak ada *fatal/blocker issue* baru. **Tahan / rollback** jika muncul crash fatal pada alur utama, regresi keamanan/kebocoran data sensitif, kegagalan signing/konfigurasi Firebase pada build rilis, atau error kritis yang belum dapat direproduksi dan diperbaiki.
3. **Data apa yang tidak perlu dikirim ke layanan monitoring?**
   - Token autentikasi (`accessToken`, `refreshToken`, JWT, `Bearer`), FCM token penuh, API key, password, email mahasiswa, NIK, nomor telepon, isi pertanyaan/form pengguna, serta URL endpoint privat beserta query parameter sensitif.
