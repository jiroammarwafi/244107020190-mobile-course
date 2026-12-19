import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/features/ai_assistant/domain/repositories/ai_repository.dart';
import 'package:campus_notify/features/ai_assistant/presentation/pages/ai_chat_page.dart';
import 'package:campus_notify/features/ai_assistant/presentation/providers/ai_providers.dart';
import 'package:campus_notify/features/announcements/domain/entities/announcement.dart';
import 'package:campus_notify/features/announcements/domain/repositories/announcement_repository.dart';
import 'package:campus_notify/features/announcements/presentation/pages/announcement_page.dart';
import 'package:campus_notify/features/announcements/presentation/pages/home_page.dart';
import 'package:campus_notify/features/announcements/presentation/providers/announcements_providers.dart';
import 'package:campus_notify/features/notifications/domain/repositories/push_repository.dart';
import 'package:campus_notify/features/notifications/presentation/providers/push_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAnnouncementRepo implements AnnouncementRepository {
  _FakeAnnouncementRepo({this.items = const []});

  final List<Announcement> items;

  @override
  Future<({Announcement? item, Failure? failure})> fetchAnnouncementById(
    String id,
  ) async {
    return (
      item: Announcement(
        id: id,
        title: 'Pengumuman #$id',
        body: 'Detail pengumuman dari fake repository.',
        publishedAt: DateTime(2026, 11, 12),
        category: 'Akademik',
      ),
      failure: null,
    );
  }

  @override
  Future<({List<Announcement> items, Failure? failure})> fetchAnnouncements({
    bool forceRefresh = false,
  }) async {
    return (items: items, failure: null);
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

class _FakeAiRepo implements AiRepository {
  _FakeAiRepo({this.fail = false});

  final bool fail;

  @override
  Future<({String? reply, Failure? failure})> ask({
    required String question,
    String? contextSummary,
  }) async {
    if (fail) {
      return (
        reply: null,
        failure: const AuthFailure('API key belum diatur (simulasi).'),
      );
    }
    return (reply: 'UTS dimulai pekan depan.', failure: null);
  }

  @override
  Future<Failure?> clearApiKey() async => null;

  @override
  Future<bool> hasApiKey() async => !fail;

  @override
  Future<Failure?> saveApiKey(String apiKey) async => null;
}

void main() {
  testWidgets(
    'AnnouncementPage menampilkan detail pengumuman via DI override',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            announcementRepositoryProvider.overrideWithValue(
              _FakeAnnouncementRepo(),
            ),
          ],
          child: const MaterialApp(home: AnnouncementPage(id: '3')),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Pengumuman #3'), findsNWidgets(2));
      expect(
        find.text('Detail pengumuman dari fake repository.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'HomePage menampilkan empty state saat daftar pengumuman kosong',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            announcementRepositoryProvider.overrideWithValue(
              _FakeAnnouncementRepo(items: const []),
            ),
            pushRepositoryProvider.overrideWithValue(_FakePushRepo()),
          ],
          child: const MaterialApp(home: HomePage()),
        ),
      );

      await tester.pumpAndSettle();

      expect(
        find.text('Belum ada pengumuman kampus saat ini.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'HomePage memfilter pengumuman dan menampilkan empty state search',
    (WidgetTester tester) async {
      final sample = [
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
          body: 'Pendaftaran beasiswa dibuka.',
          publishedAt: DateTime(2026, 11, 11),
          category: 'Kemahasiswaan',
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            announcementRepositoryProvider.overrideWithValue(
              _FakeAnnouncementRepo(items: sample),
            ),
            pushRepositoryProvider.overrideWithValue(_FakePushRepo()),
          ],
          child: const MaterialApp(home: HomePage()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Jadwal Ujian Tengah Semester'), findsOneWidget);
      expect(find.text('Pengumuman Beasiswa Prestasi'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'beasiswa');
      await tester.pumpAndSettle();

      expect(find.text('Pengumuman Beasiswa Prestasi'), findsOneWidget);
      expect(find.text('Jadwal Ujian Tengah Semester'), findsNothing);

      await tester.enterText(find.byType(TextField), 'zzz-tidak-ada');
      await tester.pumpAndSettle();

      expect(
        find.text('Tidak ada pengumuman yang cocok dengan "zzz-tidak-ada".'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'AiChatPage menampilkan mode fallback lokal saat AI API tidak tersedia',
    (WidgetTester tester) async {
      final sample = [
        Announcement(
          id: '101',
          title: 'Jadwal Ujian Tengah Semester',
          body: 'UTS dimulai pekan depan.',
          publishedAt: DateTime(2026, 11, 10),
          category: 'Akademik',
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            announcementRepositoryProvider.overrideWithValue(
              _FakeAnnouncementRepo(items: sample),
            ),
            aiRepositoryProvider.overrideWithValue(_FakeAiRepo(fail: true)),
          ],
          child: const MaterialApp(home: AiChatPage()),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Jadwal UTS?'));
      await tester.pumpAndSettle();

      expect(find.textContaining('[Mode Fallback Lokal]'), findsOneWidget);
      expect(
        find.textContaining('Jadwal Ujian Tengah Semester'),
        findsOneWidget,
      );
    },
  );
}
