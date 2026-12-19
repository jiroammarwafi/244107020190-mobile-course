# #12 | Pengujian dan Jaminan Kualitas — Campus Notify

Penyusunan *test suite* lengkap (**Unit Test**, **Widget Test**, **Integration Test**, dan **Code Coverage**) pada proyek **Campus Notify** (`07-week-7-clean-architecture/campus_notify`).

---

## Skenario Pengujian

### 1. Unit Test (Logika, Kasus Tepi, & Dependensi Fake)
- [`test/qa_unit_suite_test.dart`](test/qa_unit_suite_test.dart):
  - **Sukses:** `LoginUser` menerima password tepat 6 karakter (batas bawah valid); `AuthRepositoryImpl` menjalankan siklus `login` → `refreshAccessToken` → `logout` menggunakan `_InMemoryTokenStore`.
  - **Kasus tepi & tidak valid:** `LoginUser` menolak email kosong dan password 5 karakter (`< 6`).
  - **Error / kegagalan:** `LoginUser` meneruskan `AuthFailure` dari repository; `refreshAccessToken()` gagal saat refresh token kosong; `mapDioErrorToFailure` memetakan `connectionTimeout`, `connectionError`, `401`, dan `500`.
- [`test/ai_assistant_test.dart`](test/ai_assistant_test.dart): validasi pertanyaan kosong, penyensoran NIK 16 digit & nomor HP, respons sukses, dan `NetworkFailure`.
- [`test/search_announcements_test.dart`](test/search_announcements_test.dart): pencarian *case-insensitive*, kategori + urutan terbaru, query tak cocok, dan `NetworkFailure`.
- [`test/performance_optimization_test.dart`](test/performance_optimization_test.dart): TTL cache hit vs TTL kedaluwarsa & `forceRefresh`.
- [`test/get_announcements_test.dart`](test/get_announcements_test.dart) & [`test/login_user_test.dart`](test/login_user_test.dart).

### 2. Widget Test (UI, Interaksi, Validasi, & Error Recovery)
- [`test/qa_widget_suite_test.dart`](test/qa_widget_suite_test.dart):
  - `LoginPage`: memverifikasi validasi email & password tidak valid (menggunakan `Key('login-email-field')`, `Key('login-password-field')`, `Key('login-submit-button')`), lalu login sukses.
  - `HomePage`: memverifikasi pesan error saat repository gagal dan pemulihan daftar setelah menekan **`Coba Lagi`**.
- [`test/widget_test.dart`](test/widget_test.dart): `AnnouncementPage`, `HomePage` empty state + search filter, dan `AiChatPage` fallback mode.

### 3. Integration Test (Alur End-to-End di Perangkat)
- [`integration_test/app_test.dart`](integration_test/app_test.dart):
  - Menjalankan alur utama aplikasi secara terpadu: `LoginPage` → masuk ke `HomePage` → cari `"beasiswa"` → buka detail `AnnouncementPage (#102)` → kembali ke Beranda → buka `AiChatPage` → pilih `"Jadwal UTS?"` → verifikasi `[Mode Fallback Lokal]`.

---

## Cara Menjalankan & Hasil Pemeriksaan

```powershell
cd 07-week-7-clean-architecture\campus_notify
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test --coverage
flutter test integration_test/app_test.dart -d emulator-5554
```

### Hasil Verifikasi
- **`dart format --output=none --set-exit-if-changed lib test integration_test`:** Lolos (`0 changed`).
- **`flutter analyze`:** **`No issues found!`** (0 error, 0 warning, 0 info).
- **`flutter test --coverage`:** **28 test lulus semua (`All tests passed!`)**.
- **Cakupan Kode (`coverage/lcov.info`):** **`454 / 751` baris teruji (`60.5%`)**.
- **`flutter test integration_test/app_test.dart -d emulator-5554`:** **Lulus (`All tests passed!`)** langsung pada emulator Android (`emulator-5554`).

---

## Temuan yang Belum Terselesaikan / Keterbatasan
- Pengujian notifikasi FCM *native* pada kondisi *background* dan *terminated* tidak dapat disimulasikan penuh di `flutter_test` tanpa Firebase Cloud Messaging sungguhan, sehingga tetap diverifikasi melalui uji manual di perangkat/emulator (terdokumentasi di Week 6).
- `flutter_secure_storage` dan `FirebaseMessaging` pada unit/integration test digantikan dengan *fake repository* agar test tetap deterministik dan cepat tanpa ketergantungan jaringan/keystore perangkat.

---

## Refleksi

1. **Bug apa yang paling mungkin terlewat tanpa pengujian yang Anda tulis?**
   - Pada `integration_test/app_test.dart`, pengujian di emulator nyata (`Small_Phone`) langsung menangkap bug tata letak bahwa item `Pengumuman Beasiswa Prestasi` berada di batas bawah layar (`Offset(176.0, 592.0)`) sehingga tidak dapat di-tap tanpa `ensureVisible` / scroll. Selain itu, tanpa unit test `AskCampusAssistant`, kebocoran pola NIK/telepon atau regresi pada *case-insensitive search* akan mudah terlewat.
2. **Bagian mana yang perlu fake, dan bagaimana fake itu membuat pengujian lebih konsisten?**
   - Repository (`AuthRepository`, `AnnouncementRepository`, `PushRepository`, `AiRepository`) dan `TokenStore` perlu *fake* karena implementasi aslinya bergantung pada `FlutterSecureStorage`, `Dio` jaringan, dan `FirebaseMessaging`. Dengan fake, test berjalan dalam hitungan detik, deterministik (tidak bergantung koneksi internet), dan skenario error (`NetworkFailure`, `AuthFailure`) bisa disimulasikan kapan saja.
3. **Apa perbedaan nilai yang diberikan pengujian widget dan pengujian integrasi pada fitur Anda?**
   - **Widget test** menguji satu layar secara terisolasi (misal validasi form di `LoginPage` atau retry error di `HomePage`) dengan sangat cepat. **Integration test** memverifikasi keterhubungan antar-layar, `GoRouter` redirect guard, `ProviderContainer`, serta ukuran layar perangkat sungguhan dari awal login hingga masuk ke Asisten AI.
