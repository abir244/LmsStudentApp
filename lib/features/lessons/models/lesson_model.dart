class LessonItem {
  const LessonItem({
    required this.id,
    required this.courseId,
    required this.title,
    required this.sortOrder,
    this.durationSeconds,
    this.mediaId,
    this.content,
    required this.isCompleted,
    required this.positionSeconds,
  });

  final String id;
  final String courseId;
  final String title;
  final int sortOrder;
  final int? durationSeconds;
  final String? mediaId;
  final String? content;
  final bool isCompleted;
  final int positionSeconds;
}