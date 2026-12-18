import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../announcements/domain/entities/announcement.dart';
import '../../../announcements/domain/usecases/search_announcements.dart';
import '../../../announcements/presentation/providers/announcements_providers.dart';
import '../../data/datasources/ai_key_store.dart';
import '../../data/repositories/ai_repository_impl.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/repositories/ai_repository.dart';
import '../../domain/usecases/ask_campus_assistant.dart';

final aiKeyStoreProvider = Provider<AiKeyStore>((ref) => AiKeyStore());

final aiRepositoryProvider = Provider<AiRepository>((ref) {
  return AiRepositoryImpl(keyStore: ref.watch(aiKeyStoreProvider));
});

final askCampusAssistantProvider = Provider<AskCampusAssistant>((ref) {
  return AskCampusAssistant(ref.watch(aiRepositoryProvider));
});

class AiChatState {
  const AiChatState({
    required this.messages,
    this.isLoading = false,
    this.hasApiKey = false,
    this.notice,
  });

  final List<ChatMessage> messages;
  final bool isLoading;
  final bool hasApiKey;
  final String? notice;

  AiChatState copyWith({
    List<ChatMessage>? messages,
    bool? isLoading,
    bool? hasApiKey,
    String? notice,
    bool clearNotice = false,
  }) {
    return AiChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      hasApiKey: hasApiKey ?? this.hasApiKey,
      notice: clearNotice ? null : (notice ?? this.notice),
    );
  }
}

class AiChatNotifier extends Notifier<AiChatState> {
  @override
  AiChatState build() {
    _checkApiKey();
    return AiChatState(
      messages: [
        ChatMessage(
          id: 'welcome',
          text: 'Halo! Saya Asisten AI Kampus. Tanyakan tentang jadwal UTS, beasiswa, atau pengumuman terbaru.',
          isUser: false,
          timestamp: DateTime.now(),
        ),
      ],
    );
  }

  Future<void> _checkApiKey() async {
    final exists = await ref.read(aiRepositoryProvider).hasApiKey();
    state = state.copyWith(hasApiKey: exists);
  }

  Future<void> saveApiKey(String key) async {
    final failure = await ref.read(aiRepositoryProvider).saveApiKey(key);
    if (failure != null) {
      state = state.copyWith(notice: failure.message);
      return;
    }
    state = state.copyWith(
      hasApiKey: true,
      notice: 'API key disimpan aman di Secure Storage.',
    );
  }

  Future<void> clearApiKey() async {
    await ref.read(aiRepositoryProvider).clearApiKey();
    state = state.copyWith(
      hasApiKey: false,
      notice: 'API key dihapus. Mode fallback lokal aktif.',
    );
  }

  Future<void> sendMessage(String rawQuestion) async {
    final trimmed = rawQuestion.trim();
    if (trimmed.isEmpty || state.isLoading) return;

    final userMsg = ChatMessage(
      id: 'u-${DateTime.now().microsecondsSinceEpoch}',
      text: trimmed,
      isUser: true,
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isLoading: true,
      clearNotice: true,
    );

    final announcements = await ref
        .read(announcementsProvider.future)
        .catchError((_) => const <Announcement>[]);
    final contextSummary = announcements
        .map((a) => '- [${a.category}] ${a.title}: ${a.body}')
        .join('\n');

    final result = await ref
        .read(askCampusAssistantProvider)
        .call(question: trimmed, contextSummary: contextSummary);

    if (result.failure == null && result.reply != null) {
      final aiMsg = ChatMessage(
        id: 'a-${DateTime.now().microsecondsSinceEpoch}',
        text: result.reply!,
        isUser: false,
        timestamp: DateTime.now(),
      );
      state = state.copyWith(
        messages: [...state.messages, aiMsg],
        isLoading: false,
        notice: result.usedSanitization
            ? 'Data sensitif otomatis disensor sebelum dikirim ke AI.'
            : null,
      );
      return;
    }

    // Fallback offline/lokal jika API key belum diisi atau layanan AI gagal.
    final fallbackReply = _buildLocalFallback(trimmed, announcements);
    final fallbackMsg = ChatMessage(
      id: 'f-${DateTime.now().microsecondsSinceEpoch}',
      text: fallbackReply,
      isUser: false,
      timestamp: DateTime.now(),
      isFallback: true,
    );

    state = state.copyWith(
      messages: [...state.messages, fallbackMsg],
      isLoading: false,
      notice: result.failure?.message ?? 'Menggunakan respons fallback lokal.',
    );
  }

  String _buildLocalFallback(String query, List<Announcement> items) {
    final keywords = query
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.length >= 3)
        .toList();

    final matches = <Announcement>[];
    for (final kw in keywords) {
      for (final item in SearchAnnouncements.filter(items, kw)) {
        if (!matches.any((m) => m.id == item.id)) {
          matches.add(item);
        }
      }
    }

    if (matches.isEmpty) {
      return '[Mode Fallback Lokal] Layanan AI belum terhubung. '
          'Saya tidak menemukan pengumuman lokal yang cocok; silakan cek daftar pengumuman di Beranda atau atur API Key Gemini di ikon kunci.';
    }

    final summary = matches
        .take(2)
        .map((m) => '• ${m.title}: ${m.body}')
        .join('\n');
    return '[Mode Fallback Lokal] Berdasarkan data pengumuman tersimpan:\n$summary';
  }
}

final aiChatProvider = NotifierProvider<AiChatNotifier, AiChatState>(
  AiChatNotifier.new,
);
