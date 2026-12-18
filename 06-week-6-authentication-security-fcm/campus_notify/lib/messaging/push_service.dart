import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../routes.dart';

final _local = FlutterLocalNotificationsPlugin();

const AndroidNotificationChannel highImportanceChannel =
    AndroidNotificationChannel(
  'high_importance_channel',
  'High Importance Notifications',
  description: 'Channel ini digunakan untuk notifikasi penting kampus.',
  importance: Importance.max,
);

const String campusAnnouncementTopic = 'pengumuman-kampus';

String? currentFcmToken;
String? pendingDeepLink;
void Function(String route)? _onSelectNotificationRoute;

/// Handler background wajib berupa fungsi top-level dengan @pragma('vm:entry-point')
/// karena berjalan di isolate terpisah (tidak boleh mengakses BuildContext / Riverpod).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint(
    'FCM background message diterima: ${message.messageId}, '
    'route=${routeFromMessage(message.data)}',
  );
}

void registerBackgroundHandler() {
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
}

Future<bool> requestNotificationPermission() async {
  final settings = await FirebaseMessaging.instance.requestPermission(
    alert: true,
    badge: true,
    sound: true,
    announcement: false,
    carPlay: false,
    criticalAlert: false,
  );
  return settings.authorizationStatus == AuthorizationStatus.authorized ||
      settings.authorizationStatus == AuthorizationStatus.provisional;
}

Future<void> initLocalNotifications() async {
  const android = AndroidInitializationSettings('@mipmap/ic_launcher');
  const ios = DarwinInitializationSettings();
  await _local.initialize(
    settings: const InitializationSettings(android: android, iOS: ios),
    onDidReceiveNotificationResponse: (response) {
      final payload = response.payload;
      if (payload != null && payload.isNotEmpty) {
        if (_onSelectNotificationRoute != null) {
          _onSelectNotificationRoute!(payload);
        } else {
          pendingDeepLink = payload;
        }
      }
    },
  );

  // Buat Notification Channel untuk Android dengan prioritas tinggi
  await _local
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(highImportanceChannel);
}

/// Mengaktifkan listener untuk state Foreground (onMessage) dan Background (onMessageOpenedApp).
void listenForeground(void Function(String route) go) {
  _onSelectNotificationRoute = go;

  // 1. Foreground: sistem TIDAK menampilkan banner otomatis,
  //    jadi tampilkan manual via flutter_local_notifications.
  FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
    final route = routeFromMessage(message.data);
    final notification = message.notification;
    final title =
        notification?.title ?? message.data['title']?.toString() ?? 'Pengumuman Kampus';
    final body =
        notification?.body ?? message.data['body']?.toString() ?? '';

    await _local.show(
      id: message.hashCode,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          highImportanceChannel.id,
          highImportanceChannel.name,
          channelDescription: highImportanceChannel.description,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: route,
    );
  });

  // 2. Background -> notifikasi diklik pengguna.
  FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    go(routeFromMessage(message.data));
  });
}

/// Menangani klik notifikasi saat aplikasi dibuka dari kondisi Terminated.
Future<void> handleTerminated(void Function(String route) go) async {
  final initial = await FirebaseMessaging.instance.getInitialMessage();
  if (initial != null) {
    go(routeFromMessage(initial.data));
    return;
  }

  if (pendingDeepLink != null && pendingDeepLink!.isNotEmpty) {
    final route = pendingDeepLink!;
    pendingDeepLink = null;
    go(route);
  }
}

Future<void> initFcmToken({
  required Future<void> Function(String token) onToken,
}) async {
  // 1. Ambil token saat ini dan kirim ke backend.
  final token = await FirebaseMessaging.instance.getToken();
  currentFcmToken = token;
  if (token != null) await onToken(token);

  // 2. Token bisa berubah (reinstall, clear data, rotasi keamanan).
  FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
    currentFcmToken = newToken;
    onToken(newToken);
  });

  // 3. Langganan topik kampus secara default.
  await subscribeAnnouncementTopic();
}

Future<void> subscribeAnnouncementTopic() async {
  await FirebaseMessaging.instance.subscribeToTopic(campusAnnouncementTopic);
}

Future<void> unsubscribeAnnouncementTopic() async {
  await FirebaseMessaging.instance.unsubscribeFromTopic(campusAnnouncementTopic);
}
