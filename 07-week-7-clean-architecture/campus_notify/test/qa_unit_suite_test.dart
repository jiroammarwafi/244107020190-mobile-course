import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/features/announcements/data/datasources/api_errors.dart';
import 'package:campus_notify/features/auth/data/datasources/token_store.dart';
import 'package:campus_notify/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:campus_notify/features/auth/domain/entities/auth_session.dart';
import 'package:campus_notify/features/auth/domain/repositories/auth_repository.dart';
import 'package:campus_notify/features/auth/domain/usecases/login_user.dart';
import 'package:dio/dio.dart';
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

class _FakeAuthRepo implements AuthRepository {
  _FakeAuthRepo({this.failOnLogin = false});

  final bool failOnLogin;

  @override
  Future<({bool isLoggedIn, Failure? failure})> hasActiveSession() async =>
      (isLoggedIn: false, failure: null);

  @override
  Future<({AuthSession? session, Failure? failure})> login({
    required String email,
    required String password,
  }) async {
    if (failOnLogin) {
      return (session: null, failure: const AuthFailure('Akun terkunci'));
    }
    return (
      session: AuthSession(access: 'acc', refresh: 'ref', email: email),
      failure: null,
    );
  }

  @override
  Future<Failure?> logout() async => null;

  @override
  Future<({String? accessToken, Failure? failure})>
  refreshAccessToken() async => (accessToken: 'acc-2', failure: null);
}

void main() {
  group('LoginUser edge cases & failures', () {
    test('menolak email kosong dan password 5 karakter (kasus tepi)', () async {
      final useCase = LoginUser(_FakeAuthRepo());

      final emptyEmail = await useCase.call(email: '   ', password: 'password');
      expect(emptyEmail.failure, isA<AuthFailure>());

      final shortPass = await useCase.call(
        email: 'mhs@kampus.ac.id',
        password: '12345',
      );
      expect(shortPass.failure, isA<AuthFailure>());
    });

    test('menerima password tepat 6 karakter (batas bawah valid)', () async {
      final useCase = LoginUser(_FakeAuthRepo());
      final result = await useCase.call(
        email: 'mhs@kampus.ac.id',
        password: '123456',
      );

      expect(result.failure, isNull);
      expect(result.session?.email, 'mhs@kampus.ac.id');
    });

    test(
      'meneruskan AuthFailure dari repository tanpa mengubah jadi sukses',
      () async {
        final useCase = LoginUser(_FakeAuthRepo(failOnLogin: true));
        final result = await useCase.call(
          email: 'mhs@kampus.ac.id',
          password: 'password123',
        );

        expect(result.session, isNull);
        expect(result.failure, isA<AuthFailure>());
        expect(result.failure?.message, 'Akun terkunci');
      },
    );
  });

  group('AuthRepositoryImpl session & refresh lifecycle', () {
    test(
      'login menyimpan token, refresh memperbarui access, logout menghapus',
      () async {
        final store = _InMemoryTokenStore();
        final repo = AuthRepositoryImpl(tokenStore: store);

        expect((await repo.hasActiveSession()).isLoggedIn, isFalse);

        final loginRes = await repo.login(
          email: 'mhs@kampus.ac.id',
          password: 'password123',
        );
        expect(loginRes.failure, isNull);
        expect((await repo.hasActiveSession()).isLoggedIn, isTrue);

        final refreshRes = await repo.refreshAccessToken();
        expect(refreshRes.failure, isNull);
        expect(refreshRes.accessToken, startsWith('mock-access-renewed-'));

        await repo.logout();
        expect((await repo.hasActiveSession()).isLoggedIn, isFalse);
      },
    );

    test('refreshAccessToken gagal bila refresh token kosong', () async {
      final store = _InMemoryTokenStore();
      final repo = AuthRepositoryImpl(tokenStore: store);

      final refreshRes = await repo.refreshAccessToken();
      expect(refreshRes.accessToken, isNull);
      expect(refreshRes.failure, isA<AuthFailure>());
    });
  });

  group('ApiErrors mapping', () {
    test('memetakan seluruh tipe DioException ke Failure yang sesuai', () {
      final req = RequestOptions(path: '/announcements');

      expect(
        mapDioErrorToFailure(
          DioException(
            requestOptions: req,
            type: DioExceptionType.connectionTimeout,
          ),
        ),
        isA<NetworkFailure>(),
      );
      expect(
        mapDioErrorToFailure(
          DioException(
            requestOptions: req,
            type: DioExceptionType.connectionError,
          ),
        ),
        isA<NetworkFailure>(),
      );
      expect(
        mapDioErrorToFailure(
          DioException(
            requestOptions: req,
            type: DioExceptionType.badResponse,
            response: Response(requestOptions: req, statusCode: 401),
          ),
        ),
        isA<AuthFailure>(),
      );
      expect(
        mapDioErrorToFailure(
          DioException(
            requestOptions: req,
            type: DioExceptionType.badResponse,
            response: Response(requestOptions: req, statusCode: 500),
          ),
        ),
        isA<NetworkFailure>(),
      );
    });
  });
}
