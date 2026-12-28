class NoteModel {
  const NoteModel({
    required this.id,
    required this.courseId,
    this.lessonId,
    required this.content,
    required this.updatedAt,
    required this.isDeleted,
  });

  final String id;
  final String courseId;
  final String? lessonId;
  final String content;
  final DateTime updatedAt;
  final bool isDeleted;

  NoteModel copyWith({
    String? content,
    DateTime? updatedAt,
    bool? isDeleted,
  }) {
    return NoteModel(
      id: id,
      courseId: courseId,
      lessonId: lessonId,
      content: content ?? this.content,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  factory NoteModel.fromMap(Map<String, dynamic> map) {
    final rawUpdated = map['updated_at'] ?? map['updatedAt'];
    int timestamp;
    if (rawUpdated is int) {
      timestamp = rawUpdated;
    } else if (rawUpdated is num) {
      timestamp = rawUpdated.toInt();
    } else if (rawUpdated is String) {
      timestamp = int.tryParse(rawUpdated) ??
          DateTime.tryParse(rawUpdated)?.millisecondsSinceEpoch ??
          DateTime.now().millisecondsSinceEpoch;
    } else {
      timestamp = DateTime.now().millisecondsSinceEpoch;
    }

    final rawDeleted = map['is_deleted'] ?? map['isDeleted'];
    final bool isDel = rawDeleted == true || rawDeleted == 1 || rawDeleted == '1';

    return NoteModel(
      id: (map['id'] ?? '').toString(),
      courseId: (map['course_id'] ?? map['courseId'] ?? 'general').toString(),
      lessonId: (map['lesson_id'] ?? map['lessonId'])?.toString(),
      content: (map['content'] ?? map['body'] ?? '').toString(),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(timestamp),
      isDeleted: isDel,
    );
  }
}
