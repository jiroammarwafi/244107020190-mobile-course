import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import '../../../auth/data/datasources/token_store.dart';
import '../../../auth/domain/repositories/auth_repository.dart';

const String defaultApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://example-campus-api.test',
);

/// Membuat [HttpClient] yang hanya mempercayai sertifikat CA ter-pin
/// dan selalu menolak sertifikat tidak dikenal.
HttpClient buildPinnedHttpClient(List<int> pinnedCaBytes) {
  if (pinnedCaBytes.isEmpty) {
    throw ArgumentError.value(
      pinnedCaBytes,
      'pinnedCaBytes',
      'Bytes sertifikat CA untuk pinning tidak boleh kosong.',
    );
  }
  final context = SecurityContext(withTrustedRoots: false)
    ..setTrustedCertificatesBytes(pinnedCaBytes);
  final client = HttpClient(context: context);
  client.badCertificateCallback = (_, _, _) => false;
  return client;
}

Dio buildApiClient(
  TokenStore store,
  AuthRepository auth, {
  String baseUrl = defaultApiBaseUrl,
  List<int>? pinnedCaBytes,
}) {
  final parsed = Uri.tryParse(baseUrl);
  if (parsed == null || parsed.scheme.toLowerCase() != 'https') {
    throw ArgumentError.value(
      baseUrl,
      'baseUrl',
      'Komunikasi API wajib menggunakan HTTPS.',
    );
  }

  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: const {'Accept-Encoding': 'gzip'},
    ),
  );

  if (pinnedCaBytes != null) {
    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () => buildPinnedHttpClient(pinnedCaBytes),
    );
  }

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final access = await store.readAccess();
        if (access != null) {
          options.headers['Authorization'] = 'Bearer $access';
        }
        handler.next(options);
      },
      onError: (e, handler) async {
        if (e.response?.statusCode == 401) {
          final renewed = await auth.refreshAccessToken();
          if (renewed.failure != null || renewed.accessToken == null) {
            await auth.logout();
            return handler.next(e);
          }
          try {
            final retry = await dio.fetch(
              e.requestOptions
                ..headers['Authorization'] = 'Bearer ${renewed.accessToken}',
            );
            return handler.resolve(retry);
          } catch (_) {
            await auth.logout();
          }
        }
        handler.next(e);
      },
    ),
  );
  return dio;
}
