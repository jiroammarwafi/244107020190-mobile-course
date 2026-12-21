import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Penyimpanan terenkripsi untuk API Key AI (tidak pernah di-hardcode atau di-log).
class AiKeyStore {
  AiKeyStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(resetOnError: true),
          );

  final FlutterSecureStorage _storage;
  static const _apiKeyName = 'ai_api_key';

  Future<String?> readApiKey() => _storage.read(key: _apiKeyName);

  Future<void> saveApiKey(String key) =>
      _storage.write(key: _apiKeyName, value: key.trim());

  Future<void> clearApiKey() => _storage.delete(key: _apiKeyName);
}
