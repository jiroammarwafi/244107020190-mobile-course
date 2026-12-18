import '../../../../core/failures.dart';
import '../entities/announcement.dart';
import '../repositories/announcement_repository.dart';

/// Use case pencarian pengumuman berdasarkan judul atau kategori (murni Dart).
class SearchAnnouncements {
  const SearchAnnouncements(this._repository);

  final AnnouncementRepository _repository;

  /// Mengambil pengumuman dari repository lalu memfilter secara case-insensitive.
  Future<({List<Announcement> items, Failure? failure})> call(
    String query,
  ) async {
    final result = await _repository.fetchAnnouncements();
    if (result.failure != null) {
      return (items: const <Announcement>[], failure: result.failure);
    }

    return (items: filter(result.items, query), failure: null);
  }

  /// Fungsi filter murni agar dapat diuji langsung tanpa I/O atau async.
  static List<Announcement> filter(List<Announcement> items, String query) {
    final normalized = query.trim().toLowerCase();
    final filtered = normalized.isEmpty
        ? List<Announcement>.from(items)
        : items.where((item) {
            return item.title.toLowerCase().contains(normalized) ||
                item.category.toLowerCase().contains(normalized);
          }).toList();

    filtered.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
    return filtered;
  }
}
