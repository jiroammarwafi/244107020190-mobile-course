# Risk Register — Campus Notify (`v1.2.0+3`)

Dokumen ini mencatat status risiko setelah *hardening* Week 15 serta **risiko sisa (*residual risk*)** yang diterima secara sadar beserta justifikasi dan rencana mitigasinya.

---

## 1. Status Penanganan Risiko

| ID | Risiko | Kategori OWASP | Severity Awal | Kontrol / Hardening | Risiko Sisa | Status |
|---|---|---|---|---|---|---|
| **RSK-01** | Ekstraksi data lokal melalui ADB backup atau shared storage | M8, M9 | Tinggi | `android:allowBackup="false"`, `TokenStore` & `AiKeyStore` memakai `FlutterSecureStorage` + `AndroidOptions(resetOnError: true)`, `clear()` terisolasi | Rendah | **Dimitigasi** |
| **RSK-02** | Kebocoran token FCM, kredensial demo, atau API key via Clipboard, log, & URL | M1, M6 | Tinggi | Hapus tombol salin token di `HomePage`, guard `kDebugMode` pada log & demo login, pindah Gemini key ke header `x-goog-api-key`, `LogSanitizer` | Rendah | **Dimitigasi** |
| **RSK-03** | Trafik HTTP cleartext atau serangan MITM | M5 | Sedang | `usesCleartextTraffic="false"`, `network_security_config.xml`, penolakan `http://` di `buildApiClient`, helper `buildPinnedHttpClient` | Rendah–Sedang | **Dimitigasi (Pinning Siap Pakai)** |
| **RSK-04** | Reverse engineering binary release APK/AAB | M7 | Sedang | `--obfuscate --split-debug-info=build/symbols` pada CI dan build rilis | Rendah–Sedang | **Dimitigasi** |
| **RSK-05** | Build release masih menggunakan debug signing key & backend masih mock | M5, M8 | Sedang | Dipisahkan dari rilis produksi dan didokumentasikan eksplisit | Sedang | **Diterima Sementara (Dengan Batasan)** |

---

## 2. Daftar Risiko Sisa yang Diterima (*Accepted Residual Risks*)

### `RES-01`: Signing Config Release Masih Memakai `debug` Keystore (`android/app/build.gradle.kts`)
- **Alasan Diterima untuk Tahap Perkuliahan:** Proyek belum dipublikasikan ke Google Play Store produksi, dan menanamkan keystore/password produksi di repositori publik melanggar keamanan secrets.
- **Kontrol Kompensasi:** Distribusi dibatasi pada lingkungan uji internal/emulator; dokumen Week 13 & 14 menetapkan syarat wajib injeksi `key.properties` dan `.jks` melalui GitHub Secrets sebelum rilis produksi.
- **Pemilik & Target Tindak Lanjut:** Pengembang proyek sebelum publikasi ke Play Console.

### `RES-02`: Certificate Pinning Belum Diaktifkan ke Domain Kampus Produksi Nyata
- **Alasan Diterima:** Server API kampus pada aplikasi saat ini masih memakai mock endpoint (`https://example-campus-api.test` dengan data fallback lokal), sehingga belum ada sertifikat CA produksi yang stabil untuk di-pin ke aset `assets/certs/`.
- **Kontrol Kompensasi:**
  1. `buildApiClient` menolak seluruh skema non-HTTPS dan menerima parameter `pinnedCaBytes` melalui `buildPinnedHttpClient` (`SecurityContext(withTrustedRoots: false)` + `badCertificateCallback = false`).
  2. `network_security_config.xml` memaksa `cleartextTrafficPermitted="false"` dan hanya mempercayai CA sistem bawaan.
- **Rencana Rotasi Pinning (Saat Backend Produksi Tersedia):** Wajib menyertakan minimal 1 sertifikat *backup pin*, mencatat tanggal kedaluwarsa sertifikat, dan merilis pembaruan aset CA minimal 30 hari sebelum rotasi sertifikat server.

### `RES-03`: Pemindaian Statis Pihak Ketiga Eksternal (MobSF) Tidak Dijalankan
- **Alasan Diterima & Keterbatasan:** Server/container MobSF tidak terpasang di lingkungan kerja lokal.
- **Kontrol Kompensasi:** Dilakukan audit statis langsung terhadap seluruh file `lib/`, pemindaian pola kata kunci sensitif (`api_key`, `secret`, `password`, `token`), audit dependensi (`flutter pub deps --style=compact`), pemeriksaan `merged_manifests` rilis Android, serta 41 automated test + integration test.

### `RES-04`: `allowBackup="false"` & Proteksi Layar Sensitif (`FLAG_SECURE`)
- **Keputusan:** `android:allowBackup="false"` diterapkan untuk mencegah backup data aplikasi. Untuk `FLAG_SECURE` di `MainActivity.kt`, diputuskan **tidak** diaktifkan secara global agar mahasiswa tetap dapat mengambil tangkapan layar pengumuman kampus dan dokumentasi UI, dengan catatan tidak ada password/raw token yang ditampilkan di layar rilis.
