import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/features/announcements/domain/entities/announcement.dart';
import 'package:campus_notify/features/announcements/domain/repositories/announcement_repository.dart';
import 'package:campus_notify/features/announcements/presentation/pages/home_page.dart';
import 'package:campus_notify/features/announcements/presentation/providers/announcements_providers.dart';
import 'package:campus_notify/features/auth/domain/entities/auth_session.dart';
import 'package:campus_notify/features/auth/domain/repositories/auth_repository.dart';
import 'package:campus_notify/features/auth/presentation/pages/login_page.dart';
import 'package:campus_notify/features/auth/presentation/providers/auth_providers.dart';
import 'package:campus_notify/features/notifications/domain/repositories/push_repository.dart';
import 'package:campus_notify/features/notifications/presentation/providers/push_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthRepository implements AuthRepository {
  bool loggedIn = false;

  @override
  Future<({bool isLoggedIn, Failure? failure})> hasActiveSession() async =>
      (isLoggedIn: loggedIn, failure: null);

  @override
  Future<({AuthSession? session, Failure? failure})> login({
    required String email,
    required String password,
  }) async {
    loggedIn = true;
    return (
      session: AuthSession(access: 'acc', refresh: 'ref', email: email),
      failure: null,
    );
  }

  @override
  Future<Failure?> logout() async {
    loggedIn = false;
    return null;
  }

  @override
  Future<({String? accessToken, Failure? failure})>
  refreshAccessToken() async => (accessToken: 'acc-2', failure: null);
}

class _FlakyAnnouncementRepository implements AnnouncementRepository {
  bool shouldFail = true;

  @override
  Future<({List<Announcement> items, Failure? failure})> fetchAnnouncements({
    bool forceRefresh = false,
  }) async {
    if (shouldFail) {
      return (
        items: const <Announcement>[],
        failure: const NetworkFailure('Koneksi terputus (simulasi)'),
      );
    }
    return (
      items: [
        Announcement(
          id: '101',
          title: 'Jadwal Ujian Tengah Semester',
          body: 'UTS dimulai pekan depan.',
          publishedAt: DateTime(2026, 11, 10),
          category: 'Akademik',
        ),
      ],
      failure: null,
    );
  }

  @override
  Future<({Announcement? item, Failure? failure})> fetchAnnouncementById(
    String id,
  ) {
    throw UnimplementedError();
  }
}

class _FakePushRepo implements PushRepository {
  @override
  String? get currentToken => 'mock-fcm-token-123456';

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
  testWidgets(
    'LoginPage memvalidasi email & password tidak valid lalu sukses',
    (WidgetTester tester) async {
      final authRepo = _FakeAuthRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(authRepo),
            pushRepositoryProvider.overrideWithValue(_FakePushRepo()),
          ],
          child: const MaterialApp(home: LoginPage()),
        ),
      );
      await tester.pumpAndSettle();

      // Masukkan input tidak valid
      await tester.enterText(
        find.byKey(const Key('login-email-field')),
        'bukan-email',
      );
      await tester.enterText(
        find.byKey(const Key('login-password-field')),
        '123',
      );
      await tester.ensureVisible(find.byKey(const Key('login-submit-button')));
      await tester.tap(find.byKey(const Key('login-submit-button')));
      await tester.pumpAndSettle();

      expect(find.text('Masukkan email yang valid'), findsOneWidget);
      expect(find.text('Kata sandi minimal 6 karakter'), findsOneWidget);
      expect(authRepo.loggedIn, isFalse);

      // Masukkan input valid
      await tester.enterText(
        find.byKey(const Key('login-email-field')),
        'mhs@kampus.ac.id',
      );
      await tester.enterText(
        find.byKey(const Key('login-password-field')),
        'password123',
      );
      await tester.tap(find.byKey(const Key('login-submit-button')));
      await tester.pumpAndSettle();

      expect(authRepo.loggedIn, isTrue);
    },
  );

  testWidgets('HomePage menampilkan pesan error dan pulih saat Coba Lagi', (
    WidgetTester tester,
  ) async {
    final flakyRepo = _FlakyAnnouncementRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          announcementRepositoryProvider.overrideWithValue(flakyRepo),
          pushRepositoryProvider.overrideWithValue(_FakePushRepo()),
        ],
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Gagal memuat:'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);

    // Simulasikan jaringan kembali normal lalu tekan Coba Lagi
    flakyRepo.shouldFail = false;
    await tester.ensureVisible(find.text('Coba Lagi'));
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Jadwal Ujian Tengah Semester'), findsOneWidget);
  });
}
