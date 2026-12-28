import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../network/api_exception.dart';
import '../network/dio_client.dart';
import '../storage/app_database.dart';
import 'sync_models.dart';

class SyncRepository {
  SyncRepository({
    required this.dioClient,
    required this.database,
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  final DioClient dioClient;
  final AppDatabase database;
  final Uuid _uuid;

  static const _cursorKey = 'cursor';
  static const _lastSyncKey = 'last_sync_at';

  Future<String> enqueue({
    required String entity,
    required String action,
    String? entityId,
    required Map<String, dynamic> payload,
  }) async {
    final db = await database.database;
    final mutationId = _uuid.v4();

    await db.insert(
      'sync_outbox',
      {
        'mutation_id': mutationId,
        'entity': entity,
        'action': action,
        'entity_id': entityId,
        'payload_json': jsonEncode(payload),
        'created_at': DateTime.now().millisecondsSinceEpoch,
        'attempts': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    return mutationId;
  }

  Future<int> getPendingCount() async {
    final db = await database.database;
    final res = await db.rawQuery('SELECT COUNT(*) AS cnt FROM sync_outbox');
    return Sqflite.firstIntValue(res) ?? 0;
  }

  Future<List<OutboxMutation>> _getPendingMutations() async {
    final db = await database.database;
    final rows = await db.query('sync_outbox', orderBy: 'created_at ASC');
    return rows.map(OutboxMutation.fromMap).toList();
  }

  /// Pushes all queued local mutations idempotently to POST /sync/push.
  Future<void> pushPending() async {
    final pending = await _getPendingMutations();
    if (pending.isEmpty) return;

    final mutationsPayload = pending.map((m) {
      return {
        'mutationId': m.mutationId,
        'entity': m.entity,
        'action': m.action,
        if (m.entityId != null) 'entityId': m.entityId,
        'payload': jsonDecode(m.payloadJson),
      };
    }).toList();

    try {
      await dioClient.request<void>(
        (dio) => dio.post(
          '/sync/push',
          data: {'mutations': mutationsPayload},
        ),
        (_, __) {},
      );

      final db = await database.database;
      await db.transaction((txn) async {
        for (final m in pending) {
          await txn.delete(
            'sync_outbox',
            where: 'mutation_id = ?',
            whereArgs: [m.mutationId],
          );
        }
      });
    } on ApiException catch (e) {
      final db = await database.database;
      await db.transaction((txn) async {
        for (final m in pending) {
          await txn.update(
            'sync_outbox',
            {
              'attempts': m.attempts + 1,
              'last_error': e.code,
            },
            where: 'mutation_id = ?',
            whereArgs: [m.mutationId],
          );
        }
      });
      rethrow;
    }
  }

  /// Pulls delta pages until hasMore is false, saving rows + cursor atomically.
  Future<void> pullAll({bool resetOnInvalidCursor = true}) async {
    final db = await database.database;
    String? cursor = await _readMeta(db, _cursorKey);
    bool hasMore = true;

    while (hasMore) {
      try {
      final page = await dioClient.request<Map<String, dynamic>>(

          (dio) => dio.get(
            '/sync/pull',
            queryParameters: {
              if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
            },
          ),
          (data, _) => (data as Map<String, dynamic>?) ?? const {},
        );

        final nextCursor = (page['cursor'] ?? page['nextCursor'])?.toString();
        hasMore = page['hasMore'] == true;
        final changes = page['changes'];

        // Atomic transaction: never advance cursor without applying changes.
        await db.transaction((txn) async {
          await _applyChanges(txn, changes);
          if (nextCursor != null) {
            await txn.insert(
              'sync_meta',
              {'key': _cursorKey, 'value': nextCursor},
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
          await txn.insert(
            'sync_meta',
            {
              'key': _lastSyncKey,
              'value': DateTime.now().toIso8601String(),
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        });

        cursor = nextCursor;
      } on ApiException catch (e) {
        if (e.action == ApiErrorAction.resetSyncCursor &&
            resetOnInvalidCursor) {
          await db.delete('sync_meta', where: 'key = ?', whereArgs: [_cursorKey]);
          return pullAll(resetOnInvalidCursor: false);
        }
        rethrow;
      }
    }
  }

  Future<String?> _readMeta(Database db, String key) async {
    final rows = await db.query(
      'sync_meta',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  /// Applies pull payload defensively (supports both map-of-lists and list-of-changes).
  Future<void> _applyChanges(Transaction txn, dynamic changes) async {
    if (changes == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;

    if (changes is Map<String, dynamic>) {
      for (final entry in changes.entries) {
        final list = entry.value;
        if (list is! List) continue;
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            await _upsertEntity(txn, entry.key, item, now);
          }
        }
      }
    } else if (changes is List) {
      for (final item in changes) {
        if (item is Map<String, dynamic>) {
          final entity = (item['entity'] ?? '').toString();
          final data = item['data'] is Map<String, dynamic>
              ? item['data'] as Map<String, dynamic>
              : item;
          await _upsertEntity(txn, entity, data, now);
        }
      }
    }
  }

  Future<void> _upsertEntity(
    Transaction txn,
    String entity,
    Map<String, dynamic> data,
    int now,
  ) async {
    final id = (data['id'] ?? data['courseId'] ?? data['lessonId'] ?? '')
        .toString();
    if (id.isEmpty) return;

    final isDeleted = data['deleted'] == true || data['deletedAt'] != null;

    switch (entity) {
      case 'courses':
      case 'course':
        if (isDeleted) {
          await txn.delete('courses', where: 'id = ?', whereArgs: [id]);
          return;
        }
        await txn.insert(
          'courses',
          {
            'id': id,
            'title': (data['title'] ?? 'Untitled Course').toString(),
            'description': data['description']?.toString(),
            'thumbnail_url':
                (data['thumbnailUrl'] ?? data['thumbnail'])?.toString(),
            'instructor_name':
                (data['instructorName'] ?? data['instructor']?['name'])
                    ?.toString(),
            'is_enrolled':
                (data['isEnrolled'] == true || data['enrolled'] == true) ? 1 : 0,
            'raw_json': jsonEncode(data),
            'updated_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        break;

      case 'lessons':
      case 'lesson':
        if (isDeleted) {
          await txn.delete('lessons', where: 'id = ?', whereArgs: [id]);
          return;
        }
        await txn.insert(
          'lessons',
          {
            'id': id,
            'course_id': (data['courseId'] ?? data['course_id'] ?? '').toString(),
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
        break;

      case 'lessonProgress':
      case 'lesson_progress':
      case 'progress':
        final lessonId = (data['lessonId'] ?? id).toString();
        await txn.insert(
          'lesson_progress',
          {
            'lesson_id': lessonId,
            'course_id': (data['courseId'] ?? data['course_id'] ?? '').toString(),
            'is_completed':
                (data['completed'] == true || data['isCompleted'] == true)
                    ? 1
                    : 0,
            'position_seconds':
                (data['positionSeconds'] ?? data['position_seconds'] ?? 0) as int,
            'updated_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        break;

      case 'bookmarks':
      case 'bookmark':
        final courseId = (data['courseId'] ?? data['course_id'] ?? id).toString();
        if (isDeleted) {
          await txn.delete(
            'bookmarks',
            where: 'course_id = ?',
            whereArgs: [courseId],
          );
          return;
        }
        await txn.insert(
          'bookmarks',
          {'course_id': courseId, 'created_at': now},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        break;

      case 'notes':
      case 'note':
        await txn.insert(
          'notes',
          {
            'id': id,
            'course_id': (data['courseId'] ?? data['course_id'] ?? '').toString(),
            'lesson_id': (data['lessonId'] ?? data['lesson_id'])?.toString(),
            'content': (data['content'] ?? data['body'] ?? '').toString(),
            'updated_at': now,
            'is_deleted': isDeleted ? 1 : 0,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        break;

      case 'notifications':
      case 'notification':
        if (isDeleted) {
          await txn.delete('notifications', where: 'id = ?', whereArgs: [id]);
          return;
        }
        await txn.insert(
          'notifications',
          {
            'id': id,
            'title': (data['title'] ?? 'Notification').toString(),
            'body': (data['body'] ?? data['message'] ?? '').toString(),
            'is_read': (data['isRead'] == true || data['read'] == true) ? 1 : 0,
            'created_at': now,
            'raw_json': jsonEncode(data),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        break;
    }
  }
}
