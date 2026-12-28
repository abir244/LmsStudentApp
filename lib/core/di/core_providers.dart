import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/dio_client.dart';
import '../storage/app_database.dart';
import '../storage/secure_storage.dart';

final secureStorageProvider = Provider<SecureStorageService>(
  (ref) => SecureStorageService(),
);

final appDatabaseProvider = Provider<AppDatabase>(
  (ref) => AppDatabase.instance,
);

/// Incremented whenever the backend revokes/invalidates the session so
/// AuthViewModel resets immediately to LoginView.
final sessionExpiredTickProvider = StateProvider<int>((ref) => 0);

/// Latest refreshed access token (used later by WebSocket client to re-auth).
final refreshedTokenProvider = StateProvider<String?>((ref) => null);

final dioClientProvider = Provider<DioClient>((ref) {
  final storage = ref.watch(secureStorageProvider);
  final db = ref.watch(appDatabaseProvider);

  return DioClient(
    secureStorage: storage,
    onTokenRefreshed: (newToken) {
      ref.read(refreshedTokenProvider.notifier).state = newToken;
    },
    onSessionExpired: () async {
      await storage.clearSession();
      await db.clearAll();
      ref.read(sessionExpiredTickProvider.notifier).state++;
    },
  );
});
