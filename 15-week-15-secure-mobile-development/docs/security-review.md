# Security Review & AI Verification — Campus Notify (`v1.2.0+3`)

Laporan hasil audit statis, review kode & konfigurasi Android/Flutter, perbaikan *hardening*, serta verifikasi review berbantuan AI pada `07-week-7-clean-architecture/campus_notify`.

---

## 1. Daftar Temuan & Perbaikan (`SEC-001` s.d. `SEC-005`)

| ID | Temuan & Kategori OWASP | Bukti (Lokasi Sebelum Perbaikan) | Dampak | Severity | Mitigasi yang Diterapkan | Status |
|---|---|---|---|---|---|---|
| **SEC-001** | `allowBackup`, `usesCleartextTraffic`, dan `networkSecurityConfig` belum dikonfigurasi eksplisit (**M8, M9**) | `android/app/src/main/AndroidManifest.xml` tidak memiliki `android:allowBackup="false"`, `android:usesCleartextTraffic="false"`, dan `@xml/network_security_config`. | Data aplikasi berisiko ikut terbawa backup ADB dan konfigurasi jaringan cleartext tidak ditolak di level OS. | **Tinggi** | Menambahkan `android:allowBackup="false"`, `android:usesCleartextTraffic="false"`, dan `android:networkSecurityConfig="@xml/network_security_config"` serta membuat `res/xml/network_security_config.xml` (`cleartextTrafficPermitted="false"`). Diverifikasi pada merged release manifest. | **Diperbaiki** |
| **SEC-002** | Eksposur FCM token ke `Clipboard` & log serta default demo password di UI rilis (**M1, M6**) | `home_page.dart` menyediakan tombol `Salin Token` untuk `rawFcmTokenProvider`; `login_page.dart` mengisi `password123` & menampilkan kartu salin token tanpa `kDebugMode`; `main.dart` memanggil `debugPrint` token tanpa `kDebugMode`. | Aplikasi lain dapat membaca raw token dari clipboard dan kredensial/log demo ikut terbawa pada build rilis. | **Tinggi** | Menghapus tombol salin raw token dari `HomePage`, membatasi prefill demo & kartu token debug di `LoginPage` hanya saat `kDebugMode`, serta membungkus `debugPrint` token di `main.dart` dengan `if (kDebugMode)`. Diverifikasi via widget regression test. | **Diperbaiki** |
| **SEC-003** | Gemini API key dikirim lewat URL *query parameter* & error mentah belum disanitasi (**M1, M5**) | `ai_repository_impl.dart` memanggil `_dio.post(_endpoint, queryParameters: {'key': apiKey})`; `auth_repository_impl.dart` & `ai_repository_impl.dart` mengembalikan `$e` mentah. | API key di URL berisiko tercatat di log proxy/HTTP client dan exception mentah berisiko membocorkan detail/PII. | **Tinggi** | Memindahkan API key ke HTTP header `'x-goog-api-key': apiKey` dan membungkus pesan error tak terduga dengan `LogSanitizer.sanitize(...)`. Diverifikasi via unit test dengan stub `HttpClientAdapter`. | **Diperbaiki** |
| **SEC-004** | `TokenStore.clear()` menghapus seluruh storage (`deleteAll()`), opsi Android belum eksplisit, dan mock token berisi email PII (**M9, M6**) | `token_store.dart` memanggil `_storage.deleteAll()` (ikut menghapus `ai_api_key`); `auth_repository_impl.dart` membuat `mock-access-for-$email`. | Logout menghapus API key AI pengguna lain dan PII email menempel di token. | **Sedang** | Mengganti `clear()` menjadi `delete(key: _accessKey)` & `delete(key: _refreshKey)`, memasang `AndroidOptions(resetOnError: true)`, dan mengganti format mock token menjadi opaq berbasis timestamp tanpa email. Diverifikasi via unit test isolasi store. | **Diperbaiki** |
| **SEC-005** | `baseUrl` hardcoded tanpa penolakan `http://`, belum ada hook *certificate pinning*, dan build release CI belum di-obfuscate (**M5, M7, M2**) | `api_client.dart` meng-hardcode `baseUrl`; `.github/workflows/flutter-ci.yml` menjalankan `flutter build` tanpa `--obfuscate --split-debug-info`. | Risiko salah konfigurasi URL non-HTTPS, tidak ada mekanisme pinning saat terhubung ke server produksi, serta simbol Dart mudah dibaca pada APK/AAB release. | **Sedang** | Membaca `API_BASE_URL` via `String.fromEnvironment`, menolak skema non-`https` dengan `ArgumentError`, menambahkan `buildPinnedHttpClient(pinnedCaBytes)` (`SecurityContext(withTrustedRoots: false)` + `badCertificateCallback = false`), dan mengaktifkan `--obfuscate --split-debug-info=build/symbols` + `flutter pub deps` di CI. | **Diperbaiki** |

