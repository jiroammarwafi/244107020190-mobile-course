# #06 | Authentication, Security & FCM — Campus Notify

Aplikasi Flutter **Campus Notify** untuk praktikum Minggu 6: autentikasi aman berbasis token (`flutter_secure_storage`), auto-refresh JWT pada `401 Unauthorized` dengan Dio interceptor, guard route dengan `GoRouter` + Riverpod, serta *push notification* menggunakan Firebase Cloud Messaging (FCM) di tiga *app state* (*foreground*, *background*, dan *terminated*).

---

## Fitur Utama

1. **Autentikasi & Secure Storage (`Praktikum 1`)**
   - Penyimpanan `access_token` dan `refresh_token` terenkripsi menggunakan `flutter_secure_storage` (`lib/data/token_store.dart`), bukan `SharedPreferences`.
   - Interceptor Dio (`lib/data/api_client.dart`) otomatis menyisipkan `Authorization: Bearer <access>`, melakukan refresh sekali saat mendapat status `401`, mengulang request, atau membersihkan sesi (`clear()`) jika refresh ikut gagal.
   - Route guard `GoRouter` (`lib/main.dart`) mengarahkan pengguna yang belum login ke `/login`.
2. **FCM Permission & Token Lifecycle (`Praktikum 2`)**
   - Permintaan izin notifikasi runtime (`requestNotificationPermission`).
   - Pengambilan token awal (`getToken`), pemantauan rotasi token (`onTokenRefresh`), dan langganan topik broadcast `pengumuman-kampus`.
   - Tampilan debug token terpotong (12 karakter pertama + `...`) pada `LoginPage` dan `HomePage`.
   - Dokumentasi endpoint registrasi perangkat ke backend:
     ```http
     POST /devices
     Content-Type: application/json
     Authorization: Bearer <access_token>

     {
       "fcm_token": "<device_fcm_token>",
       "platform": "android"
     }
     ```
3. **Payload Gabungan, Tiga App State & Topic Messaging (`Praktikum 3`)**
   - Handler background top-level `@pragma('vm:entry-point')` (`firebaseMessagingBackgroundHandler`).
   - Banner lokal otomatis saat aplikasi di *foreground* melalui `flutter_local_notifications` + `AndroidNotificationChannel` (`high_importance_channel`).
   - Deep link klik notifikasi ke `/pengumuman/:id` pada state *foreground*, *background* (`onMessageOpenedApp`), dan *terminated* (`getInitialMessage`).
   - Toggle berlangganan / berhenti berlangganan topik `pengumuman-kampus` dari `HomePage`.
4. **Refactoring & Testing**
   - Konstanta rute dan parser murni `routeFromMessage` di `lib/routes.dart`.
   - Pemetaan error jaringan `DioException` ke pesan ramah pengguna di `lib/data/api_errors.dart`.
   - Unit test di `campus_notify/test/auth_push_test.dart` dan widget test di `campus_notify/test/widget_test.dart`.

---

## Stack Teknologi

- **Flutter** (Dart SDK `^3.13.2`)
- **State Management & Routing:** `flutter_riverpod`, `go_router`
- **Networking & Security:** `dio`, `flutter_secure_storage`
- **Push Notification:** `firebase_core`, `firebase_messaging`, `flutter_local_notifications`

---

## Struktur Folder

```text
06-week-6-authentication-security-fcm/
├── campus_notify/
│   ├── android/app/google-services.json.example
│   ├── lib/
│   │   ├── data/
│   │   │   ├── api_client.dart
│   │   │   ├── api_errors.dart
│   │   │   ├── auth_repository.dart
│   │   │   └── token_store.dart
│   │   ├── messaging/
│   │   │   └── push_service.dart
│   │   ├── pages/
│   │   │   ├── announcement_page.dart
│   │   │   ├── home_page.dart
│   │   │   └── login_page.dart
│   │   ├── providers/
│   │   │   └── auth_provider.dart
│   │   ├── main.dart
│   │   └── routes.dart
│   └── test/
│       ├── auth_push_test.dart
│       └── widget_test.dart
├── docs/
│   └── ai-challenge.md
├── screenshots/
│   ├── deep-link-announcement.png
│   ├── fcm-console-test.png
│   └── token-debug.png
└── README.md
```

