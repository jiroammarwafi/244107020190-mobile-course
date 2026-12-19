# #13 | CI/CD dan Otomatisasi — Campus Notify

Penyiapan pipeline **CI/CD Flutter** menggunakan **GitHub Actions** ([`.github/workflows/flutter-ci.yml`](../.github/workflows/flutter-ci.yml)) untuk menjalankan format, analisis statis ketat (`--fatal-infos`), pengujian dengan cakupan (`--coverage`), serta build artefak Android (**APK** & **AAB**).

---

## Ringkasan Pipeline (`Flutter CI`)

- **Trigger:** `push` dan `pull_request` ke branch `main` dan `develop`, serta `workflow_dispatch` untuk pemicuan manual.
- **Permission Minimum:** `contents: read` (tidak memberi izin tulis tanpa kebutuhan).
- **Concurrency:** `group: ${{ github.workflow }}-${{ github.ref }}` dengan `cancel-in-progress: true` untuk membatalkan run lama saat ada commit baru di branch yang sama.
- **Langkah Verifikasi (`test-and-build`):**
  1. `actions/checkout@v4` & `subosito/flutter-action@v2` (`flutter-version: '3.47.2'`, `channel: 'stable'`, `cache: true`).
  2. `flutter pub get`
  3. `dart format --output=none --set-exit-if-changed lib test integration_test`
  4. `flutter analyze --fatal-infos`
  5. `flutter test --coverage`
  6. Menyiapkan `google-services.json` dari `google-services.json.example` bila belum ada di runner.
  7. `flutter build apk --release` & `flutter build appbundle --release`
  8. `actions/upload-artifact@v4` menyimpan `app-release.apk` dan `app-release.aab` sebagai artefak `android-builds` (`retention-days: 7`).

---

## Versioning & Rilis

- **Versi Saat Ini (`pubspec.yaml`):** `1.1.0+2` (naik dari `1.0.0+1` setelah penambahan fitur Search, Asisten AI, dan Optimasi Performa).
- **Versi Berikutnya (Rencana):** `1.2.0+3` (atau `1.1.1+3` jika rilis berikutnya hanya berisi *patch* bug), disertai tag Git `v1.1.0` pada commit `main` yang sudah lolos seluruh pipeline CI.

---

## Keamanan, Secrets & Risiko yang Masih Perlu Ditangani

1. **Keystore Signing Produksi:** Build rilis di workflow CI saat ini memakai *debug signing config* bawaan (`signingConfigs.getByName("debug")`) sehingga APK/AAB belum siap diunggah langsung ke Google Play Store. Untuk rilis produksi, `key.properties` dan file `.jks`/`.keystore` harus diinjeksi melalui **GitHub Actions Secrets** hanya pada workflow rilis yang dibatasi (bukan pada PR dari fork).
2. **`google-services.json` Asli:** File asli di-ignore dari Git; di CI memakai `google-services.json.example` agar build tetap berjalan tanpa membocorkan kredensial proyek Firebase ke log/repo publik.
3. **`--dart-define`:** Tidak digunakan untuk secret karena nilai `--dart-define` dikompilasi ke binary klien dan dapat diekstrak.

---

## Hasil Verifikasi Lokal (Sebelum Push)

- `dart format --output=none --set-exit-if-changed lib test integration_test`: **Lolos (`0 changed`)**
- `flutter analyze --fatal-infos`: **`No issues found!`**
- `flutter test --coverage`: **28 test lulus semua (`All tests passed!`)**
- `flutter build apk --release`: **Berhasil (`app-release.apk`)**
- `flutter build appbundle --release`: **Berhasil (`app-release.aab`)**

---

## Refleksi

1. **Masalah apa yang ditemukan otomatis sebelum perubahan di-merge?**
   - Format kode yang tidak konsisten, lint `prefer_initializing_formals` (yang gagal pada `--fatal-infos`), serta kegagalan unit/widget test setelah perubahan kode langsung tertangkap sebelum PR di-merge.
2. **Informasi apa yang Anda butuhkan untuk menyelidiki build yang gagal?**
   - Log step yang gagal pada tab **Actions** (pesan error Gradle/Dart, file dan nomor baris yang bermasalah), hash commit pemicu, versi Flutter/Java di runner, serta apakah kegagalan terjadi di tahap format, analyze, test, atau build Gradle.
3. **Bagian mana yang masih perlu persetujuan atau pemeriksaan manual sebelum rilis?**
   - Signing rilis produksi (keystore), peninjauan izin di `AndroidManifest.xml`, pengujian *push notification* FCM pada perangkat fisik nyata, dan persetujuan *code review* sebelum merge ke `main`.
