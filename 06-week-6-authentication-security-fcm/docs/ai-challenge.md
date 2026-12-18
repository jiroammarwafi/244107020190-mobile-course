# AI Challenge & Verification Log — Week 06 (Campus Notify)

Dokumen ini mencatat penggunaan AI coding assistant pada pengerjaan **Jobsheet #06: Authentication, Security & FCM**, hasil verifikasi manual, serta perbaikan yang dilakukan.

---

## 1. Prompt yang Digunakan

```text
Aplikasi Flutter Campus Notification App.
Stack: firebase_messaging, flutter_local_notifications,
flutter_secure_storage, go_router, Riverpod.
Buatkan PushService dengan:
- requestPermission + getToken + onTokenRefresh (kirim ke POST /devices)
- onMessage (tampilkan local notification manual)
- onMessageOpenedApp + getInitialMessage (navigasi ke data.route)
- subscribe/unsubscribe topic pengumuman-kampus
- background handler top-level dengan @pragma('vm:entry-point')
Tandai bagian yang BERBEDA untuk Android 13+ vs iOS,
dan bagian yang tidak boleh mengakses BuildContext.
```

---

## 2. Ringkasan Output Awal AI & Temuan Masalah

Pada draf awal dari codelab dan generasi awal:
1. **`flutter_local_notifications` v23 API mismatch:** Pemanggilan `_local.initialize(...)` menggunakan positional argument sehingga gagal compile; harus memakai named parameter `settings:`.
2. **Android Gradle SDK & Desugaring:** `flutter_local_notifications` v23 mensyaratkan `compileSdk = 37` dan `isCoreLibraryDesugaringEnabled = true` + `desugar_jdk_libs` di `android/app/build.gradle.kts`.
3. **Notification Channel Android (Heads-up):** Tanpa `AndroidNotificationChannel` dengan `Importance.max` dan metadata `com.google.firebase.messaging.default_notification_channel_id` di `AndroidManifest.xml`, Android menandai notifikasi sebagai *unimportant* (`No heads up`).
4. **Navigasi state Terminated vs Async Auth:** Karena `authStateProvider` bersifat asinkron (`AsyncNotifier<bool>`), pemanggilan `handleTerminated` sebelum `authStateProvider.future` selesai dapat memicu `GoRouter.redirect` ke `/login` terlebih dahulu.
5. **Keamanan Log & Repository:** Token FCM tidak boleh dicetak penuh ke log produksi/screenshot, dan `google-services.json` asli diabaikan di `.gitignore` dengan menyediakan `google-services.json.example`.

---

## 3. Checklist Verifikasi Teknis

| Kriteria Verifikasi | Status | Implementasi di Proyek |
|---|---|---|
| Background handler top-level dengan `@pragma('vm:entry-point')` | Terpenuhi | `firebaseMessagingBackgroundHandler` di `lib/messaging/push_service.dart` (tidak mengakses `BuildContext` / `WidgetRef` / `ProviderContainer`). |
| `onTokenRefresh` memperbarui & mengirim token baru ke callback backend | Terpenuhi | `FirebaseMessaging.instance.onTokenRefresh.listen(...)` memanggil `onToken(newToken)`. |
| Foreground memakai local notification manual | Terpenuhi | `FirebaseMessaging.onMessage.listen(...)` memanggil `_local.show(...)` dengan `highImportanceChannel`. |
| Klik notifikasi di 3 state mengarah ke `data.route` | Terpenuhi | `onDidReceiveNotificationResponse` (foreground), `onMessageOpenedApp` (background), `getInitialMessage` (terminated). |
| Token tidak di-log penuh / tidak di-hardcode | Terpenuhi | Log dan UI debug hanya menampilkan 12 karakter pertama + `...`; `google-services.json` di-ignore di Git. |

---

## 4. Perbedaan Android 13+ vs iOS & Batasan Isolate

- **Android 13+ (API 33+):** Wajib meminta izin runtime `POST_NOTIFICATIONS` (`requestPermission()`) dan wajib membuat `AndroidNotificationChannel` (`high_importance_channel`) agar banner *heads-up* muncul.
- **iOS:** Memerlukan `DarwinInitializationSettings()`, konfigurasi APNs Key di Firebase Console, serta capability **Push Notifications** & **Background Modes (Remote notifications)** di Xcode.
- **Bagian yang tidak boleh mengakses `BuildContext` / Riverpod:** `firebaseMessagingBackgroundHandler` berjalan di **background Dart isolate** terpisah saat aplikasi tidak aktif, sehingga hanya boleh melakukan logging atau penyimpanan data ringan (tanpa UI/navigasi langsung).
