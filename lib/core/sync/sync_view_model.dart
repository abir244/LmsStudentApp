import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/view_models/auth_view_model.dart';
import '../di/core_providers.dart';
import '../network/api_exception.dart';
import '../network/ws_client.dart';
import 'sync_models.dart';
import 'sync_repository.dart';

final syncRepositoryProvider = Provider<SyncRepository>((ref) {
  return SyncRepository(
    dioClient: ref.watch(dioClientProvider),
    database: ref.watch(appDatabaseProvider),
  );
});

final wsClientProvider = Provider<WsClient>((ref) {
  final storage = ref.watch(secureStorageProvider);
  final db = ref.watch(appDatabaseProvider);

  final ws = WsClient(
    secureStorage: storage,
    onSessionRevoked: () async {
      await storage.clearSession();
      await db.clearAll();
      ref.read(sessionExpiredTickProvider.notifier).state++;
    },
    onAuthNeeded: () async {
      // Next REST call / reconnect triggers single-flight refresh if needed.
    },
  );

  ref.listen<String?>(refreshedTokenProvider, (_, newToken) {
    if (newToken != null && newToken.isNotEmpty) {
      ws.reauthenticate(newToken);
    }
  });

  ref.onDispose(ws.dispose);
  return ws;
});

final syncViewModelProvider =
    NotifierProvider<SyncViewModel, SyncState>(SyncViewModel.new);

class SyncViewModel extends Notifier<SyncState> {
  StreamSubscription<List<ConnectivityResult>>? _connSub;
  StreamSubscription<WsEvent>? _wsSub;
  bool _isSyncing = false;

  @override
  SyncState build() {
    _init();
    ref.onDispose(() {
      _connSub?.cancel();
      _wsSub?.cancel();
    });
    return const SyncState();
  }

  Future<void> _init() async {
    final connectivity = Connectivity();
    final initial = await connectivity.checkConnectivity();
    final isOnline = _hasConnection(initial);
    final pending = await ref.read(syncRepositoryProvider).getPendingCount();

    state = state.copyWith(
      isOnline: isOnline,
      pendingCount: pending,
      phase: isOnline ? SyncPhase.idle : SyncPhase.offline,
    );

    _connSub = connectivity.onConnectivityChanged.listen((results) {
      final nowOnline = _hasConnection(results);
      final wasOffline = !state.isOnline;
      state = state.copyWith(
        isOnline: nowOnline,
        phase: nowOnline ? SyncPhase.idle : SyncPhase.offline,
      );
      if (nowOnline && wasOffline) {
        syncNow();
      }
    });

    final ws = ref.read(wsClientProvider);
    _wsSub = ws.events.listen((event) {
      if (event.type == 'sync.changed') {
        pullOnly();
      }
    });

    final auth = ref.read(authViewModelProvider).valueOrNull;
    if (auth?.isAuthenticated == true && isOnline) {
      ws.connect();
      syncNow();
    }
  }

  bool _hasConnection(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);

  Future<void> refreshPendingCount() async {
    final count = await ref.read(syncRepositoryProvider).getPendingCount();
    state = state.copyWith(pendingCount: count);
  }

  Future<void> syncNow() async {
    if (_isSyncing) return;
    final auth = ref.read(authViewModelProvider).valueOrNull;
    if (auth?.isAuthenticated != true) return;

    _isSyncing = true;
    state = state.copyWith(phase: SyncPhase.syncing, clearError: true);

    try {
      final repo = ref.read(syncRepositoryProvider);
      await repo.pushPending();
      await repo.pullAll();
      final pending = await repo.getPendingCount();
      state = state.copyWith(
        phase: SyncPhase.idle,
        isOnline: true,
        pendingCount: pending,
        lastSyncedAt: DateTime.now(),
        clearError: true,
      );
    } on ApiException catch (e) {
      final pending = await ref.read(syncRepositoryProvider).getPendingCount();
      state = state.copyWith(
        phase: e.isOffline ? SyncPhase.offline : SyncPhase.error,
        isOnline: !e.isOffline,
        pendingCount: pending,
        lastError: e.message,
      );
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> pullOnly() async {
    if (_isSyncing) return;
    _isSyncing = true;
    try {
      await ref.read(syncRepositoryProvider).pullAll();
      final pending = await ref.read(syncRepositoryProvider).getPendingCount();
      state = state.copyWith(
        phase: SyncPhase.idle,
        pendingCount: pending,
        lastSyncedAt: DateTime.now(),
      );
    } catch (_) {
      // Keep cached data visible on transient pull error.
    } finally {
      _isSyncing = false;
    }
  }
}
