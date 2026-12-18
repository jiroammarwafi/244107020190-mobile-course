import 'package:campus_notify/data/api_errors.dart';
import 'package:campus_notify/data/auth_repository.dart';
import 'package:campus_notify/data/token_store.dart';
import 'package:campus_notify/providers/auth_provider.dart';
import 'package:campus_notify/routes.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryTokenStore extends TokenStore {
  String? _access;
  String? _refresh;

  @override
  Future<void> save({required String access, required String refresh}) async {
    _access = access;
    _refresh = refresh;
  }

  @override
  Future<String?> readAccess() async => _access;

  @override
  Future<String?> readRefresh() async => _refresh;

  @override
  Future<void> clear() async {
    _access = null;
    _refresh = null;
  }
}

void main() {
  group('routeFromMessage', () {
    test('menangani payload kosong, tanpa slash, dan dengan slash', () {
      expect(routeFromMessage({}), AppRoutes.home);
      expect(
        routeFromMessage({'route': 'pengumuman/3'}),
        '/pengumuman/3',
      );
      expect(
        routeFromMessage({'route': '/pengumuman/3'}),
        '/pengumuman/3',
      );
    });

    test('fallback menggunakan id ketika route tidak tersedia', () {
      expect(routeFromMessage({'id': '7'}), '/pengumuman/7');
      expect(
        routeFromMessage({'route': '/pengumuman/3', 'id': '3'}),
        '/pengumuman/3',
      );
    });
  });

  group('AuthNotifier & TokenStore', () {
    test('login menyimpan token dan mengubah status menjadi true', () async {
      final store = _InMemoryTokenStore();
      final container = ProviderContainer(
        overrides: [
          tokenStoreProvider.overrideWithValue(store),
          authRepositoryProvider.overrideWithValue(AuthRepository()),
        ],
      );
      addTearDown(container.dispose);

      expect(await container.read(authStateProvider.future), isFalse);

      await container
          .read(authStateProvider.notifier)
          .login('mahasiswa@kampus.ac.id', 'password123');

      expect(container.read(authStateProvider).value, isTrue);
      expect(await store.readAccess(), isNotNull);
      expect(await store.readRefresh(), isNotNull);
    });

    test('logout menghapus token dan memaksa status kembali false', () async {
      final store = _InMemoryTokenStore();
      await store.save(access: 'acc', refresh: 'ref');

      final container = ProviderContainer(
        overrides: [
          tokenStoreProvider.overrideWithValue(store),
        ],
      );
      addTearDown(container.dispose);

      expect(await container.read(authStateProvider.future), isTrue);

      await container.read(authStateProvider.notifier).logout();

      expect(await container.read(authStateProvider.future), isFalse);
      expect(await store.readAccess(), isNull);
      expect(await store.readRefresh(), isNull);
    });

    test('refresh dengan token kosong melempar exception', () async {
      final repo = AuthRepository();
      expect(() => repo.refresh(''), throwsException);
    });
  });

  group('mapDioErrorToMessage', () {
    test('memetakan 401 dan timeout ke pesan ramah pengguna', () {
      final req = RequestOptions(path: '/devices');
      final err401 = DioException(
        requestOptions: req,
        type: DioExceptionType.badResponse,
        response: Response(requestOptions: req, statusCode: 401),
      );
      final errTimeout = DioException(
        requestOptions: req,
        type: DioExceptionType.connectionTimeout,
      );

      expect(mapDioErrorToMessage(err401), contains('Sesi Anda telah berakhir'));
      expect(mapDioErrorToMessage(errTimeout), contains('timeout'));
    });
  });
}