---

## Cara Menjalankan

1. Masuk ke folder proyek Flutter:
   ```powershell
   cd 06-week-6-authentication-security-fcm\campus_notify
   ```
2. Salin template konfigurasi Firebase:
   ```powershell
   copy android\app\google-services.json.example android\app\google-services.json
   ```
   Lalu isi dengan `google-services.json` dari Firebase Console Anda (file asli diabaikan oleh `.gitignore`).
3. Ambil dependensi dan jalankan aplikasi pada emulator ber-Google Play Services (`x86_64`) atau perangkat fisik Android:
   ```powershell
   flutter pub get
   flutter run
   ```
4. Jalankan analisis statis dan pengujian:
   ```powershell
   flutter analyze
   flutter test
   ```

---

## Tabel Pengujian Tiga App State (FCM)

Contoh payload uji (gabungan `notification + data`):

```json
{
  "message": {
    "topic": "pengumuman-kampus",
    "notification": {
      "title": "Jadwal kuliah berubah",
      "body": "Kelas Mobile pindah ke Ruang A2 jam 13.00"
    },
    "data": {
      "route": "/pengumuman/3",
      "id": "3"
    }
  }
}
```

| State | Yang Diharapkan | Cara Uji | Status / Bukti |
|---|---|---|---|
| **Foreground** | Banner lokal muncul (`flutter_local_notifications`), klik masuk ke `/pengumuman/3` | Aplikasi terbuka, kirim pesan FCM dengan `data.route = "/pengumuman/3"` | Siap diuji di emulator/perangkat (halaman tujuan: `screenshots/deep-link-announcement.png`) |
| **Background** | Banner sistem muncul, klik masuk ke `/pengumuman/3` | Tekan Home, kirim dari Firebase Console, klik banner | Teruji (`screenshots/fcm-console-test.png`) |
| **Terminated** | Aplikasi terbuka ke `/pengumuman/3` via `getInitialMessage` | Swipe-close aplikasi, kirim pesan FCM, klik banner | Siap diuji di emulator/perangkat |

Bukti tampilan token debug terpotong tersedia di [`screenshots/token-debug.png`](screenshots/token-debug.png).

---

## Refleksi

1. **Mengapa refresh token tidak boleh disimpan di `SharedPreferences`? Apa risikonya bila bocor?**
   `SharedPreferences` menyimpan data sebagai file XML/plist polos tanpa enkripsi. Pada perangkat yang di-root atau melalui celah backup, file ini dapat dibaca dan refresh token yang berumur panjang dapat dicuri untuk terus mencetak *access token* baru tanpa diketahui pengguna.
2. **Apa yang rusak bila `onTokenRefresh` diabaikan selama satu semester perkuliahan?**
   Token FCM dapat berubah saat pengguna menginstal ulang aplikasi, menghapus data aplikasi, atau saat rotasi keamanan server. Jika `onTokenRefresh` diabaikan, backend akan terus mengirim notifikasi ke token lama yang sudah tidak valid (*stale token*) sehingga mahasiswa tidak lagi menerima pengumuman.
3. **Kapan memakai topik dan kapan memakai token perangkat?**
   - **Topik (`subscribeToTopic`):** digunakan untuk pesan *broadcast* ke banyak pengguna sekaligus, misalnya pengumuman libur kampus atau jadwal ujian satu angkatan (`pengumuman-kampus`).
   - **Token perangkat:** digunakan untuk pesan personal/sensitif yang hanya ditujukan ke satu pengguna, misalnya notifikasi nilai mata kuliah atau tagihan UKT.
4. **Bagian mana dari draf AI yang ditolak atau diperbaiki, dan mengapa?**
   Rincian lengkap perbaikan manual dan verifikasi teknis terdokumentasi di [`docs/ai-challenge.md`](docs/ai-challenge.md).
