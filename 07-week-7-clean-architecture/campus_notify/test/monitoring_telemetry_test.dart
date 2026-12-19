import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/core/monitoring/log_sanitizer.dart';
import 'package:campus_notify/core/monitoring/telemetry_service.dart';
import 'package:campus_notify/features/announcements/domain/entities/announcement.dart';
import 'package:campus_notify/features/announcements/domain/repositories/announcement_repository.dart';
import 'package:campus_notify/features/announcements/presentation/pages/home_page.dart';
import 'package:campus_notify/features/announcements/presentation/providers/announcements_providers.dart';
import 'package:campus_notify/features/notifications/domain/repositories/push_repository.dart';
import 'package:campus_notify/features/notifications/presentation/providers/push_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _SpyTelemetryService implements TelemetryService {
  final List<({String name, Map<String, Object?> parameters})> events = [];
  final List<({Object error, String? reason})> nonFatalErrors = [];
  int fatalCrashCalls = 0;

  @override
  Future<void> logEvent(
    String name, {
    Map<String, Object?> parameters = const {},
  }) async {
    events.add((
      name: name,
      parameters: LogSanitizer.sanitizeParameters(parameters),
    ));
  }

  @override
  Future<void> recordNonFatalError(
    Object error,
    StackTrace stack, {
    String? reason,
  }) async {
    nonFatalErrors.add((
      error: LogSanitizer.sanitize(error.toString()),
      reason: reason,
    ));
  }

  @override
  void triggerTestFatalCrash() {
    fatalCrashCalls++;
  }
}

class _DummyAnnouncementRepo implements AnnouncementRepository {
  @override
  Future<({Announcement? item, Failure? failure})> fetchAnnouncementById(
    String id,
  ) async => (item: null, failure: null);

  @override
  Future<({List<Announcement> items, Failure? failure})> fetchAnnouncements({
    bool forceRefresh = false,
  }) async => (items: const <Announcement>[], failure: null);
}

class _DummyPushRepo implements PushRepository {
  @override
  String? get currentToken => 'dummy-token-123456';

  @override
  Future<Failure?> initialize({
    required void Function(String route) onNavigate,
    required Future<void> Function(String token) onToken,
  }) async => null;

  @override
  Future<Failure?> subscribeTopic(String topic) async => null;

  @override
  Future<Failure?> unsubscribeTopic(String topic) async => null;
}

void main() {
  group('LogSanitizer', () {
    test('menyamarkan token, email, NIK, nomor HP, dan URL privat', () {
      const rawLog =
          'DioException pada https://192.168.1.10:8080/api/login?secret=123 '
          'header Bearer abc.def_123 user mahasiswa@polinema.ac.id '
          'nik=3573012345678901 telp 081234567890 api_key=AIzaSyTest123';

      final sanitized = LogSanitizer.sanitize(rawLog);

      expect(sanitized, isNot(contains('192.168.1.10')));
      expect(sanitized, isNot(contains('abc.def_123')));
      expect(sanitized, isNot(contains('mahasiswa@polinema.ac.id')));
      expect(sanitized, isNot(contains('3573012345678901')));
      expect(sanitized, isNot(contains('081234567890')));
      expect(sanitized, isNot(contains('AIzaSyTest123')));
      expect(sanitized, contains('[URL_PRIVAT_DISENSOR]'));
      expect(sanitized, contains('Bearer [TOKEN_DISENSOR]'));
      expect(sanitized, contains('[EMAIL_DISENSOR]'));
      expect(sanitized, contains('[NIK_DISENSOR]'));
      expect(sanitized, contains('[TELEPON_DISENSOR]'));
      expect(sanitized, contains('api_key=[RAHASIA_DISENSOR]'));
    });

    test('membiarkan pesan teknis aman tetap terbaca', () {
      const safeLog =
          'SocketException: Timeout saat memuat daftar pengumuman Akademik';
      expect(LogSanitizer.sanitize(safeLog), equals(safeLog));
    });

    test(
      'sanitizeParameters membuang key sensitif dan menjaga parameter aman',
      () {
        final cleaned = LogSanitizer.sanitizeParameters({
          'screen_name': 'home',
          'retry_count': 2,
          'is_cached': true,
          'email': 'rahasia@polinema.ac.id',
          'token': 'secret-jwt',
          'user_id': 'u-999',
          'category': 'Akademik',
        });

        expect(cleaned, {
          'screen_name': 'home',
          'retry_count': 2,
          'is_cached': 1,
          'category': 'Akademik',
        });
        expect(cleaned.containsKey('email'), isFalse);
        expect(cleaned.containsKey('token'), isFalse);
        expect(cleaned.containsKey('user_id'), isFalse);
      },
    );
  });

  group('HomePage Beta Telemetry Dialog', () {
    testWidgets('mengirim event beta_feedback_sent dan laporan non-fatal', (
      WidgetTester tester,
    ) async {
      final spyTelemetry = _SpyTelemetryService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            announcementRepositoryProvider.overrideWithValue(
              _DummyAnnouncementRepo(),
            ),
            pushRepositoryProvider.overrideWithValue(_DummyPushRepo()),
            telemetryServiceProvider.overrideWithValue(spyTelemetry),
          ],
          child: const MaterialApp(home: HomePage()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('home-telemetry-button')));
      await tester.pumpAndSettle();

      expect(find.text('Diagnostik Telemetry Beta'), findsOneWidget);

      await tester.tap(find.byKey(const Key('telemetry-analytics-button')));
      await tester.pumpAndSettle();

      expect(spyTelemetry.events.length, 1);
      expect(spyTelemetry.events.first.name, 'beta_feedback_sent');
      expect(spyTelemetry.events.first.parameters, {'screen_name': 'home'});
      expect(
        find.text('Event Analytics beta_feedback_sent tercatat.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('home-telemetry-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('telemetry-nonfatal-button')));
      await tester.pumpAndSettle();

      expect(spyTelemetry.nonFatalErrors.length, 1);
      expect(
        spyTelemetry.nonFatalErrors.first.reason,
        'Uji Crashlytics non-fatal dari dialog beta',
      );
    });

    testWidgets('uji fatal crash meminta konfirmasi sebelum dijalankan', (
      WidgetTester tester,
    ) async {
      final spyTelemetry = _SpyTelemetryService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            announcementRepositoryProvider.overrideWithValue(
              _DummyAnnouncementRepo(),
            ),
            pushRepositoryProvider.overrideWithValue(_DummyPushRepo()),
            telemetryServiceProvider.overrideWithValue(spyTelemetry),
          ],
          child: const MaterialApp(home: HomePage()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('home-telemetry-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('telemetry-fatal-button')));
      await tester.pumpAndSettle();

      expect(find.text('Konfirmasi Uji Crash Fatal'), findsOneWidget);
      expect(spyTelemetry.fatalCrashCalls, 0);

      await tester.tap(find.text('Picu Crash Uji'));
      await tester.pumpAndSettle();

      expect(spyTelemetry.fatalCrashCalls, 1);
    });
  });
}
