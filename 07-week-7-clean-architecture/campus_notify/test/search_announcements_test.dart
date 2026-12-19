import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/features/announcements/domain/entities/announcement.dart';
import 'package:campus_notify/features/announcements/domain/repositories/announcement_repository.dart';
import 'package:campus_notify/features/announcements/domain/usecases/search_announcements.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeRepo implements AnnouncementRepository {
  _FakeRepo({this.items = const [], this.fail = false});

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
    Announcement(
      id: '3',
      title: 'Jadwal Kuliah Berubah',
      body: 'Pindah ke Ruang A2.',
      publishedAt: DateTime(2026, 11, 12),
      category: 'Perkuliahan',
    ),
  ];

  group('SearchAnnouncements use case', () {
    test('filter abaikan huruf besar/kecil pada judul', () async {
      final result = await SearchAnnouncements(_FakeRepo(items: sample))
          .call('BEASISWA');

      expect(result.failure, isNull);
      expect(result.items, hasLength(1));
      expect(result.items.first.id, '102');
    });

    test('filter cocok dengan kategori dan mengurutkan terbaru', () {
      final filtered = SearchAnnouncements.filter(sample, 'jadwal');

      expect(filtered, hasLength(2));
      expect(filtered.first.id, '3');
      expect(filtered.last.id, '101');
    });

    test('query tak cocok mengembalikan list kosong', () async {
      final result = await SearchAnnouncements(_FakeRepo(items: sample))
          .call('zzz-tak-ada');

      expect(result.failure, isNull);
      expect(result.items, isEmpty);
    });

    test('meneruskan NetworkFailure ketika repository gagal', () async {
      final result = await SearchAnnouncements(_FakeRepo(fail: true))
          .call('ujian');

      expect(result.failure, isA<NetworkFailure>());
      expect(result.items, isEmpty);
    });
  });
}
