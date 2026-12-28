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
    return NoteModel(
      id: map['id'] as String,
      courseId: (map['course_id'] ?? '').toString(),
      lessonId: map['lesson_id'] as String?,
      content: (map['content'] ?? '').toString(),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
      isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
    );
  }
}