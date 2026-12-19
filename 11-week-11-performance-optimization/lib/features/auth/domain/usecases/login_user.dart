import '../../../../core/failures.dart';
import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';

/// Use case login dengan validasi aturan bisnis sebelum memanggil repository.
class LoginUser {
  const LoginUser(this._repository);

  final AuthRepository _repository;

  Future<({AuthSession? session, Failure? failure})> call({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim();
    if (!normalizedEmail.contains('@') || password.trim().length < 6) {
      return (
        session: null,
        failure: const AuthFailure(
          'Email harus valid dan kata sandi minimal 6 karakter.',
        ),
      );
    }

    return _repository.login(email: normalizedEmail, password: password.trim());
  }
}
