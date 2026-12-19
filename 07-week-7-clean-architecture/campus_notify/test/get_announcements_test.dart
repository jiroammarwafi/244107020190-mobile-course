import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/core/format.dart';
import 'package:campus_notify/features/announcements/domain/entities/announcement.dart';
import 'package:campus_notify/features/announcements/domain/repositories/announcement_repository.dart';
import 'package:campus_notify/features/announcements/domain/usecases/get_announcements.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAnnouncementRepository implements AnnouncementRepository {
  FakeAnnouncementRepository({this.items = const [], this.fail = false});

  final List<Announcement> items;
  final bool fail;

  @override
  Future<({List<Announcement> items, Failure? failure})> fetchAnnouncements({
    bool forceRefresh = false,
  }) async {
    if (fail) {
      return (
        items: const <Announcement>[],
        failure: const NetworkFailure('Server offline (simulasi)'),
      );
    }
    return (items: items, failure: null);
  }

  @override
  Future<({Announcement? item, Failure? failure})> fetchAnnouncementById(
    String id,
  ) {
    throw UnimplementedError();
  }
}

void main() {
  group('GetAnnouncements use case', () {
    test('meneruskan daftar dan mengurutkan dari yang terbaru', () async {
      final repo = FakeAnnouncementRepository(
        items: [
          Announcement(
            id: '1',
            title: 'Lama',
            body: 'Isi lama',
            publishedAt: DateTime(2026, 11, 1),
          ),
          Announcement(
            id: '2',
            title: 'Baru',
            body: 'Isi baru',
            publishedAt: DateTime(2026, 11, 12),
          ),
        ],
      );

      final result = await GetAnnouncements(repo).call();

      expect(result.failure, isNull);
      expect(result.items.length, 2);
      expect(result.items.first.title, 'Baru');
    });

    test('meneruskan NetworkFailure tanpa melempar exception', () async {
      final repo = FakeAnnouncementRepository(fail: true);

      final result = await GetAnnouncements(repo).call();

      expect(result.failure, isA<NetworkFailure>());
      expect(result.items, isEmpty);
    });
  });

  group('Core format & route helpers', () {
    test('formatAnnouncementDate memformat tanggal dengan benar', () {
      expect(formatAnnouncementDate(DateTime(2026, 11, 5)), '05 Nov 2026');
    });

    test('routeFromMessage mem-parsing route dan fallback id', () {
      expect(routeFromMessage({}), '/');
      expect(routeFromMessage({'route': 'pengumuman/3'}), '/pengumuman/3');
      expect(routeFromMessage({'id': '9'}), '/pengumuman/9');
    });
  });
}
