import '../../../../core/failures.dart';
import '../entities/auth_session.dart';

/// Kontrak repository autentikasi di layer domain.
abstract class AuthRepository {
  Future<({bool isLoggedIn, Failure? failure})> hasActiveSession();

  Future<({AuthSession? session, Failure? failure})> login({
    required String email,
    required String password,
  });

  Future<({String? accessToken, Failure? failure})> refreshAccessToken();

  Future<Failure?> logout();
}
