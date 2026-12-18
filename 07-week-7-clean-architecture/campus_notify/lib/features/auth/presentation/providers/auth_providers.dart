import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/token_store.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/login_user.dart';

final tokenStoreProvider = Provider<TokenStore>((ref) => TokenStore());

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(tokenStore: ref.watch(tokenStoreProvider));
});

final loginUserProvider = Provider<LoginUser>((ref) {
  return LoginUser(ref.watch(authRepositoryProvider));
});

final authStateProvider = AsyncNotifierProvider<AuthNotifier, bool>(
  AuthNotifier.new,
);

class AuthNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final result = await ref.watch(authRepositoryProvider).hasActiveSession();
    return result.isLoggedIn;
  }

  Future<void> login(String email, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final result = await ref.read(loginUserProvider).call(
            email: email,
            password: password,
          );
      if (result.failure != null) {
        throw Exception(result.failure!.message);
      }
      return true;
    });
  }

  Future<void> logout() async {
    final failure = await ref.read(authRepositoryProvider).logout();
    if (failure != null) {
      state = AsyncError(Exception(failure.message), StackTrace.current);
      return;
    }
    ref.invalidateSelf();
  }
}
