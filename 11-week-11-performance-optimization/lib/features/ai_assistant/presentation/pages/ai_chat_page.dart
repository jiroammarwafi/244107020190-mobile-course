import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../routes.dart';
import '../../domain/entities/chat_message.dart';
import '../providers/ai_providers.dart';

class AiChatPage extends ConsumerStatefulWidget {
  const AiChatPage({super.key});

  @override
  ConsumerState<AiChatPage> createState() => _AiChatPageState();
}

class _AiChatPageState extends ConsumerState<AiChatPage> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final text = preset ?? _inputController.text;
    if (text.trim().isEmpty) return;
    if (preset == null) _inputController.clear();
    await ref.read(aiChatProvider.notifier).sendMessage(text);
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _showApiKeyDialog() async {
    final keyController = TextEditingController();
    final hasKey = ref.read(aiChatProvider).hasApiKey;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pengaturan Gemini API Key'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hasKey
                  ? 'Status: API key tersimpan terenkripsi di Secure Storage.'
                  : 'Status: Belum ada API key (menggunakan mode fallback lokal).',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: keyController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Masukkan Gemini API Key',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          if (hasKey)
            TextButton(
              onPressed: () {
                ref.read(aiChatProvider.notifier).clearApiKey();
                Navigator.of(ctx).pop();
              },
              child: const Text('Hapus Key'),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final value = keyController.text.trim();
              if (value.isNotEmpty) {
                ref.read(aiChatProvider.notifier).saveApiKey(value);
              }
              Navigator.of(ctx).pop();
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    keyController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasApiKey = ref.watch(aiChatProvider.select((s) => s.hasApiKey));
    final notice = ref.watch(aiChatProvider.select((s) => s.notice));
    final isLoading = ref.watch(aiChatProvider.select((s) => s.isLoading));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Asisten AI Kampus'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.home);
            }
          },
        ),
        actions: [
          IconButton(
            icon: Icon(hasApiKey ? Icons.vpn_key : Icons.vpn_key_outlined),
            tooltip: 'Atur API Key AI',
            onPressed: _showApiKeyDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          if (notice != null)
            Container(
              width: double.infinity,
              color: Colors.amber.shade100,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(
                notice,
                style: const TextStyle(fontSize: 12, color: Colors.black87),
              ),
            ),
          _QuickPromptBar(isLoading: isLoading, onSelect: _send),
          Expanded(
            child: RepaintBoundary(
              child: _ChatMessageList(scrollController: _scrollController),
            ),
          ),
          if (isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: LinearProgressIndicator(),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      decoration: const InputDecoration(
                        hintText: 'Tanya asisten kampus...',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    icon: const Icon(Icons.send),
                    onPressed: isLoading ? null : () => _send(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickPromptBar extends StatelessWidget {
  const _QuickPromptBar({required this.isLoading, required this.onSelect});

  final bool isLoading;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            ActionChip(
              label: const Text('Jadwal UTS?'),
              onPressed: isLoading ? null : () => onSelect('Jadwal UTS?'),
            ),
            const SizedBox(width: 8),
            ActionChip(
              label: const Text('Info Beasiswa?'),
              onPressed: isLoading ? null : () => onSelect('Info Beasiswa?'),
            ),
            const SizedBox(width: 8),
            ActionChip(
              label: const Text('Kelas Mobile?'),
              onPressed: isLoading
                  ? null
                  : () => onSelect('Kelas Mobile pindah ke mana?'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatMessageList extends ConsumerWidget {
  const _ChatMessageList({required this.scrollController});

  final ScrollController scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messages = ref.watch(aiChatProvider.select((s) => s.messages));

    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.all(12),
      itemCount: messages.length,
      itemBuilder: (context, index) => _ChatBubble(message: messages[index]),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final align = message.isUser ? Alignment.centerRight : Alignment.centerLeft;
    final bgColor = message.isUser
        ? Colors.blue.shade700
        : message.isFallback
        ? Colors.orange.shade50
        : Colors.grey.shade200;
    final textColor = message.isUser ? Colors.white : Colors.black87;

    return Align(
      alignment: align,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        constraints: const BoxConstraints(maxWidth: 300),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: message.isFallback
              ? Border.all(color: Colors.orange.shade300)
              : null,
        ),
        child: Text(
          message.text,
          style: TextStyle(color: textColor, height: 1.4),
        ),
      ),
    );
  }
}
