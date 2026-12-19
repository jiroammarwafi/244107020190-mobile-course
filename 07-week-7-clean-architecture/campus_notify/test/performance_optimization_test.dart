import 'package:campus_notify/features/announcements/data/repositories/announcement_repository_impl.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AnnouncementRepositoryImpl TTL Cache', () {
    test('menggunakan cache saat dipanggil ulang sebelum TTL habis', () async {
      var currentTime = DateTime(2026, 12, 19, 10, 0, 0);
      final repo = AnnouncementRepositoryImpl(
        dio: Dio(),
        cacheTtl: const Duration(minutes: 5),
        now: () => currentTime,
      );

      final first = await repo.fetchAnnouncements();
      expect(first.failure, isNull);
      expect(first.items, hasLength(3));
      expect(repo.fetchFromSourceCount, 1);
      expect(repo.cacheHitCount, 0);

      // 2 menit kemudian -> harus cache hit (tidak fetch ulang)
      currentTime = currentTime.add(const Duration(minutes: 2));
      final second = await repo.fetchAnnouncements();
      expect(second.items, hasLength(3));
      expect(repo.fetchFromSourceCount, 1);
      expect(repo.cacheHitCount, 1);
    });

    test(
      'melakukan fetch ulang setelah TTL kedaluwarsa atau forceRefresh',
      () async {
        var currentTime = DateTime(2026, 12, 19, 10, 0, 0);
        final repo = AnnouncementRepositoryImpl(
          dio: Dio(),
          cacheTtl: const Duration(minutes: 5),
          now: () => currentTime,
        );

        await repo.fetchAnnouncements();
        expect(repo.fetchFromSourceCount, 1);

        // Lewat TTL 6 menit -> fetch ulang
        currentTime = currentTime.add(const Duration(minutes: 6));
        await repo.fetchAnnouncements();
        expect(repo.fetchFromSourceCount, 2);

        // Force refresh sebelum TTL habis -> tetap fetch ulang
        await repo.fetchAnnouncements(forceRefresh: true);
        expect(repo.fetchFromSourceCount, 3);
      },
    );
  });
}
