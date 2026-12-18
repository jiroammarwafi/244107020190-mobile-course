import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/format.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
import 'features/notifications/data/repositories/push_repository_impl.dart';
import 'features/notifications/presentation/providers/push_providers.dart';
import 'routes.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  registerBackgroundPushHandler();

  final container = ProviderContainer();
  final router = createRouter(container);

  await container.read(authStateProvider.future).catchError((_) => false);

  final pushFailure = await container
      .read(pushRepositoryProvider)
      .initialize(
        onNavigate: (route) => router.go(route),
        onToken: (token) async {
          debugPrint('FCM Token siap: ${formatTokenPreview(token)}');
        },
      );
  if (pushFailure != null) {
    debugPrint('Push init info: ${pushFailure.message}');
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: CampusNotifyApp(routerConfig: router),
    ),
  );
}

class CampusNotifyApp extends StatelessWidget {
  const CampusNotifyApp({required this.routerConfig, super.key});

  final RouterConfig<Object> routerConfig;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Campus Notify (Clean Architecture)',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      routerConfig: routerConfig,
    );
  }
}
