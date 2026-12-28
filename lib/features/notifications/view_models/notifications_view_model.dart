import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/di/core_providers.dart';
import '../../../core/network/ws_client.dart';
import '../../../core/sync/sync_view_model.dart';
import '../models/notification_model.dart';
import '../repositories/notification_repository.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(
    dioClient: ref.watch(dioClientProvider),
    database: ref.watch(appDatabaseProvider),
  );
});

final notificationsViewModelProvider =
    AsyncNotifierProvider<NotificationsViewModel, List<NotificationItem>>(
  NotificationsViewModel.new,
);

class NotificationsViewModel extends AsyncNotifier<List<NotificationItem>> {
  StreamSubscription<WsEvent>? _wsSub;

  @override
  Future<List<NotificationItem>> build() async {
    final repo = ref.read(notificationRepositoryProvider);
    final ws = ref.read(wsClientProvider);

    _wsSub?.cancel();
    _wsSub = ws.events.listen((event) async {
      if (event.type == 'notification.created' && event.data != null) {
        await repo.saveIncoming(event.data!);
        state = AsyncData(await repo.getLocalNotifications());
      }
    });
    ref.onDispose(() => _wsSub?.cancel());

    try {
      await repo.refreshFromApi();
    } catch (_) {
      // Keep cached alerts visible when offline.
    }
    return repo.getLocalNotifications();
  }

  Future<void> markAsRead(String id) async {
    final repo = ref.read(notificationRepositoryProvider);
    await repo.markAsRead(id);
    state = AsyncData(await repo.getLocalNotifications());
  }

  Future<void> markAllAsRead() async {
    final repo = ref.read(notificationRepositoryProvider);
    await repo.markAllAsRead();
    state = AsyncData(await repo.getLocalNotifications());
  }

  Future<void> refresh() async {
    final repo = ref.read(notificationRepositoryProvider);
    try {
      await repo.refreshFromApi();
      state = AsyncData(await repo.getLocalNotifications());
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }
}
