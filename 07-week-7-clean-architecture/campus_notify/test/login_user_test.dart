import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/features/auth/domain/entities/auth_session.dart';
import 'package:campus_notify/features/auth/domain/repositories/auth_repository.dart';
import 'package:campus_notify/features/auth/domain/usecases/login_user.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.shouldFail = false});

  final bool shouldFail;
  bool called = false;

  @override
  Future<({bool isLoggedIn, Failure? failure})> hasActiveSession() async =>
      (isLoggedIn: false, failure: null);

  @override
  Future<({AuthSession? session, Failure? failure})> login({
    required String email,
    required String password,
  }) async {
    called = true;
    if (shouldFail) {
      return (session: null, failure: const AuthFailure('Kredensial ditolak'));
    }
    return (
      session: AuthSession(access: 'acc', refresh: 'ref', email: email),
      failure: null,
    );
  }

  @override
  Future<Failure?> logout() async => null;

  @override
  Future<({String? accessToken, Failure? failure})> refreshAccessToken() async =>
      (accessToken: 'new-acc', failure: null);
}

void main() {
  test('LoginUser menolak email tidak valid sebelum memanggil repository',
      () async {
    final repo = FakeAuthRepository();
    final result = await LoginUser(repo).call(
      email: 'bukan-email',
      password: 'password123',
    );

    expect(result.failure, isA<AuthFailure>());
    expect(result.session, isNull);
    expect(repo.called, isFalse);
  });

  test('LoginUser meneruskan sesi saat kredensial valid', () async {
    final repo = FakeAuthRepository();
    final result = await LoginUser(repo).call(
      email: 'mahasiswa@kampus.ac.id',
      password: 'password123',
    );

    expect(result.failure, isNull);
    expect(result.session?.email, 'mahasiswa@kampus.ac.id');
    expect(repo.called, isTrue);
  });
}
