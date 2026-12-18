import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/features/announcements/domain/entities/announcement.dart';
import 'package:campus_notify/features/announcements/domain/repositories/announcement_repository.dart';
import 'package:campus_notify/features/announcements/presentation/pages/announcement_page.dart';
import 'package:campus_notify/features/announcements/presentation/providers/announcements_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAnnouncementRepo implements AnnouncementRepository {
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
    return (items: const <Announcement>[], failure: null);
  }
}

void main() {
  testWidgets('AnnouncementPage menampilkan detail pengumuman via DI override',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          announcementRepositoryProvider
              .overrideWithValue(_FakeAnnouncementRepo()),
        ],
        child: const MaterialApp(
          home: AnnouncementPage(id: '3'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Pengumuman #3'), findsNWidgets(2));
    expect(find.text('Detail pengumuman dari fake repository.'), findsOneWidget);
  });
}
