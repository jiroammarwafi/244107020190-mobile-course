import 'package:dio/dio.dart';

import '../../../../core/failures.dart';
import '../../../../core/monitoring/log_sanitizer.dart';
import '../../../announcements/data/datasources/api_errors.dart';
import '../../domain/repositories/ai_repository.dart';
import '../datasources/ai_key_store.dart';

class AiRepositoryImpl implements AiRepository {
  AiRepositoryImpl({required this._keyStore, Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 20),
            ),
          );

  final AiKeyStore _keyStore;
  final Dio _dio;

  final Map<String, String> _responseCache = {};
  int _requestCount = 0;
  static const int maxRequestsPerSession = 20;

  static const String _endpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';

  static const String _systemPrompt =
      'Kamu adalah asisten kampus yang ramah untuk mahasiswa. '
      'Jawab dalam Bahasa Indonesia secara ringkas (maksimal 3 kalimat). '
      'Jangan pernah meminta atau menampilkan data pribadi sensitif.';

  @override
  Future<bool> hasApiKey() async {
    final key = await _keyStore.readApiKey();
    return key != null && key.isNotEmpty;
  }

  @override
  Future<Failure?> saveApiKey(String apiKey) async {
    try {
      await _keyStore.saveApiKey(apiKey);
      return null;
    } catch (e) {
      return LocalFailure(
        'Gagal menyimpan API key: ${LogSanitizer.sanitize(e.toString())}',
      );
    }
  }

  @override
  Future<Failure?> clearApiKey() async {
    try {
      await _keyStore.clearApiKey();
      return null;
    } catch (e) {
      return LocalFailure(
        'Gagal menghapus API key: ${LogSanitizer.sanitize(e.toString())}',
      );
    }
  }

  @override
  Future<({String? reply, Failure? failure})> ask({
    required String question,
    String? contextSummary,
  }) async {
    final cacheKey = '${question.toLowerCase()}::${contextSummary ?? ''}';
    final cached = _responseCache[cacheKey];
    if (cached != null) {
      return (reply: cached, failure: null);
    }

    if (_requestCount >= maxRequestsPerSession) {
      return (
        reply: null,
        failure: const NetworkFailure(
          'Batas penggunaan asisten AI sesi ini tercapai. Gunakan mode offline atau coba lagi nanti.',
        ),
      );
    }

    final apiKey = await _keyStore.readApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      return (
        reply: null,
        failure: const AuthFailure(
          'API key AI belum diatur. Mengaktifkan mode fallback lokal.',
        ),
      );
    }

    try {
      _requestCount++;
      final promptText = contextSummary != null && contextSummary.isNotEmpty
          ? 'Konteks pengumuman kampus:\n$contextSummary\n\nPertanyaan: $question'
          : question;

      final response = await _dio.post<Map<String, dynamic>>(
        _endpoint,
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': apiKey,
          },
        ),
        data: {
          'system_instruction': {
            'parts': [
              {'text': _systemPrompt},
            ],
          },
          'contents': [
            {
              'parts': [
                {'text': promptText},
              ],
            },
          ],
        },
      );

      final candidates = response.data?['candidates'] as List<dynamic>?;
      final first = candidates?.isNotEmpty == true ? candidates!.first : null;
      final content = first is Map ? first['content'] as Map? : null;
      final parts = content?['parts'] as List<dynamic>?;
      final text = parts?.isNotEmpty == true && parts!.first is Map
          ? (parts.first as Map)['text']?.toString().trim()
          : null;

      if (text == null || text.isEmpty) {
        return (
          reply: null,
          failure: const NetworkFailure('Respons AI kosong atau tidak valid.'),
        );
      }

      _responseCache[cacheKey] = text;
      return (reply: text, failure: null);
    } on DioException catch (e) {
      return (reply: null, failure: mapDioErrorToFailure(e));
    } catch (e) {
      return (
        reply: null,
        failure: UnexpectedFailure(
          'Terjadi kesalahan layanan AI: ${LogSanitizer.sanitize(e.toString())}',
        ),
      );
    }
  }
}
