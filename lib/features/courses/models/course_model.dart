class CourseSummary {
  const CourseSummary({
    required this.id,
    required this.title,
    this.description,
    this.thumbnailUrl,
    this.instructorName,
    this.category,
    required this.isEnrolled,
    required this.totalLessons,
    required this.completedLessons,
    required this.isBookmarked,
    required this.progress,
  });

  final String id;
  final String title;
  final String? description;
  final String? thumbnailUrl;
  final String? instructorName;
  final String? category;
  final bool isEnrolled;
  final int totalLessons;
  final int completedLessons;
  final bool isBookmarked;
  final int progress;
}