import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../../core/failures.dart';
import '../../../../core/format.dart';
import '../../domain/repositories/push_repository.dart';

final _local = FlutterLocalNotificationsPlugin();

const AndroidNotificationChannel highImportanceChannel =
    AndroidNotificationChannel(
      'high_importance_channel',
      'High Importance Notifications',
      description: 'Channel ini digunakan untuk notifikasi penting kampus.',
      importance: Importance.max,
    );

const String campusAnnouncementTopic = 'pengumuman-kampus';

/// Handler background wajib fungsi top-level dengan @pragma('vm:entry-point').
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint(
    'FCM background message diterima: ${message.messageId}, '
    'route=${routeFromMessage(message.data)}',
  );
}

void registerBackgroundPushHandler() {
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
}

class PushRepositoryImpl implements PushRepository {
  String? _currentToken;
  String? _pendingDeepLink;
  void Function(String route)? _onNavigate;

  @override
  String? get currentToken => _currentToken;

  @override
  Future<Failure?> initialize({
    required void Function(String route) onNavigate,
    required Future<void> Function(String token) onToken,
  }) async {
    _onNavigate = onNavigate;

    try {
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        announcement: false,
        carPlay: false,
        criticalAlert: false,
      );

      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const ios = DarwinInitializationSettings();
      await _local.initialize(
        settings: const InitializationSettings(android: android, iOS: ios),
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null && payload.isNotEmpty) {
            if (_onNavigate != null) {
              _onNavigate!(payload);
            } else {
              _pendingDeepLink = payload;
            }
          }
        },
      );

      await _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(highImportanceChannel);

      // Foreground: tampilkan banner lokal manual.
      FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        final route = routeFromMessage(message.data);
        final notification = message.notification;
        final title =
            notification?.title ??
            message.data['title']?.toString() ??
            'Pengumuman Kampus';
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

      // Background -> diklik.
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        onNavigate(routeFromMessage(message.data));
      });

      // Token lifecycle (mengikuti API getToken & onTokenRefresh pada modul codelab).
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      _currentToken = token;
      if (token != null) await onToken(token);

      // ignore: deprecated_member_use
      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
        _currentToken = newToken;
        onToken(newToken);
      });

      await FirebaseMessaging.instance.subscribeToTopic(
        campusAnnouncementTopic,
      );

      // Terminated -> dibuka dari notifikasi.
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) {
        onNavigate(routeFromMessage(initial.data));
      } else if (_pendingDeepLink != null && _pendingDeepLink!.isNotEmpty) {
        final route = _pendingDeepLink!;
        _pendingDeepLink = null;
        onNavigate(route);
      }

      return null;
    } catch (e) {
      return UnexpectedFailure('Gagal inisialisasi push notification: $e');
    }
  }

  @override
  Future<Failure?> subscribeTopic(String topic) async {
    try {
      await FirebaseMessaging.instance.subscribeToTopic(topic);
      return null;
    } catch (e) {
      return UnexpectedFailure('Gagal subscribe topik $topic: $e');
    }
  }

  @override
  Future<Failure?> unsubscribeTopic(String topic) async {
    try {
      await FirebaseMessaging.instance.unsubscribeFromTopic(topic);
      return null;
    } catch (e) {
      return UnexpectedFailure('Gagal unsubscribe topik $topic: $e');
    }
  }
}
