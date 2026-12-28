import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/core_providers.dart';
import '../../../core/sync/sync_view_model.dart';
import '../models/lesson_model.dart';
import '../repositories/lesson_repository.dart';

final lessonRepositoryProvider = Provider<LessonRepository>((ref) {
  return LessonRepository(
    dioClient: ref.watch(dioClientProvider),
    database: ref.watch(appDatabaseProvider),
    syncRepository: ref.watch(syncRepositoryProvider),
  );
});

final lessonViewModelProvider =
    AsyncNotifierProvider.family<LessonViewModel, List<LessonItem>, String>(
  LessonViewModel.new,
);

class LessonViewModel
    extends FamilyAsyncNotifier<List<LessonItem>, String> {
  @override
  Future<List<LessonItem>> build(String courseId) async {
    final repo = ref.read(lessonRepositoryProvider);
    try {
      await repo.refreshLessonsFromApi(courseId);
    } catch (_) {
      // Keep the local lesson list available while offline.
    }
    return repo.getLocalLessons(courseId);
  }

  Future<void> refresh() async {
    final repo = ref.read(lessonRepositoryProvider);
    state = const AsyncLoading();
    try {
      await repo.refreshLessonsFromApi(arg);
      state = AsyncData(await repo.getLocalLessons(arg));
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }
}