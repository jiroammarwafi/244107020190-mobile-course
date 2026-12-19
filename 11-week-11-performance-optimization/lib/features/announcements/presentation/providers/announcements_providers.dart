import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/datasources/api_client.dart';
import '../../data/repositories/announcement_repository_impl.dart';
import '../../domain/entities/announcement.dart';
import '../../domain/repositories/announcement_repository.dart';
import '../../domain/usecases/get_announcements.dart';
import '../../domain/usecases/search_announcements.dart';

final dioProvider = Provider<Dio>((ref) {
  return buildApiClient(
    ref.watch(tokenStoreProvider),
    ref.watch(authRepositoryProvider),
  );
});

final announcementRepositoryProvider = Provider<AnnouncementRepository>((ref) {
  return AnnouncementRepositoryImpl(dio: ref.watch(dioProvider));
});

final getAnnouncementsProvider = Provider<GetAnnouncements>((ref) {
  return GetAnnouncements(ref.watch(announcementRepositoryProvider));
});

final searchAnnouncementsProvider = Provider<SearchAnnouncements>((ref) {
  return SearchAnnouncements(ref.watch(announcementRepositoryProvider));
});

class AnnouncementQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) => state = query;

  void clear() => state = '';
}

final announcementQueryProvider =
    NotifierProvider<AnnouncementQueryNotifier, String>(
      AnnouncementQueryNotifier.new,
    );

final announcementsProvider = FutureProvider<List<Announcement>>((ref) async {
  final result = await ref.watch(getAnnouncementsProvider).call();
  if (result.failure != null) {
    throw Exception(result.failure!.message);
  }
  return result.items;
});

final filteredAnnouncementsProvider = Provider<AsyncValue<List<Announcement>>>((
  ref,
) {
  final baseState = ref.watch(announcementsProvider);
  final query = ref.watch(announcementQueryProvider);
  return baseState.whenData(
    (items) => SearchAnnouncements.filter(items, query),
  );
});

final announcementByIdProvider = FutureProvider.family<Announcement, String>((
  ref,
  id,
) async {
  final result = await ref
      .watch(announcementRepositoryProvider)
      .fetchAnnouncementById(id);
  if (result.failure != null || result.item == null) {
    throw Exception(result.failure?.message ?? 'Pengumuman tidak ditemukan');
  }
  return result.item!;
});
