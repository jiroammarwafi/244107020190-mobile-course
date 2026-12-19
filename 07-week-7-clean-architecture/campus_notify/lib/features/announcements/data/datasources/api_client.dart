import 'package:dio/dio.dart';

import '../../../auth/data/datasources/token_store.dart';
import '../../../auth/domain/repositories/auth_repository.dart';

Dio buildApiClient(TokenStore store, AuthRepository auth) {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://example-campus-api.test',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: const {'Accept-Encoding': 'gzip'},
    ),
  );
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
