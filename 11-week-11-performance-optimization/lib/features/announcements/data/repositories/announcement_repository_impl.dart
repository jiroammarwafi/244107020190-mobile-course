import 'package:dio/dio.dart';

import '../../../../core/failures.dart';
import '../../domain/entities/announcement.dart';
import '../../domain/repositories/announcement_repository.dart';
import '../datasources/api_errors.dart';
import '../models/announcement_model.dart';

class AnnouncementRepositoryImpl implements AnnouncementRepository {
  AnnouncementRepositoryImpl({
    required this._dio,
    this._cacheTtl = const Duration(minutes: 5),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  // Disiapkan untuk integrasi API kampus nyata (saat ini memakai fallback data lokal).
  // ignore: unused_field
  final Dio _dio;
  final Duration _cacheTtl;
  final DateTime Function() _now;

  List<Announcement>? _cachedItems;
  DateTime? _cachedAt;
  int fetchFromSourceCount = 0;
  int cacheHitCount = 0;

  static final List<Map<String, Object?>> _mockPayload = [
    {
      'id': '101',
      'title': 'Jadwal Ujian Tengah Semester',
      'body': 'Pelaksanaan UTS semester ganjil dimulai pekan depan. Cek ruang ujian di SIAKAD.',
      'published_at': '2026-11-10T08:00:00.000Z',
      'category': 'Akademik',
    },
    {
      'id': '102',
      'title': 'Pengumuman Beasiswa Prestasi',
      'body':
          'Pendaftaran beasiswa prestasi akademik dibuka hingga akhir bulan.',
      'published_at': '2026-11-11T09:00:00.000Z',
      'category': 'Kemahasiswaan',
    },
    {
      'id': '3',
      'title': 'Jadwal Kuliah Berubah',
      'body': 'Kelas Pemrograman Mobile pindah ke Ruang A2 jam 13.00.',
      'published_at': '2026-11-12T06:00:00.000Z',
      'category': 'Perkuliahan',
    },
  ];

  bool get _hasFreshCache {
    if (_cachedItems == null || _cachedAt == null) return false;
    return _now().difference(_cachedAt!) < _cacheTtl;
  }

  void clearCache() {
    _cachedItems = null;
    _cachedAt = null;
  }

  @override
  Future<({List<Announcement> items, Failure? failure})> fetchAnnouncements({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _hasFreshCache) {
      cacheHitCount++;
      return (items: _cachedItems!, failure: null);
    }

    try {
      fetchFromSourceCount++;
      await Future.delayed(const Duration(milliseconds: 200));
      final items = _mockPayload
          .map((row) => AnnouncementModel.fromMap(row).toEntity())
          .toList();
      _cachedItems = items;
      _cachedAt = _now();
      return (items: items, failure: null);
    } on DioException catch (e) {
      // Stale-while-revalidate fallback: kembalikan cache lama jika tersedia.
      if (_cachedItems != null) {
        return (items: _cachedItems!, failure: null);
      }
      return (items: const <Announcement>[], failure: mapDioErrorToFailure(e));
    } catch (e) {
      return (
        items: const <Announcement>[],
        failure: UnexpectedFailure('Gagal memuat pengumuman: $e'),
      );
    }
  }

  @override
  Future<({Announcement? item, Failure? failure})> fetchAnnouncementById(
    String id,
  ) async {
    try {
      final result = await fetchAnnouncements();
      if (result.failure != null) {
        return (item: null, failure: result.failure);
      }

      for (final item in result.items) {
        if (item.id == id) {
          return (item: item, failure: null);
        }
      }

      return (
        item: Announcement(
          id: id,
          title: 'Pengumuman #$id',
          body:
              'Halaman ini dibuka langsung dari deep link payload FCM dengan ID #$id.',
          publishedAt: DateTime.now(),
          category: 'Notifikasi',
        ),
        failure: null,
      );
    } catch (e) {
      return (
        item: null,
        failure: UnexpectedFailure('Gagal memuat detail pengumuman: $e'),
      );
    }
  }
}
