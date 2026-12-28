import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/sync/sync_repository.dart';
import '../models/course_model.dart';

class CourseRepository {
  CourseRepository({
    required this.dioClient,
    required this.database,
    required this.syncRepository,
  });

  final DioClient dioClient;
  final AppDatabase database;
  final SyncRepository syncRepository;

  /// Reads courses locally first, computing counts and isBookmarked from rows.
  Future<List<CourseSummary>> getLocalCourses() async {
    final db = await database.database;
    final rows = await db.rawQuery('''
      SELECT
        c.id,
        c.title,
        c.description,
        c.thumbnail_url,
        c.instructor_name,
        c.category,
        c.progress,
        c.is_enrolled,
        (SELECT COUNT(*) FROM lessons l WHERE l.course_id = c.id) AS total_lessons,
        (SELECT COUNT(*) FROM lesson_progress p WHERE p.course_id = c.id AND p.is_completed = 1) AS completed_lessons,
        CASE WHEN b.course_id IS NOT NULL THEN 1 ELSE 0 END AS is_bookmarked
      FROM courses c
      LEFT JOIN bookmarks b ON b.course_id = c.id
      ORDER BY c.is_enrolled DESC, c.updated_at DESC
    ''');

    return rows.map((r) {
      return CourseSummary(
        id: r['id'] as String,
        title: (r['title'] as String?) ?? 'Untitled Course',
        description: r['description'] as String?,
        thumbnailUrl: r['thumbnail_url'] as String?,
        instructorName: r['instructor_name'] as String?,
        category: r['category'] as String?,
        isEnrolled: ((r['is_enrolled'] as int?) ?? 0) == 1,
        totalLessons: (r['total_lessons'] as int?) ?? 0,
        completedLessons: (r['completed_lessons'] as int?) ?? 0,
        isBookmarked: ((r['is_bookmarked'] as int?) ?? 0) == 1,
        progress: (r['progress'] as int?) ?? 0,
      );
    }).toList();
  }

  /// Syncs catalog (/courses), enrolled (/me/courses), and wishlist (/me/bookmarks).
  Future<void> refreshCoursesFromApi() async {
    final catalog = await _fetchList('/courses');
    final enrolled = await _fetchList('/me/courses');
    final bookmarks = await _fetchList('/me/bookmarks');

    final enrolledIds = <String>{
      for (final item in enrolled)
          if ((item['courseId'] ??
                  (item['course'] is Map
                      ? (item['course'] as Map)['id']
                      : null)) !=
              null)
            (item['courseId'] ??
                    (item['course'] is Map
                        ? (item['course'] as Map)['id']
                        : null))
                .toString(),
    };

    final db = await database.database;
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.transaction((txn) async {
      // Merge catalog + enrolled items so nothing is missed.
      final merged = <String, Map<String, dynamic>>{};
      for (final item in catalog) {
        final id = (item['id'] ?? '').toString();
        if (id.isNotEmpty) merged[id] = item;
      }
      for (final item in enrolled) {
        final id = (item['courseId'] ??
                (item['course'] is Map
                    ? (item['course'] as Map)['id']
                    : null) ??
                '')
            .toString();
        final courseData = item['course'] is Map<String, dynamic>
            ? item['course'] as Map<String, dynamic>
            : item;
        if (id.isNotEmpty) {
          merged[id] = {
            ...courseData,
            'progress': item['percent'] ?? courseData['progress'],
          };
        }
      }

      for (final entry in merged.entries) {
        final id = entry.key;
        final data = entry.value;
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
            'category': data['category']?.toString(),
            'is_enrolled': (enrolledIds.contains(id) ||
                    data['isEnrolled'] == true ||
                    data['enrolled'] == true)
                ? 1
                : 0,
            'raw_json': jsonEncode(data),
            'progress':
                ((data['progress'] as num?)?.round() ?? 0).clamp(0, 100),
            'updated_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      for (final b in bookmarks) {
        final courseId =
            (b['courseId'] ?? b['course_id'] ?? b['id'] ?? '').toString();
        if (courseId.isEmpty) continue;
        await txn.insert(
          'bookmarks',
          {'course_id': courseId, 'created_at': now},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> enrollInCourse(String courseId) async {
    await dioClient.request<void>(
      (dio) => dio.post('/courses/$courseId/enroll'),
      (_, __) {},
    );
    final db = await database.database;
    await db.update(
      'courses',
      {'is_enrolled': 1, 'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [courseId],
    );
  }

  /// Writes bookmark toggle locally first + queues idempotent sync mutation.
  Future<void> toggleBookmark({
    required String courseId,
    required bool currentlyBookmarked,
  }) async {
    final db = await database.database;
    final now = DateTime.now().millisecondsSinceEpoch;

    if (currentlyBookmarked) {
      await db.delete(
        'bookmarks',
        where: 'course_id = ?',
        whereArgs: [courseId],
      );
      await syncRepository.enqueue(
        entity: 'bookmarks',
        action: 'delete',
        entityId: courseId,
        payload: {'courseId': courseId},
      );
    } else {
      await db.insert(
        'bookmarks',
        {'course_id': courseId, 'created_at': now},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await syncRepository.enqueue(
        entity: 'bookmarks',
        action: 'upsert',
        entityId: courseId,
        payload: {'courseId': courseId},
      );
    }
  }

  Future<List<Map<String, dynamic>>> _fetchList(String path) async {
    try {
      return await dioClient.request<List<Map<String, dynamic>>>(
        (dio) => dio.get(path),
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
    } on ApiException {
      return const [];
    }
  }
}
