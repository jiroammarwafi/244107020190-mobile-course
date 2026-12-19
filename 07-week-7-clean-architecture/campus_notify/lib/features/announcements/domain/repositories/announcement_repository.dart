import '../../../../core/failures.dart';
import '../entities/announcement.dart';

/// Kontrak repository pengumuman di layer domain.
abstract class AnnouncementRepository {
  Future<({List<Announcement> items, Failure? failure})> fetchAnnouncements({
    bool forceRefresh = false,
  });

  Future<({Announcement? item, Failure? failure})> fetchAnnouncementById(
    String id,
  );
}
