import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../routes.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../notifications/presentation/providers/push_providers.dart';
import '../../domain/entities/announcement.dart';
import '../providers/announcements_providers.dart';

const String _announcementTopic = 'pengumuman-kampus';

/// Beranda yang dioptimasi: memakai CustomScrollView + SliverList.separated
/// untuk lazy loading serta memecah widget agar rebuild terisolasi.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus Notify - Beranda'),
        actions: [
          IconButton(
            key: const Key('home-logout-button'),
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () => ref.read(authStateProvider.notifier).logout(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref
              .read(announcementRepositoryProvider)
              .fetchAnnouncements(forceRefresh: true);
          ref.invalidate(announcementsProvider);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    RepaintBoundary(child: _StatusHeaderCard()),
                    SizedBox(height: 8),
                    _TopicSubscriptionTile(),
                    SizedBox(height: 4),
                    _AiAssistantEntryButton(),
                    Divider(),
                    SizedBox(height: 8),
                    Text(
                      'Daftar Pengumuman Terbaru:',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    _AnnouncementSearchBar(),
                    SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            const _AnnouncementsSliverBody(),
            const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
          ],
        ),
      ),
    );
  }
}

class _StatusHeaderCard extends ConsumerWidget {
  const _StatusHeaderCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokenPreview = ref.watch(fcmTokenPreviewProvider);
    final rawToken = ref.watch(rawFcmTokenProvider);

    return Card(
      color: Colors.blue.shade800,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Status: Terotentikasi & Siap Menerima Notifikasi',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Kelola notifikasi topik kampus dan pantau pengumuman terbaru.',
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  const Icon(Icons.key, color: Colors.white70, size: 16),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Token: $tokenPreview',
                      style: const TextStyle(
                        color: Colors.white,
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ),
                  if (rawToken != null)
                    IconButton(
                      icon: const Icon(
                        Icons.copy,
                        color: Colors.white,
                        size: 16,
                      ),
                      tooltip: 'Salin Token',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: rawToken));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('FCM Token disalin ke clipboard!'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopicSubscriptionTile extends ConsumerStatefulWidget {
  const _TopicSubscriptionTile();

  @override
  ConsumerState<_TopicSubscriptionTile> createState() =>
      _TopicSubscriptionTileState();
}

class _TopicSubscriptionTileState
    extends ConsumerState<_TopicSubscriptionTile> {
  bool _subscribed = true;
  bool _updatingTopic = false;

  Future<void> _toggleTopic(bool value) async {
    setState(() => _updatingTopic = true);
    final pushRepo = ref.read(pushRepositoryProvider);
    final failure = value
        ? await pushRepo.subscribeTopic(_announcementTopic)
        : await pushRepo.unsubscribeTopic(_announcementTopic);

    if (!mounted) return;
    setState(() {
      _updatingTopic = false;
      if (failure == null) _subscribed = value;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          failure != null
              ? failure.message
              : value
              ? 'Berlangganan topik "$_announcementTopic"'
              : 'Berhenti berlangganan topik "$_announcementTopic"',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: const Text('Notifikasi Broadcast Kampus'),
      subtitle: const Text('Topik: $_announcementTopic'),
      value: _subscribed,
      onChanged: _updatingTopic ? null : _toggleTopic,
    );
  }
}

class _AiAssistantEntryButton extends StatelessWidget {
  const _AiAssistantEntryButton();

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      key: const Key('home-ai-button'),
      icon: const Icon(Icons.smart_toy_outlined),
      label: const Text('Tanya Asisten AI Kampus'),
      onPressed: () => context.go(AppRoutes.aiChat),
    );
  }
}

class _AnnouncementSearchBar extends ConsumerStatefulWidget {
  const _AnnouncementSearchBar();

  @override
  ConsumerState<_AnnouncementSearchBar> createState() =>
      _AnnouncementSearchBarState();
}

class _AnnouncementSearchBarState
    extends ConsumerState<_AnnouncementSearchBar> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(announcementQueryProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final hasQuery = ref.watch(
      announcementQueryProvider.select((q) => q.isNotEmpty),
    );

    return TextField(
      key: const Key('home-search-field'),
      controller: _searchController,
      decoration: InputDecoration(
        hintText: 'Cari judul atau kategori pengumuman...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: hasQuery
            ? IconButton(
                icon: const Icon(Icons.clear),
                tooltip: 'Hapus pencarian',
                onPressed: _clearSearch,
              )
            : null,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      onChanged: (value) =>
          ref.read(announcementQueryProvider.notifier).setQuery(value),
    );
  }
}

class _AnnouncementsSliverBody extends ConsumerWidget {
  const _AnnouncementsSliverBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final announcementsState = ref.watch(filteredAnnouncementsProvider);
    final query = ref.watch(announcementQueryProvider);

    return announcementsState.when(
      loading: () => const SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: CircularProgressIndicator(),
          ),
        ),
      ),
      error: (e, _) => SliverToBoxAdapter(
        child: Column(
          children: [
            Text('Gagal memuat: $e'),
            TextButton(
              onPressed: () => ref.invalidate(announcementsProvider),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
      data: (items) {
        if (items.isEmpty) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 24.0,
              ),
              child: Center(
                child: Text(
                  query.trim().isEmpty
                      ? 'Belum ada pengumuman kampus saat ini.'
                      : 'Tidak ada pengumuman yang cocok dengan "${query.trim()}".',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }

        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.separated(
            itemCount: items.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) =>
                _AnnouncementTile(item: items[index]),
          ),
        );
      },
    );
  }
}

class _AnnouncementTile extends StatelessWidget {
  const _AnnouncementTile({required this.item});

  final Announcement item;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.campaign, color: Colors.blue),
      title: Text(item.title),
      subtitle: Text(
        '${item.category} • ${formatAnnouncementDate(item.publishedAt)}',
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.go(AppRoutes.announcement(item.id)),
    );
  }
}
