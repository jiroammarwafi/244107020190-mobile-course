import '../../../../core/failures.dart';
import '../repositories/ai_repository.dart';

/// Use case untuk mengirim pertanyaan ke Asisten AI Kampus dengan sanitasi privasi
/// dan validasi input sebelum memanggil repository.
class AskCampusAssistant {
  const AskCampusAssistant(this._repository);

  final AiRepository _repository;

  Future<({String? reply, Failure? failure, bool usedSanitization})> call({
    required String question,
    String? contextSummary,
  }) async {
    final trimmed = question.trim();
    if (trimmed.isEmpty) {
      return (
        reply: null,
        failure: const UnexpectedFailure('Pertanyaan tidak boleh kosong.'),
        usedSanitization: false,
      );
    }

    final sanitized = sanitizeSensitiveData(trimmed);
    final wasSanitized = sanitized != trimmed;

    final result = await _repository.ask(
      question: sanitized,
      contextSummary: contextSummary,
    );

    return (
      reply: result.reply,
      failure: result.failure,
      usedSanitization: wasSanitized,
    );
  }

  /// Menyensor pola data sensitif (NIK 16 digit atau nomor telepon panjang)
  /// sebelum dikirim ke AI API eksternal.
  static String sanitizeSensitiveData(String input) {
    final nikPattern = RegExp(r'\b\d{16}\b');
    final phonePattern = RegExp(r'(\+62|08)\d{8,12}');
    return input
        .replaceAll(nikPattern, '[NIK_DISENSOR]')
        .replaceAll(phonePattern, '[TELEPON_DISENSOR]');
  }
}