---

## 2. AI Challenge: Review Keamanan dengan Verifikasi

### Prompt yang Dikirim (Konteks Tersamarkan)
```text
Peran: reviewer keamanan aplikasi mobile.
Konteks: aplikasi Flutter, autentikasi sesi token, Dio, flutter_secure_storage, penyimpanan kunci AI lokal.
Tugas: petakan potongan kode berikut ke OWASP Mobile Top 10 (2024).
Untuk setiap temuan, berikan: kategori, alasan, dampak, bukti yang perlu diperiksa,
dan langkah verifikasi. Tandai ketidakpastian. Jangan mengarang API atau perilaku paket.

Kode (sudah disamarkan):
1) TokenStore: FlutterSecureStorage(), clear() => deleteAll()
2) AiRepositoryImpl: _dio.post(_endpoint, queryParameters: {'key': [REDACTED_KEY]})
3) HomePage / LoginPage: Clipboard.setData(ClipboardData(text: rawToken)), default text '[REDACTED_DEMO_PASS]'
4) AndroidManifest.xml: <application android:label="campus_notify" ...> tanpa allowBackup/usesCleartextTraffic
```

### Hasil Review AI & Verifikasi Manual (Checklist)

| Poin Review AI | Hasil Verifikasi Kode & Dokumentasi Paket | Keputusan |
|---|---|---|
| **1. `TokenStore.clear()` memakai `deleteAll()` (M9)** | Benar — `TokenStore` dan `AiKeyStore` memakai instance `FlutterSecureStorage` Android yang sama, sehingga logout ikut menghapus `ai_api_key`. | **Diterima & Diperbaiki** |
| **2. Saran memakai `AndroidOptions(encryptedSharedPreferences: true)` (M9)** | **Salah / Usang untuk versi paket saat ini.** Hasil pengecekan langsung file `android_options.dart` pada `flutter_secure_storage: 11.2.0` di pub-cache menunjukkan parameter `encryptedSharedPreferences` telah dihapus dan digantikan enkripsi Keystore langsung dengan `AndroidOptions(resetOnError: true)`. | **Ditolak & Dikoreksi** ke `AndroidOptions(resetOnError: true)` |
| **3. API key di URL query parameter `?key=` (M1/M5)** | Benar — `AiRepositoryImpl` mengirim API key melalui `queryParameters`, padahal endpoint Gemini mendukung header `x-goog-api-key`. | **Diterima & Diperbaiki** |
| **4. Eksposur raw FCM token di `Clipboard` & password demo tanpa `kDebugMode` (M1/M6)** | Benar pada `HomePage` & `LoginPage`. Namun penghapusan total prefill di mode debug akan mematahkan `integration_test/app_test.dart` yang menguji alur login default. | **Diterima dengan Penyesuaian** (guard `kDebugMode` di `LoginPage`, hapus tombol salin token di `HomePage`) |
| **5. `AndroidManifest.xml` belum mengatur `allowBackup="false"` & `networkSecurityConfig` (M8)** | Benar — manifest belum menyertakan kedua atribut tersebut sehingga default platform `allowBackup=true` aktif. | **Diterima & Diperbaiki** |

---

## 3. Bukti Verifikasi Dinamis & Build Statis

- **Pemeriksaan `shared_prefs` di emulator `emulator-5554` (`app-debug.apk`):**
  ```text
  adb -s emulator-5554 shell run-as com.example.campus_notify ls -la shared_prefs
  -rw-rw---- 1 u0_a161 u0_a161  395 2026-12-21 10:30 com.google.android.gms.measurement.prefs.xml
  -rw-rw---- 1 u0_a161 u0_a161  235 2026-12-21 10:30 com.google.firebase.crashlytics.xml
  -rw-rw---- 1 u0_a161 u0_a161  137 2026-12-21 10:29 com.google.firebase.messaging.xml
  ```
  Tidak ditemukan `FlutterSharedPreferences.xml` maupun penyimpanan plaintext untuk access token, refresh token, atau API key. Data uji pada emulator dibersihkan kembali setelah pemeriksaan (`adb uninstall com.example.campus_notify`).
- **Pemeriksaan Merged Release `AndroidManifest.xml`:**
  Terverifikasi `android:allowBackup="false"`, `android:networkSecurityConfig="@xml/network_security_config"`, dan `android:usesCleartextTraffic="false"`.
- **Pemeriksaan Binary Obfuscated Release:**
  `flutter build apk --release --obfuscate --split-debug-info=build/symbols` (`49.3 MB`) dan `flutter build appbundle --release --obfuscate --split-debug-info=build/symbols` (`49.1 MB`) menghasilkan `libapp.so` untuk `arm64-v8a`, `armeabi-v7a`, `x86_64` beserta file simbol terpisah di `build/symbols/`.
