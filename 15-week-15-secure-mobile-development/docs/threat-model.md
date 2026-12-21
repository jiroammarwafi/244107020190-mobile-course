# Threat Model — Campus Notify (`v1.2.0+3`)

Dokumen ini memetakan aset kritis **Campus Notify** (`07-week-7-clean-architecture/campus_notify`), aktor ancaman potensial, jalur serangan, kontrol yang tersedia, serta tingkat risiko awal berdasarkan kerangka **OWASP Mobile Top 10 (2024)**.

---

## 1. Empat Pertanyaan Threat Modeling

1. **Apa yang dilindungi?**
   - Access token & refresh token sesi pengguna (`TokenStore`), Gemini API key pengguna (`AiKeyStore`), FCM device token, komunikasi HTTPS dengan API/Firebase/Gemini, serta data lokal & artefak rilis (`app-release.apk` / `app-release.aab`).
2. **Siapa yang berpotensi menyalahgunakan?**
   - Penyerang dengan akses jaringan publik (MITM / sniffing), pengguna atau aplikasi lain pada perangkat yang di-*root*/dibackup, pihak yang membongkar binary rilis (*reverse engineering*), dan dependensi pihak ketiga (*supply chain*).
3. **Bagaimana jalur serangannya?**
   - Penyimpanan lokal (`SharedPreferences` / backup ADB), log aplikasi / crash telemetry, system `Clipboard`, URL query parameter (`?key=...`), trafik HTTP tanpa TLS/pinning, dan simbol binary tanpa *obfuscation*.
4. **Kontrol apa yang tersedia?**
   - `FlutterSecureStorage` berbasis Android Keystore (`resetOnError: true`), sanitasi log/parameter (`LogSanitizer` & `AskCampusAssistant`), header HTTP untuk API key (`x-goog-api-key`), validasi HTTPS wajib + hook *certificate pinning* (`buildPinnedHttpClient`), `network_security_config.xml` (`cleartextTrafficPermitted="false"`), `allowBackup="false"`, dan build `--obfuscate --split-debug-info`.

---

## 2. Matriks Aset, Ancaman, Kontrol & Risiko Awal

| ID | Aset yang Dilindungi | Kategori OWASP (2024) | Jalur Serangan & Ancaman | Kontrol Eksisting (Sebelum Hardening Week 15) | Likelihood | Impact | Risiko Awal |
|---|---|---|---|---|---|---|---|
| **AST-01** | **Access & Refresh Token (`TokenStore`)** | **M1, M3, M9** | Token dicuri lewat perangkat *root*, backup ADB, kebocoran di pesan error, atau `clear()` menghapus key fitur lain; mock token memuat email PII. | Sudah memakai `FlutterSecureStorage`, namun `clear()` memakai `deleteAll()`, belum ada `AndroidOptions` eksplisit, dan mock token menyisipkan email. | Sedang | Tinggi | **Tinggi** |
| **AST-02** | **Gemini API Key (`AiKeyStore`)** | **M1, M5** | API key terbaca dari URL query string (`?key=...`) pada log proxy, exception HTTP, atau terhapus saat logout. | Tersimpan di `FlutterSecureStorage`, namun dikirim via `queryParameters: {'key': apiKey}`. | Sedang | Tinggi | **Tinggi** |
| **AST-03** | **FCM Device Token & Kredensial UI** | **M1, M6, M8** | Token disalin ke `Clipboard` (dapat dibaca aplikasi lain), dicetak ke log di build release, atau demo password tersimpan di UI rilis. | Preview token dimasking di `formatTokenPreview()`, namun tombol salin raw token aktif di `HomePage`/`LoginPage` & password default terisi tanpa `kDebugMode`. | Tinggi | Sedang | **Tinggi** |
| **AST-04** | **Komunikasi API & Integritas TLS** | **M5, M8** | Lalu lintas cleartext HTTP atau serangan MITM dengan sertifikat palsu jika HTTPS/pinning & `network_security_config` tidak ditegakkan. | `baseUrl` hardcoded `https://`, belum ada `network_security_config.xml`, `usesCleartextTraffic="false"`, maupun helper *certificate pinning*. | Rendah | Tinggi | **Sedang** |
| **AST-05** | **Data Aplikasi & Artefak Binary Release** | **M7, M8, M2** | Ekstraksi data aplikasi lewat `adb backup`, pembacaan simbol Dart dari APK/AAB release, atau dependensi rentan. | `google-services.json` sudah di-ignore Git, namun `allowBackup` default `true` dan build CI belum memakai `--obfuscate --split-debug-info`. | Sedang | Sedang | **Sedang** |
| **AST-06** | **Input Pengguna & Telemetry (`Crashlytics` / `Analytics` / `AI`)** | **M4, M6** | Kebocoran NIK, nomor telepon, email, token, atau URL privat ke Crashlytics, Analytics, atau API Gemini eksternal. | `AskCampusAssistant` menyensor NIK/telepon; `LogSanitizer` menyaring telemetry & log. | Rendah | Tinggi | **Sedang** |
