import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'messaging/push_service.dart';
import 'pages/announcement_page.dart';
import 'pages/home_page.dart';
import 'pages/login_page.dart';
import 'providers/auth_provider.dart';
import 'routes.dart';

final container = ProviderContainer();

class AuthListenable extends ChangeNotifier {
  AuthListenable(ProviderContainer container) {
    container.listen(authStateProvider, (prev, next) => notifyListeners());
  }
}

final router = GoRouter(
  refreshListenable: AuthListenable(container),
  redirect: (context, state) {
    final loggedIn = container.read(authStateProvider).value ?? false;
    final goingLogin = state.matchedLocation == AppRoutes.login;

    if (!loggedIn && !goingLogin) return AppRoutes.login;
    if (loggedIn && goingLogin) return AppRoutes.home;
    return null;
  },
  routes: [
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) => const LoginPage(),
    ),
    GoRoute(
      path: AppRoutes.home,
      builder: (context, state) => const HomePage(),
    ),
    GoRoute(
      path: AppRoutes.announcementPattern,
      builder: (context, state) =>
          AnnouncementPage(id: state.pathParameters['id'] ?? ''),
    ),
  ],
);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  // Daftarkan background handler sebelum runApp (wajib top-level)
  registerBackgroundHandler();

  // Inisialisasi notifikasi lokal & minta izin pengguna
  try {
    await requestNotificationPermission();
    await initLocalNotifications();
    listenForeground((route) => router.go(route));
  } catch (e) {
    debugPrint('Gagal inisialisasi notifikasi: $e');
  }

  // Ambil FCM Token dan daftarkan topik
  try {
    await initFcmToken(onToken: (token) async {
      final preview =
          token.length > 12 ? '${token.substring(0, 12)}...' : token;
      debugPrint('FCM Token siap (preview): $preview');
      // Jika backend API kampus sudah aktif, kirim token ke POST /devices:
      // final dio = container.read(dioProvider);
      // await dio.post('/devices', data: {'fcm_token': token, 'platform': 'android'});
    });
  } catch (e) {
    debugPrint('FCM Token gagal digenerate: $e');
  }

  // Tunggu status auth terbaca dari secure storage sebelum menangani deep link terminated
  await container.read(authStateProvider.future).catchError((_) => false);

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const MyApp(),
    ),
  );

  // Tangani klik notifikasi saat aplikasi dibuka dari state Terminated
  await handleTerminated((route) => router.go(route));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Campus Notify',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      routerConfig: router,
    );
  }
}
