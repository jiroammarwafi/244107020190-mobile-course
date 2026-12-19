import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/features/ai_assistant/domain/repositories/ai_repository.dart';
import 'package:campus_notify/features/ai_assistant/domain/usecases/ask_campus_assistant.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAiRepository implements AiRepository {
  _FakeAiRepository({
    this.reply = 'UTS dimulai pekan depan.',
    this.fail = false,
  });

  final String reply;
  final bool fail;
  String? lastQuestion;

  @override
  Future<({String? reply, Failure? failure})> ask({
    required String question,
    String? contextSummary,
  }) async {
    lastQuestion = question;
    if (fail) {
      return (
        reply: null,
        failure: const NetworkFailure('Layanan AI sedang sibuk (simulasi).'),
      );
    }
    return (reply: reply, failure: null);
  }

  @override
  Future<Failure?> clearApiKey() async => null;

  @override
  Future<bool> hasApiKey() async => !fail;

  @override
  Future<Failure?> saveApiKey(String apiKey) async => null;
}

void main() {
  group('AskCampusAssistant use case', () {
    test('menolak pertanyaan kosong sebelum memanggil repository', () async {
      final repo = _FakeAiRepository();
      final result = await AskCampusAssistant(repo).call(question: '   ');

      expect(result.failure, isA<UnexpectedFailure>());
      expect(result.reply, isNull);
      expect(repo.lastQuestion, isNull);
    });

    test('menyensor NIK dan nomor telepon sebelum dikirim ke AI API', () async {
      final repo = _FakeAiRepository();
      final result = await AskCampusAssistant(repo).call(
        question:
            'NIM saya 3507123456789012 dan nomor 081234567890, kapan UTS?',
      );

      expect(result.failure, isNull);
      expect(result.usedSanitization, isTrue);
      expect(repo.lastQuestion, contains('[NIK_DISENSOR]'));
      expect(repo.lastQuestion, contains('[TELEPON_DISENSOR]'));
      expect(repo.lastQuestion, isNot(contains('3507123456789012')));
    });

    test('meneruskan jawaban AI saat berhasil', () async {
      final repo = _FakeAiRepository(reply: 'Kelas pindah ke Ruang A2.');
      final result = await AskCampusAssistant(repo)
          .call(question: 'Kelas Mobile di mana?');

      expect(result.failure, isNull);
      expect(result.reply, 'Kelas pindah ke Ruang A2.');
      expect(result.usedSanitization, isFalse);
    });

    test('meneruskan NetworkFailure ketika layanan AI gagal', () async {
      final repo = _FakeAiRepository(fail: true);
      final result = await AskCampusAssistant(repo)
          .call(question: 'Kapan pengumuman beasiswa?');

      expect(result.failure, isA<NetworkFailure>());
      expect(result.reply, isNull);
    });
  });
}
