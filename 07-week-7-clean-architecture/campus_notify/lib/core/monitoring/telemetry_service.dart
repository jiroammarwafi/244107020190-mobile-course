import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'log_sanitizer.dart';

/// Abstraksi monitoring & analytics agar kode UI/domain tidak terikat langsung
/// ke instance statis Firebase dan tetap mudah diuji secara deterministik.
abstract class TelemetryService {
  Future<void> logEvent(
    String name, {
    Map<String, Object?> parameters = const {},
  });

  Future<void> recordNonFatalError(
    Object error,
    StackTrace stack, {
    String? reason,
  });

  void triggerTestFatalCrash();
}

/// Implementasi produksi menggunakan Firebase Analytics & Crashlytics.
/// Aman saat dipanggil di environment test tanpa inisialisasi Firebase native.
class FirebaseTelemetryService implements TelemetryService {
  const FirebaseTelemetryService();

  bool get _isFirebaseReady => Firebase.apps.isNotEmpty;

  @override
  Future<void> logEvent(
    String name, {
    Map<String, Object?> parameters = const {},
  }) async {
    if (!_isFirebaseReady) return;
    final safeParams = LogSanitizer.sanitizeParameters(parameters);
    await FirebaseAnalytics.instance.logEvent(
      name: name,
      parameters: safeParams.isEmpty ? null : safeParams,
    );
  }

  @override
  Future<void> recordNonFatalError(
    Object error,
    StackTrace stack, {
    String? reason,
  }) async {
    if (!_isFirebaseReady) return;
    final safeReason = reason == null ? null : LogSanitizer.sanitize(reason);
    final safeError = LogSanitizer.sanitize(error.toString());
    await FirebaseCrashlytics.instance.recordError(
      safeError,
      stack,
      reason: safeReason,
      fatal: false,
    );
  }

  @override
  void triggerTestFatalCrash() {
    if (!_isFirebaseReady) return;
    FirebaseCrashlytics.instance.crash();
  }
}

/// Implementasi no-op untuk lingkungan test terisolasi.
class NoopTelemetryService implements TelemetryService {
  const NoopTelemetryService();

  @override
  Future<void> logEvent(
    String name, {
    Map<String, Object?> parameters = const {},
  }) async {}

  @override
  Future<void> recordNonFatalError(
    Object error,
    StackTrace stack, {
    String? reason,
  }) async {}

  @override
  void triggerTestFatalCrash() {
    if (kDebugMode) {
      debugPrint('Test fatal crash diabaikan pada NoopTelemetryService.');
    }
  }
}

final telemetryServiceProvider = Provider<TelemetryService>(
  (ref) => const FirebaseTelemetryService(),
);
