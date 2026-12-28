import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/core_providers.dart';
import '../../../core/sync/sync_view_model.dart';
import '../models/course_model.dart';
import '../repositories/course_repository.dart';

final courseRepositoryProvider = Provider<CourseRepository>((ref) {
  return CourseRepository(
    dioClient: ref.watch(dioClientProvider),
    database: ref.watch(appDatabaseProvider),
    syncRepository: ref.watch(syncRepositoryProvider),
  );
});

final coursesViewModelProvider =
    AsyncNotifierProvider<CoursesViewModel, List<CourseSummary>>(
  CoursesViewModel.new,
);

class CoursesViewModel extends AsyncNotifier<List<CourseSummary>> {
  @override
  Future<List<CourseSummary>> build() async {
    final repo = ref.read(courseRepositoryProvider);
    try {
      await repo.refreshCoursesFromApi();
    } catch (_) {
      // Cached courses remain available when the network is unavailable.
    }
    return repo.getLocalCourses();
  }

  Future<void> refresh() async {
    final repo = ref.read(courseRepositoryProvider);
    state = const AsyncLoading();
    try {
      await repo.refreshCoursesFromApi();
      state = AsyncData(await repo.getLocalCourses());
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }
}