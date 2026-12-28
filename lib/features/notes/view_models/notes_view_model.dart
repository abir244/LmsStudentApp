import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/core_providers.dart';
import '../../../core/sync/sync_view_model.dart';
import '../models/note_model.dart';
import '../repositories/note_repository.dart';

final noteRepositoryProvider = Provider<NoteRepository>((ref) {
  return NoteRepository(
    dioClient: ref.watch(dioClientProvider),
    database: ref.watch(appDatabaseProvider),
    syncRepository: ref.watch(syncRepositoryProvider),
  );
});

final notesViewModelProvider =
    AsyncNotifierProvider<NotesViewModel, List<NoteModel>>(
  NotesViewModel.new,
);

class NotesViewModel extends AsyncNotifier<List<NoteModel>> {
  @override
  Future<List<NoteModel>> build() async {
    final repo = ref.read(noteRepositoryProvider);
    try {
      await repo.refreshFromApi();
    } catch (_) {
      // Cached notes remain available when offline.
    }
    return repo.getLocalNotes();
  }

  Future<void> create({
    required String courseId,
    String? lessonId,
    required String content,
  }) async {
    await ref.read(noteRepositoryProvider).create(
      courseId: courseId,
      lessonId: lessonId,
      content: content,
    );
    state = AsyncData(await ref.read(noteRepositoryProvider).getLocalNotes());
  }

  Future<void> updateNote(NoteModel note) async {
    await ref.read(noteRepositoryProvider).update(note);
    state = AsyncData(await ref.read(noteRepositoryProvider).getLocalNotes());
  }

  Future<void> delete(String id) async {
    await ref.read(noteRepositoryProvider).delete(id);
    state = AsyncData(await ref.read(noteRepositoryProvider).getLocalNotes());
  }
}