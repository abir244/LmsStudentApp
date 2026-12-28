import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/di/core_providers.dart';
import '../../../core/network/api_exception.dart';
import '../models/auth_models.dart';
import '../repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    dioClient: ref.watch(dioClientProvider),
    secureStorage: ref.watch(secureStorageProvider),
    database: ref.watch(appDatabaseProvider),
  );
});

final authViewModelProvider =
    AsyncNotifierProvider<AuthViewModel, AuthState>(AuthViewModel.new);

class AuthViewModel extends AsyncNotifier<AuthState> {
  @override
  Future<AuthState> build() async {
    // React immediately if AuthInterceptor triggers a forced session expiry.
    ref.listen<int>(sessionExpiredTickProvider, (prev, next) {
      if (prev != next) {
        state = const AsyncData(
          AuthState.unauthenticated(
            errorMessage: 'Your session expired. Please sign in again.',
          ),
        );
      }
    });

    final repo = ref.read(authRepositoryProvider);
    final hasSession = await repo.hasStoredSession();
    if (!hasSession) {
      return const AuthState.unauthenticated();
    }

    try {
      final user = await repo.fetchCurrentUser();
      if (user != null) return AuthState.authenticated(user);
      return const AuthState.unauthenticated();
    } on ApiException catch (e) {
      if (e.action == ApiErrorAction.forceLogin) {
        await repo.logout();
        return const AuthState.unauthenticated();
      }
      // Offline on launch with an existing token -> allow offline access!
      return const AuthState(
        isAuthenticated: true,
        user: UserModel(
          id: 'offline',
          email: '',
          name: 'Student',
          role: 'student',
        ),
      );
    }
  }

  Future<bool> login({required String email, required String password}) async {
    state = const AsyncLoading();
    final repo = ref.read(authRepositoryProvider);

    try {
      final session = await repo.login(email: email, password: password);
      state = AsyncData(AuthState.authenticated(session.user));
      return true;
    } on ApiException catch (e) {
      state = AsyncData(
        AuthState.unauthenticated(
          errorMessage: e.message,
          fieldErrors: e.fieldErrors,
        ),
      );
      return false;
    } catch (_) {
      state = const AsyncData(
        AuthState.unauthenticated(
          errorMessage: 'Unable to sign in right now. Please try again.',
        ),
      );
      return false;
    }
  }

  Future<void> logout() async {
    state = const AsyncLoading();
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncData(AuthState.unauthenticated());
  }
}
