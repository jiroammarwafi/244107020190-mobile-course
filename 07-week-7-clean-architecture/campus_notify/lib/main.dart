import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/format.dart';
import 'core/monitoring/log_sanitizer.dart';
import 'core/monitoring/telemetry_service.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
import 'features/notifications/data/repositories/push_repository_impl.dart';
import 'features/notifications/presentation/providers/push_providers.dart';
import 'routes.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(
      LogSanitizer.sanitize(error.toString()),
      stack,
      fatal: true,
    );
    return true;
  };

  registerBackgroundPushHandler();

  final container = ProviderContainer();
  final router = createRouter(container);

  await container.read(authStateProvider.future).catchError((_) => false);

  final pushFailure = await container
      .read(pushRepositoryProvider)
      .initialize(
        onNavigate: (route) => router.go(route),
        onToken: (token) async {
          if (kDebugMode) {
            debugPrint('FCM Token siap: ${formatTokenPreview(token)}');
          }
        },
      );
  if (pushFailure != null) {
    final sanitizedMessage = LogSanitizer.sanitize(pushFailure.message);
    if (kDebugMode) {
      debugPrint('Push init info: $sanitizedMessage');
    }
    await container
        .read(telemetryServiceProvider)
        .recordNonFatalError(
          sanitizedMessage,
          StackTrace.current,
          reason: 'Push notification initialization notice',
        );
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
