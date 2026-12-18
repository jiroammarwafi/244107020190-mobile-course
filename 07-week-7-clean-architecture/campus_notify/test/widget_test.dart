import 'package:campus_notify/core/failures.dart';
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
  Future<({List<Announcement> items, Failure? failure})>
  fetchAnnouncements() async {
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
}
