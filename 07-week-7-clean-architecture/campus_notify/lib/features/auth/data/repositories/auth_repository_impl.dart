import '../../../../core/failures.dart';
import '../../../../core/monitoring/log_sanitizer.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/token_store.dart';
import '../models/auth_session_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({required this._tokenStore});

  final TokenStore _tokenStore;

  @override
  Future<({bool isLoggedIn, Failure? failure})> hasActiveSession() async {
    try {
      final token = await _tokenStore.readAccess();
      return (isLoggedIn: token != null && token.isNotEmpty, failure: null);
    } catch (e) {
      return (
        isLoggedIn: false,
        failure: LocalFailure(
          'Gagal membaca sesi lokal: ${LogSanitizer.sanitize(e.toString())}',
        ),
      );
    }
  }

  @override
  Future<({AuthSession? session, Failure? failure})> login({
    required String email,
    required String password,
  }) async {
    try {
      await Future.delayed(const Duration(milliseconds: 500));
      if (!email.contains('@') || password.length < 6) {
        return (
          session: null,
          failure: const AuthFailure('Email atau kata sandi tidak valid.'),
        );
      }

      final stamp = DateTime.now().microsecondsSinceEpoch;
      final model = AuthSessionModel(
        access: 'mock-access-$stamp',
        refresh: 'mock-refresh-$stamp',
        email: email,
      );
      await _tokenStore.save(access: model.access, refresh: model.refresh);
      return (session: model.toEntity(), failure: null);
    } catch (e) {
      return (
        session: null,
        failure: LocalFailure(
          'Gagal menyimpan sesi login: ${LogSanitizer.sanitize(e.toString())}',
        ),
      );
    }
  }

  @override
  Future<({String? accessToken, Failure? failure})> refreshAccessToken() async {
    try {
      final refreshToken = await _tokenStore.readRefresh();
      if (refreshToken == null || refreshToken.isEmpty) {
        return (
          accessToken: null,
          failure: const AuthFailure('Refresh token tidak ditemukan.'),
        );
      }

      await Future.delayed(const Duration(milliseconds: 300));
      final renewed =
          'mock-access-renewed-${DateTime.now().millisecondsSinceEpoch}';
      await _tokenStore.save(access: renewed, refresh: refreshToken);
      return (accessToken: renewed, failure: null);
    } catch (e) {
      await _tokenStore.clear();
      return (
        accessToken: null,
        failure: AuthFailure(
          'Gagal memperbarui token sesi: ${LogSanitizer.sanitize(e.toString())}',
        ),
      );
    }
  }

  @override
  Future<Failure?> logout() async {
    try {
      await _tokenStore.clear();
      return null;
    } catch (e) {
      return LocalFailure(
        'Gagal menghapus sesi: ${LogSanitizer.sanitize(e.toString())}',
      );
    }
  }
}
