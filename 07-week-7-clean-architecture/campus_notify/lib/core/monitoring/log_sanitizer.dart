/// Utilitas murni Dart untuk menyamarkan data sensitif dari log, pesan error,
/// dan parameter telemetry sebelum dikirim ke Crashlytics, Analytics, atau AI.
class LogSanitizer {
  const LogSanitizer._();

  static final RegExp _jwtPattern = RegExp(
    r'\beyJ[A-Za-z0-9_-]+\.eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\b',
  );
  static final RegExp _bearerPattern = RegExp(
    r'Bearer\s+[A-Za-z0-9\-._~+/]+=*',
    caseSensitive: false,
  );
  static final RegExp _secretFieldPattern = RegExp(
    r'\b(api_?key|access_?token|refresh_?token|fcm_?token|token|password|secret|authorization)\s*[:=]\s*([^\s,;]+)',
    caseSensitive: false,
  );
  static final RegExp _emailPattern = RegExp(
    r'\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b',
  );
  static final RegExp _nikPattern = RegExp(r'\b\d{16}\b');
  static final RegExp _phonePattern = RegExp(r'(\+62|08)\d{8,12}');
  static final RegExp _privateUrlPattern = RegExp(
    r'https?://(localhost|127\.0\.0\.1|10\.\d+\.\d+\.\d+|192\.168\.\d+\.\d+)(:\d+)?[^\s]*',
    caseSensitive: false,
  );
  static final RegExp _queryUrlPattern = RegExp(r'https?://[^\s?#]+\?[^\s]+');

  static const Set<String> _blockedParamKeys = {
    'email',
    'token',
    'access_token',
    'refresh_token',
    'fcm_token',
    'password',
    'secret',
    'api_key',
    'apikey',
    'authorization',
    'user_id',
    'userid',
    'nik',
    'phone',
    'telepon',
    'body',
    'question',
    'payload',
    'url',
  };

  /// Menyamarkan kredensial, PII, token, dan URL privat dari teks log.
  static String sanitize(String input) {
    return input
        .replaceAll(_jwtPattern, '[JWT_DISENSOR]')
        .replaceAll(_bearerPattern, 'Bearer [TOKEN_DISENSOR]')
        .replaceAllMapped(
          _secretFieldPattern,
          (match) => '${match.group(1)}=[RAHASIA_DISENSOR]',
        )
        .replaceAll(_emailPattern, '[EMAIL_DISENSOR]')
        .replaceAll(_nikPattern, '[NIK_DISENSOR]')
        .replaceAll(_phonePattern, '[TELEPON_DISENSOR]')
        .replaceAll(_privateUrlPattern, '[URL_PRIVAT_DISENSOR]')
        .replaceAll(_queryUrlPattern, '[URL_BERPARAMETER_DISENSOR]');
  }

  /// Menyaring parameter Analytics agar hanya memuat tipe valid (`String` / `num`)
  /// dan bebas dari key sensitif maupun PII.
  static Map<String, Object> sanitizeParameters(Map<String, Object?> raw) {
    final sanitized = <String, Object>{};
    for (final entry in raw.entries) {
      final normalizedKey = entry.key.trim().toLowerCase();
      if (normalizedKey.isEmpty || _blockedParamKeys.contains(normalizedKey)) {
        continue;
      }

      final value = entry.value;
      if (value == null) continue;

      if (value is num) {
        sanitized[entry.key] = value;
      } else if (value is bool) {
        sanitized[entry.key] = value ? 1 : 0;
      } else {
        final cleaned = sanitize(value.toString());
        sanitized[entry.key] = cleaned.length > 100
            ? cleaned.substring(0, 100)
            : cleaned;
      }
    }
    return sanitized;
  }
}
