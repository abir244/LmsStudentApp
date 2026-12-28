import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/sync/sync_repository.dart';
import '../models/lesson_model.dart';

class LessonRepository {
  LessonRepository({
    required this.dioClient,
    required this.database,
    required this.syncRepository,
  });

  final DioClient dioClient;
  final AppDatabase database;
  final SyncRepository syncRepository;

  Future<List<LessonItem>> getLocalLessons(String courseId) async {
    final db = await database.database;
    final rows = await db.rawQuery('''
      SELECT
        l.id,
        l.course_id,
        l.title,
        l.sort_order,
        l.duration_seconds,
        l.media_id,
        l.content,
        COALESCE(p.is_completed, 0) AS is_completed,
        COALESCE(p.position_seconds, 0) AS position_seconds
      FROM lessons l
      LEFT JOIN lesson_progress p ON p.lesson_id = l.id
      WHERE l.course_id = ?
      ORDER BY l.sort_order ASC
    ''', [courseId]);

    return rows.map((r) {
      return LessonItem(
        id: r['id'] as String,
        courseId: r['course_id'] as String,
        title: (r['title'] as String?) ?? 'Untitled Lesson',
        sortOrder: (r['sort_order'] as int?) ?? 0,
        durationSeconds: r['duration_seconds'] as int?,
        mediaId: r['media_id'] as String?,
        content: r['content'] as String?,
        isCompleted: ((r['is_completed'] as int?) ?? 0) == 1,
        positionSeconds: (r['position_seconds'] as int?) ?? 0,
      );
    }).toList();
  }

  Future<void> refreshLessonsFromApi(String courseId) async {
    final items =
        await dioClient.request<List<Map<String, dynamic>>>(
      (dio) => dio.get('/courses/$courseId/lessons'),
      (data, _) {
        if (data is List) {
          return data.whereType<Map<String, dynamic>>().toList();
        }
        if (data is Map && data['items'] is List) {
          return (data['items'] as List)
              .whereType<Map<String, dynamic>>()
              .toList();
        }
        return const [];
      },
    );

    final db = await database.database;
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.transaction((txn) async {
      for (final data in items) {
        final id = (data['id'] ?? '').toString();
        if (id.isEmpty) continue;
        await txn.insert(
          'lessons',
          {
            'id': id,
            'course_id': courseId,
            'title': (data['title'] ?? 'Untitled Lesson').toString(),
            'sort_order':
                (data['order'] ?? data['sortOrder'] ?? data['sort_order'] ?? 0)
                    as int,
            'duration_seconds':
                (data['durationSeconds'] ?? data['duration_seconds']) as int?,
            'media_id': (data['mediaId'] ?? data['media_id'])?.toString(),
            'content': data['content']?.toString(),
            'raw_json': jsonEncode(data),
            'updated_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  /// Writes completion locally first + queues idempotent sync_outbox mutation.
  Future<void> setLessonCompleted({
    required String courseId,
    required String lessonId,
    required bool completed,
    int positionSeconds = 0,
  }) async {
    final db = await database.database;
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.insert(
      'lesson_progress',
      {
        'lesson_id': lessonId,
        'course_id': courseId,
        'is_completed': completed ? 1 : 0,
        'position_seconds': positionSeconds,
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    await syncRepository.enqueue(
      entity: 'lesson_progress',
      action: 'upsert',
      entityId: lessonId,
      payload: {
        'courseId': courseId,
        'lessonId': lessonId,
        'completed': completed,
        'positionSeconds': positionSeconds,
      },
    );
  }

  /// Requests playback URL from GET /lessons/{id}/playback; retries once on MEDIA_URL_EXPIRED.
  Future<String?> fetchPlaybackUrl(String lessonId) async {
    try {
      return await _requestPlayback(lessonId);
    } on ApiException catch (e) {
      if (e.action == ApiErrorAction.reRequestMediaUrl) {
        return _requestPlayback(lessonId);
      }
      rethrow;
    }
  }

  Future<String?> _requestPlayback(String lessonId) {
    return dioClient.request<String?>(
      (dio) => dio.get('/lessons/$lessonId/playback'),
      (data, _) {
        if (data is Map<String, dynamic>) {
          return (data['url'] ?? data['hlsUrl'] ?? data['playbackUrl'])
              ?.toString();
        }
        return null;
      },
    );
  }
}
