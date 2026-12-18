import '../../../../core/failures.dart';

/// Kontrak repository layanan AI di layer domain (bebas package HTTP/Flutter).
abstract class AiRepository {
  Future<bool> hasApiKey();

  Future<Failure?> saveApiKey(String apiKey);

  Future<Failure?> clearApiKey();

  Future<({String? reply, Failure? failure})> ask({
    required String question,
    String? contextSummary,
  });
}
