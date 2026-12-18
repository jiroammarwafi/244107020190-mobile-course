import '../../../../core/failures.dart';
import '../entities/announcement.dart';
import '../repositories/announcement_repository.dart';

/// Use case untuk mengambil pengumuman dan mengurutkannya dari yang terbaru.
class GetAnnouncements {
  const GetAnnouncements(this._repository);

  final AnnouncementRepository _repository;

  Future<({List<Announcement> items, Failure? failure})> call() async {
    final result = await _repository.fetchAnnouncements();
    if (result.failure != null) {
      return (items: const <Announcement>[], failure: result.failure);
    }

    final sorted = List<Announcement>.from(result.items)
      ..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));

    return (items: sorted, failure: null);
  }
}
