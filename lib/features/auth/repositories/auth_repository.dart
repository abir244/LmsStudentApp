import '../../../core/network/dio_client.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/storage/secure_storage.dart';
import '../models/auth_models.dart';

class AuthRepository {
  AuthRepository({
    required this.dioClient,
    required this.secureStorage,
    required this.database,
  });

  final DioClient dioClient;
  final SecureStorageService secureStorage;
  final AppDatabase database;

  Future<bool> hasStoredSession() async {
    final token = await secureStorage.getAccessToken();
    return token != null && token.isNotEmpty;
  }

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final session = await dioClient.request<AuthSession>(
      (dio) => dio.post(
        '/auth/login',
        data: {'email': email.trim(), 'password': password},
      ),
      (data, _) {
        final map = data as Map<String, dynamic>;
        return AuthSession.fromJson(map);
      },
    );

    await secureStorage.saveSession(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
      userId: session.user.id,
    );

    return session;
  }

  Future<UserModel?> fetchCurrentUser() async {
    final hasSession = await hasStoredSession();
    if (!hasSession) return null;

    return dioClient.request<UserModel>(
      (dio) => dio.get('/auth/me'),
      (data, _) => UserModel.fromJson(data as Map<String, dynamic>),
    );
  }

  /// Calls logout best-effort, then always clears tokens AND local SQLite DB.
  Future<void> logout() async {
    try {
      await dioClient.dio.post('/auth/logout');
    } catch (_) {
      // Offline logout must still clear the local session cleanly.
    } finally {
      await secureStorage.clearSession();
      await database.clearAll();
    }
  }
}
