import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../routes.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../notifications/presentation/providers/push_providers.dart';
import '../providers/announcements_providers.dart';

const String _announcementTopic = 'pengumuman-kampus';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _searchController = TextEditingController();
  bool _subscribed = true;
  bool _updatingTopic = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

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
    final tokenPreview = ref.watch(fcmTokenPreviewProvider);
    final rawToken = ref.watch(rawFcmTokenProvider);
    final query = ref.watch(announcementQueryProvider);
    final announcementsState = ref.watch(filteredAnnouncementsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus Notify - Beranda'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () => ref.read(authStateProvider.notifier).logout(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Card(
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
                  Text(
                    _subscribed
                        ? 'Perangkat berlangganan topik "$_announcementTopic".'
                        : 'Langganan topik "$_announcementTopic" dinonaktifkan.',
                    style: const TextStyle(color: Colors.white70),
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
                                  content: Text(
                                    'FCM Token disalin ke clipboard!',
                                  ),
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
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            title: const Text('Notifikasi Broadcast Kampus'),
            subtitle: const Text('Topik: $_announcementTopic'),
            value: _subscribed,
            onChanged: _updatingTopic ? null : _toggleTopic,
          ),
          const SizedBox(height: 4),
          OutlinedButton.icon(
            icon: const Icon(Icons.smart_toy_outlined),
            label: const Text('Tanya Asisten AI Kampus'),
            onPressed: () => context.go(AppRoutes.aiChat),
          ),
          const Divider(),
          const SizedBox(height: 8),
          const Text(
            'Daftar Pengumuman Terbaru:',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Cari judul atau kategori pengumuman...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      tooltip: 'Hapus pencarian',
                      onPressed: () {
                        _searchController.clear();
                        ref.read(announcementQueryProvider.notifier).clear();
                      },
                    )
                  : null,
              border: const OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (value) =>
                ref.read(announcementQueryProvider.notifier).setQuery(value),
          ),
          const SizedBox(height: 12),
          announcementsState.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (e, _) => Column(
              children: [
                Text('Gagal memuat: $e'),
                TextButton(
                  onPressed: () => ref.invalidate(announcementsProvider),
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
            data: (items) => items.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24.0),
                    child: Center(
                      child: Text(
                        query.trim().isEmpty
                            ? 'Belum ada pengumuman kampus saat ini.'
                            : 'Tidak ada pengumuman yang cocok dengan "${query.trim()}".',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        if (i > 0) const Divider(),
                        ListTile(
                          leading: const Icon(
                            Icons.campaign,
                            color: Colors.blue,
                          ),
                          title: Text(items[i].title),
                          subtitle: Text(
                            '${items[i].category} • ${formatAnnouncementDate(items[i].publishedAt)}',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () =>
                              context.go(AppRoutes.announcement(items[i].id)),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
