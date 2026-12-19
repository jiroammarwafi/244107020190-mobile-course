import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/features/ai_assistant/domain/repositories/ai_repository.dart';
import 'package:campus_notify/features/ai_assistant/presentation/providers/ai_providers.dart';
import 'package:campus_notify/features/announcements/domain/entities/announcement.dart';
import 'package:campus_notify/features/announcements/domain/repositories/announcement_repository.dart';
import 'package:campus_notify/features/announcements/presentation/providers/announcements_providers.dart';
import 'package:campus_notify/features/auth/domain/entities/auth_session.dart';
import 'package:campus_notify/features/auth/domain/repositories/auth_repository.dart';
import 'package:campus_notify/features/auth/presentation/providers/auth_providers.dart';
import 'package:campus_notify/features/notifications/domain/repositories/push_repository.dart';
import 'package:campus_notify/features/notifications/presentation/providers/push_providers.dart';
import 'package:campus_notify/main.dart';
import 'package:campus_notify/routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

class _IntegrationAuthRepo implements AuthRepository {
  bool _loggedIn = false;

  @override
  Future<({bool isLoggedIn, Failure? failure})> hasActiveSession() async =>
      (isLoggedIn: _loggedIn, failure: null);

  @override
  Future<({AuthSession? session, Failure? failure})> login({
    required String email,
    required String password,
  }) async {
    _loggedIn = true;
    return (
      session: AuthSession(access: 'acc', refresh: 'ref', email: email),
      failure: null,
    );
  }

  @override
  Future<Failure?> logout() async {
    _loggedIn = false;
    return null;
  }

  @override
  Future<({String? accessToken, Failure? failure})>
  refreshAccessToken() async => (accessToken: 'acc-2', failure: null);
}

class _IntegrationAnnouncementRepo implements AnnouncementRepository {
  final _items = [
    Announcement(
      id: '101',
      title: 'Jadwal Ujian Tengah Semester',
      body: 'UTS dimulai pekan depan.',
      publishedAt: DateTime(2026, 11, 10),
      category: 'Akademik',
    ),
    Announcement(
      id: '102',
      title: 'Pengumuman Beasiswa Prestasi',
      body: 'Pendaftaran beasiswa prestasi dibuka.',
      publishedAt: DateTime(2026, 11, 11),
      category: 'Kemahasiswaan',
    ),
  ];

  @override
  Future<({List<Announcement> items, Failure? failure})> fetchAnnouncements({
    bool forceRefresh = false,
  }) async => (items: _items, failure: null);

  @override
  Future<({Announcement? item, Failure? failure})> fetchAnnouncementById(
    String id,
  ) async {
    final found = _items.firstWhere(
      (e) => e.id == id,
      orElse: () => _items.first,
    );
    return (item: found, failure: null);
  }
}

class _IntegrationPushRepo implements PushRepository {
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

class _IntegrationAiRepo implements AiRepository {
  @override
  Future<({String? reply, Failure? failure})> ask({
    required String question,
    String? contextSummary,
  }) async => (
    reply: null,
    failure: const AuthFailure('API key belum diatur (mode uji integrasi).'),
  );

  @override
  Future<Failure?> clearApiKey() async => null;

  @override
  Future<bool> hasApiKey() async => false;

  @override
  Future<Failure?> saveApiKey(String apiKey) async => null;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Alur utama: login -> cari pengumuman -> detail -> asisten AI', (
    WidgetTester tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(_IntegrationAuthRepo()),
        announcementRepositoryProvider.overrideWithValue(
          _IntegrationAnnouncementRepo(),
        ),
        pushRepositoryProvider.overrideWithValue(_IntegrationPushRepo()),
        aiRepositoryProvider.overrideWithValue(_IntegrationAiRepo()),
      ],
    );
    addTearDown(container.dispose);

    final router = createRouter(container);
    await container.read(authStateProvider.future);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: CampusNotifyApp(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Berada di LoginPage -> masuk dengan kredensial default yang valid
    expect(find.text('Login Campus Notify'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('login-submit-button')));
    await tester.tap(find.byKey(const Key('login-submit-button')));
    await tester.pumpAndSettle();

    // 2. Masuk ke HomePage -> cari "beasiswa"
    expect(find.text('Campus Notify - Beranda'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('home-search-field')),
      'beasiswa',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.text('Pengumuman Beasiswa Prestasi'), findsOneWidget);
    expect(find.text('Jadwal Ujian Tengah Semester'), findsNothing);

    // 3. Buka detail pengumuman (tap ListTile)
    final tileFinder = find.ancestor(
      of: find.text('Pengumuman Beasiswa Prestasi'),
      matching: find.byType(ListTile),
    );
    await tester.ensureVisible(tileFinder);
    await tester.pumpAndSettle();
    await tester.tap(tileFinder, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('Pengumuman #102'), findsOneWidget);
    expect(find.text('Pendaftaran beasiswa prestasi dibuka.'), findsOneWidget);

    // 4. Kembali ke Beranda lalu buka Asisten AI Kampus
    await tester.ensureVisible(find.text('Kembali ke Beranda'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kembali ke Beranda'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('home-ai-button')));
    await tester.tap(find.byKey(const Key('home-ai-button')));
    await tester.pumpAndSettle();

    expect(find.text('Asisten AI Kampus'), findsOneWidget);
    await tester.tap(find.text('Jadwal UTS?'));
    await tester.pumpAndSettle();

    expect(find.textContaining('[Mode Fallback Lokal]'), findsOneWidget);
  });
}
