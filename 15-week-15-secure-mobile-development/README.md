# #15 | Secure Mobile Development — Campus Notify

Audit keamanan sistematis, *hardening*, pengujian negatif, dan penyusunan *risk register* pada proyek akhir **Campus Notify** (`07-week-7-clean-architecture/campus_notify`) menggunakan kerangka **OWASP Mobile Top 10 (2024)**.

---

## Ruang Lingkup & Ringkasan Hasil

Audit mencakup lapisan penyimpanan lokal (`TokenStore`, `AiKeyStore`), autentikasi (`AuthRepositoryImpl`), komunikasi jaringan (`api_client.dart`, `AiRepositoryImpl`), antarmuka pengguna (`LoginPage`, `HomePage`, `main.dart`), konfigurasi Android (`AndroidManifest.xml`, `network_security_config.xml`), dan pipeline build release (`.github/workflows/flutter-ci.yml`).

### 5 Perbaikan *Hardening* Nyata yang Diterapkan

1. **Hardening Android Manifest & Network Security (`SEC-001`):**
   - Menambahkan `android:allowBackup="false"`, `android:usesCleartextTraffic="false"`, dan `android:networkSecurityConfig="@xml/network_security_config"` pada [`AndroidManifest.xml`](../07-week-7-clean-architecture/campus_notify/android/app/src/main/AndroidManifest.xml).
   - Menambahkan [`network_security_config.xml`](../07-week-7-clean-architecture/campus_notify/android/app/src/main/res/xml/network_security_config.xml) yang menolak trafik cleartext dan hanya mempercayai CA sistem bawaan.
2. **Pengamanan Token & Kredensial di UI & Log (`SEC-002`):**
   - Menghapus tombol salin raw FCM token ke `Clipboard` pada [`home_page.dart`](../07-week-7-clean-architecture/campus_notify/lib/features/announcements/presentation/pages/home_page.dart) (hanya menampilkan preview termasking).
   - Membatasi prefill kredensial demo dan kartu debug FCM token di [`login_page.dart`](../07-week-7-clean-architecture/campus_notify/lib/features/auth/presentation/pages/login_page.dart) serta `debugPrint` token di [`main.dart`](../07-week-7-clean-architecture/campus_notify/lib/main.dart) hanya pada `kDebugMode`.
3. **Pemindahan API Key dari URL ke Header & Sanitasi Error (`SEC-003`):**
   - Memindahkan API key Gemini pada [`ai_repository_impl.dart`](../07-week-7-clean-architecture/campus_notify/lib/features/ai_assistant/data/repositories/ai_repository_impl.dart) dari *query parameter* URL (`?key=...`) ke HTTP header `'x-goog-api-key'`.
   - Menyaring pesan error tak terduga melalui `LogSanitizer.sanitize(...)`.
4. **Isolasi Secure Storage & Token Bebas PII (`SEC-004`):**
   - Menambahkan `AndroidOptions(resetOnError: true)` pada [`token_store.dart`](../07-week-7-clean-architecture/campus_notify/lib/features/auth/data/datasources/token_store.dart) dan [`ai_key_store.dart`](../07-week-7-clean-architecture/campus_notify/lib/features/ai_assistant/data/datasources/ai_key_store.dart) (sesuai API `flutter_secure_storage: ^11.2.0`).
   - Mengubah `TokenStore.clear()` dari `deleteAll()` menjadi penghapusan selektif `access_token` & `refresh_token` agar tidak ikut menghapus `ai_api_key`.
   - Menghapus penyisipan email mentah pada mock token di [`auth_repository_impl.dart`](../07-week-7-clean-architecture/campus_notify/lib/features/auth/data/repositories/auth_repository_impl.dart).
5. **Validasi HTTPS, Hook Certificate Pinning & Obfuscation Build (`SEC-005`):**
   - Mengonfigurasi `API_BASE_URL` melalui `String.fromEnvironment` dan menolak skema non-HTTPS di [`api_client.dart`](../07-week-7-clean-architecture/campus_notify/lib/features/announcements/data/datasources/api_client.dart).
   - Menambahkan `buildPinnedHttpClient(pinnedCaBytes)` (`SecurityContext(withTrustedRoots: false)` + `badCertificateCallback` selalu `false`).
   - Mengaktifkan `--obfuscate --split-debug-info=build/symbols` dan `flutter pub deps --style=compact` pada [`.github/workflows/flutter-ci.yml`](../.github/workflows/flutter-ci.yml).

---

## Hasil Pengujian & Verifikasi

