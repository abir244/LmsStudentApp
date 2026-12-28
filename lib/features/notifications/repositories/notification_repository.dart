import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/app_database.dart';
import '../models/notification_model.dart';

class NotificationRepository {
  NotificationRepository({
    required this.dioClient,
    required this.database,
  });

  final DioClient dioClient;
  final AppDatabase database;

  Future<List<NotificationItem>> getLocalNotifications() async {
    final db = await database.database;
    final rows = await db.query('notifications', orderBy: 'created_at DESC');
    return rows.map((r) {
      return NotificationItem(
        id: r['id'] as String,
        title: (r['title'] as String?) ?? 'Alert',
        body: (r['body'] as String?) ?? '',
        isRead: ((r['is_read'] as int?) ?? 0) == 1,
        createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int),
      );
    }).toList();
  }

  Future<void> refreshFromApi() async {
    final items =
        await dioClient.request<List<Map<String, dynamic>>>(
      (dio) => dio.get('/notifications'),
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
      }
    });
  }

  Future<void> markAsRead(String id) async {
    final db = await database.database;
    await db.update(
      'notifications',
      {'is_read': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
    try {
      await dioClient.dio.post('/notifications/$id/read');
    } catch (_) {}
  }

  Future<void> markAllAsRead() async {
    final db = await database.database;
    await db.update('notifications', {'is_read': 1});
    try {
      await dioClient.dio.post('/notifications/read-all');
    } catch (_) {}
  }

  Future<void> saveIncoming(Map<String, dynamic> data) async {
    final db = await database.database;
    final id = (data['id'] ?? DateTime.now().millisecondsSinceEpoch).toString();
    await db.insert(
      'notifications',
      {
        'id': id,
        'title': (data['title'] ?? 'Notification').toString(),
        'body': (data['body'] ?? data['message'] ?? '').toString(),
        'is_read': 0,
        'created_at': DateTime.now().millisecondsSinceEpoch,
        'raw_json': jsonEncode(data),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
