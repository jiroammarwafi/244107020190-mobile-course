import 'package:dio/dio.dart';

import '../../../../core/failures.dart';
import '../../domain/entities/announcement.dart';
import '../../domain/repositories/announcement_repository.dart';
import '../datasources/api_errors.dart';
import '../models/announcement_model.dart';

class AnnouncementRepositoryImpl implements AnnouncementRepository {
  AnnouncementRepositoryImpl({required Dio dio}) : _dio = dio;

  // Disiapkan untuk integrasi API kampus nyata (saat ini memakai fallback data lokal).
  // ignore: unused_field
  final Dio _dio;

  static final List<Map<String, Object?>> _mockPayload = [
    {
      'id': '101',
      'title': 'Jadwal Ujian Tengah Semester',
      'body':
          'Pelaksanaan UTS semester ganjil dimulai pekan depan. Cek ruang ujian di SIAKAD.',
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

  @override
  Future<({List<Announcement> items, Failure? failure})>
      fetchAnnouncements() async {
    try {
      await Future.delayed(const Duration(milliseconds: 200));
      final items = _mockPayload
          .map((row) => AnnouncementModel.fromMap(row).toEntity())
          .toList();
      return (items: items, failure: null);
    } on DioException catch (e) {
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
