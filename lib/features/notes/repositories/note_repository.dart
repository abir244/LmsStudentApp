import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/sync/sync_repository.dart';
import '../models/note_model.dart';

class NoteRepository {
  NoteRepository({
    required this.dioClient,
    required this.database,
    required this.syncRepository,
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  final DioClient dioClient;
  final AppDatabase database;
  final SyncRepository syncRepository;
  final Uuid _uuid;

  Future<List<NoteModel>> getLocalNotes() async {
    final db = await database.database;
    final rows = await db.query(
      'notes',
      where: 'is_deleted = 0',
      orderBy: 'updated_at DESC',
    );
    return rows.map(NoteModel.fromMap).toList();
  }

  Future<void> refreshFromApi() async {
    final items = await dioClient.request<List<Map<String, dynamic>>>(
      (dio) => dio.get('/notes'),
      (data, _) {
        if (data is List) {
          return data.whereType<Map<String, dynamic>>().toList();
        }
        return const [];
      },
    );

    final db = await database.database;
    await db.transaction((txn) async {
      for (final item in items) {
        final id = (item['id'] ?? '').toString();
        if (id.isEmpty) continue;
        await txn.insert(
          'notes',
          {
            'id': id,
            'course_id': (item['courseId'] ?? item['course_id'] ?? '').toString(),
            'lesson_id':
                (item['lessonId'] ?? item['lesson_id'])?.toString(),
            'content': (item['content'] ?? item['body'] ?? '').toString(),
            'updated_at': DateTime.tryParse(
                      item['updatedAt']?.toString() ?? '',
                    )?.millisecondsSinceEpoch ??
                DateTime.now().millisecondsSinceEpoch,
            'is_deleted': 0,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<NoteModel> create({
    required String courseId,
    String? lessonId,
    required String content,
  }) async {
    final now = DateTime.now();
    final note = NoteModel(
      id: _uuid.v4(),
      courseId: courseId,
      lessonId: lessonId,
      content: content,
      updatedAt: now,
      isDeleted: false,
    );
    await _saveLocal(note);
    await syncRepository.enqueue(
      entity: 'notes',
      action: 'upsert',
      entityId: note.id,
      payload: {
        'id': note.id,
        'courseId': note.courseId,
        'lessonId': note.lessonId,
        'content': note.content,
      },
    );
    return note;
  }

  Future<void> update(NoteModel note) async {
    await _saveLocal(note.copyWith(updatedAt: DateTime.now()));
    await syncRepository.enqueue(
      entity: 'notes',
      action: 'upsert',
      entityId: note.id,
      payload: {
        'id': note.id,
        'courseId': note.courseId,
        'lessonId': note.lessonId,
        'content': note.content,
      },
    );
  }

  Future<void> delete(String id) async {
    final db = await database.database;
    await db.update(
      'notes',
      {'is_deleted': 1, 'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
    await syncRepository.enqueue(
      entity: 'notes',
      action: 'delete',
      entityId: id,
      payload: {'id': id},
    );
  }

  Future<void> _saveLocal(NoteModel note) async {
    final db = await database.database;
    await db.insert(
      'notes',
      {
        'id': note.id,
        'course_id': note.courseId,
        'lesson_id': note.lessonId,
        'content': note.content,
        'updated_at': note.updatedAt.millisecondsSinceEpoch,
        'is_deleted': note.isDeleted ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}