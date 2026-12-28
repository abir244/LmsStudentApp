import 'package:flutter_test/flutter_test.dart';
import 'package:lms_student_app/core/sync/sync_models.dart';

void main() {
  group('SyncChange.fromJson', () {
    test('reads the documented record and top-level id shape', () {
      final change = SyncChange.fromJson({
        'entity': 'course',
        'id': 'course-1',
        'op': 'upsert',
        'record': {'title': 'Flutter Basics', 'isEnrolled': true},
      });

      expect(change.entity, 'course');
      expect(change.operation, 'upsert');
      expect(change.data, {
        'title': 'Flutter Basics',
        'isEnrolled': true,
        'id': 'course-1',
      });
    });

    test('marks documented delete operations for local removal', () {
      final change = SyncChange.fromJson({
        'entity': 'lesson',
        'id': 'lesson-1',
        'op': 'delete',
        'record': {},
      });

      expect(change.data['id'], 'lesson-1');
      expect(change.data['deleted'], isTrue);
    });

    test('keeps support for legacy data payloads', () {
      final change = SyncChange.fromJson({
        'entity': 'note',
        'op': 'upsert',
        'data': {'id': 'note-1', 'content': 'Saved offline'},
      });

      expect(change.data['id'], 'note-1');
      expect(change.data['content'], 'Saved offline');
    });
  });
}