| Pemeriksaan | Hasil |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test integration_test` | Lolos (`46` file, `0 changed`) |
| `flutter analyze --fatal-infos` | `No issues found!` |
| `flutter test --coverage` | **41 test lulus semua** (termasuk 8 uji negatif & regresi baru di `test/security_hardening_test.dart`; cakupan **`581 / 871` baris = `66.7%`**) |
| `flutter test integration_test/app_test.dart -d emulator-5554` | **Lulus (`All tests passed!`)** |
| `flutter build apk --release --obfuscate --split-debug-info=build/symbols` | Berhasil (`app-release.apk`, `49.3 MB`) + 3 berkas `.symbols` |
| `flutter build appbundle --release --obfuscate --split-debug-info=build/symbols` | Berhasil (`app-release.aab`, `49.1 MB`) |
| Pemeriksaan merged release `AndroidManifest.xml` | Terverifikasi `android:allowBackup="false"`, `android:usesCleartextTraffic="false"`, `android:networkSecurityConfig="@xml/network_security_config"` |
| Pemeriksaan dinamis `adb shell run-as com.example.campus_notify ls -la shared_prefs` (`emulator-5554`) | Tidak terdapat `FlutterSharedPreferences.xml` maupun token/API key plaintext (hanya file internal Google Measurement, Crashlytics, dan Messaging), lalu data uji dibersihkan kembali (`uninstall`). |

---

## Dokumentasi Pendukung

- [`docs/threat-model.md`](docs/threat-model.md) — Threat model 6 aset kritis `Campus Notify` berbasis OWASP Mobile Top 10 (2024).
- [`docs/security-review.md`](docs/security-review.md) — Detail temuan `SEC-001` s.d. `SEC-005`, bukti verifikasi, dan dokumentasi AI Challenge beserta verifikasi manualnya.
- [`docs/risk-register.md`](docs/risk-register.md) — Status mitigasi serta risiko sisa yang diterima secara sadar beserta justifikasi dan kontrol kompensasinya.
- [`screenshots/`](screenshots/) — Direktori bukti verifikasi (pada sesi ini seluruh verifikasi dijalankan dan dicatat dari terminal & emulator lokal tanpa tangkapan layar eksternal).

---

## Refleksi

1. **Risiko keamanan apa yang paling berdampak pada aplikasi Anda dan mengapa?**
   - Eksposur kredensial dan token (`M1` & `M9`): API key Gemini yang sebelumnya dikirim lewat *query parameter* URL (`?key=...`), tombol salin raw FCM token ke `Clipboard`, serta `TokenStore.clear()` yang memakai `deleteAll()`. Jika salah satu bocor lewat log proxy, clipboard aplikasi lain, atau penyimpanan yang tidak terisolasi, pihak tidak berwenang dapat menyalahgunakan sesi maupun kuota API pengguna.
2. **Kontrol mana yang gagal atau belum ada, dan bagaimana Anda memprioritaskan perbaikannya?**
   - Konfigurasi `allowBackup="false"`, `usesCleartextTraffic="false"`, `network_security_config.xml`, header `x-goog-api-key`, guard `kDebugMode` pada UI/log sensitif, dan `--obfuscate` pada CI belum ada sebelumnya. Prioritas diberikan dari risiko berdampak tinggi dan mudah terjadi (eksposur token/API key & backup Android) ke perlindungan berlapis (HTTPS enforcement, pinning hook, dan obfuscation release).
3. **Bagian mana dari hasil AI yang Anda tolak setelah verifikasi, dan apa alasannya?**
   - Pertama, saran AI memakai `AndroidOptions(encryptedSharedPreferences: true)` **ditolak dan dikoreksi** karena pada `flutter_secure_storage: 11.2.0` (hasil pengecekan langsung di `pub-cache`) parameter tersebut telah dihapus dan digantikan enkripsi Keystore langsung (`AndroidOptions(resetOnError: true)`). Kedua, penghapusan total prefill demo di `LoginPage` disesuaikan dengan guard `kDebugMode` agar build release bersih sementara `integration_test/app_test.dart` tetap berjalan.
4. **Risiko sisa apa yang Anda terima, dan dengan justifikasi apa?**
   - Penggunaan *debug signing config* untuk build non-Play Store (`RES-01`), belum aktifnya *certificate pinning* ke domain kampus produksi karena backend masih mock (`RES-02`), serta tidak dijalankannya pemindaian eksternal MobSF (`RES-03`). Seluruhnya diterima sementara dengan dokumentasi kontrol kompensasi dan syarat wajib sebelum rilis produksi di [`docs/risk-register.md`](docs/risk-register.md).
