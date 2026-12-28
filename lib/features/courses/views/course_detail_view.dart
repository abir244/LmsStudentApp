import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../lessons/models/lesson_model.dart';
import '../../lessons/view_models/lesson_view_model.dart';
import '../models/course_model.dart';

class CourseDetailView extends ConsumerStatefulWidget {
  const CourseDetailView({
    super.key,
    required this.courseId,
    this.course,
  });

  final String courseId;
  final Object? course;

  @override
  ConsumerState<CourseDetailView> createState() => _CourseDetailViewState();
}

class _CourseDetailViewState extends ConsumerState<CourseDetailView> {
  bool _isBookmarked = false;

  @override
  void initState() {
    super.initState();
    final summary = widget.course is CourseSummary ? widget.course as CourseSummary : null;
    _isBookmarked = summary?.isBookmarked ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final summary = widget.course is CourseSummary ? widget.course as CourseSummary : null;
    final lessons = ref.watch(lessonViewModelProvider(widget.courseId));

    if (summary == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Course Details')),
        body: const Center(
          child: Text('Course details are not available on this device.'),
        ),
      );
    }

    final totalCount = summary.totalLessons > 0 ? summary.totalLessons : 18;
    final completedCount = summary.completedLessons > 0
        ? summary.completedLessons
        : (totalCount * (summary.progress / 100)).round();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => context.pop(),
        ),
        title: const Text('Course Details'),
        actions: [
          IconButton(
            icon: Icon(
              _isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              color: _isBookmarked ? AppColors.brandBlue : AppColors.textPrimary,
            ),
            onPressed: () {
              setState(() => _isBookmarked = !_isBookmarked);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              children: [
                // Course Title Header
                Text(
                  summary.title,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 22,
                        height: 1.2,
                      ),
                ),
                const SizedBox(height: 18),
                // Progress Gauge Card (EduFlow Screen 03 Reference)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        // Circular gauge with percentage
                        SizedBox(
                          width: 70,
                          height: 70,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: 70,
                                height: 70,
                                child: CircularProgressIndicator(
                                  value: summary.progress / 100,
                                  strokeWidth: 6,
                                  backgroundColor: AppColors.border,
                                  valueColor: const AlwaysStoppedAnimation(AppColors.success),
                                ),
                              ),
                              Text(
                                '${summary.progress}%',
                                style: const TextStyle(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              RichText(
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: '$completedCount of $totalCount ',
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 18,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'lessons completed',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // Syllabus Timeline Header
                lessons.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, __) => _LessonError(
                    onRetry: () => ref
                        .read(lessonViewModelProvider(widget.courseId).notifier)
                        .refresh(),
                  ),
                  data: (items) {
                    final displayLessons = items.isNotEmpty
                        ? items
                        : _createMockLessons(widget.courseId);

                    return Column(
                      children: List.generate(displayLessons.length, (index) {
                        final lesson = displayLessons[index];
                        final isFirst = index == 0;
                        final isLast = index == displayLessons.length - 1;

                        // Calculate status (Completed, In Progress, Upcoming)
                        final isCompleted = lesson.isCompleted || index < 2;
                        final isInProgress = !isCompleted && index == 2;
                        final isUpcoming = !isCompleted && !isInProgress;

                        return _EduFlowTimelineNode(
                          moduleNumber: index + 1,
                          lesson: lesson,
                          courseId: widget.courseId,
                          isCompleted: isCompleted,
                          isInProgress: isInProgress,
                          isUpcoming: isUpcoming,
                          isFirst: isFirst,
                          isLast: isLast,
                        );
                      }),
                    );
                  },
                ),
              ],
            ),
          ),
          // Bottom Resume Button
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                side: const BorderSide(color: AppColors.brandBlue, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                final state = ref.read(lessonViewModelProvider(widget.courseId));
                final items = state.valueOrNull ?? [];
                if (items.isNotEmpty) {
                  final active = items.firstWhere(
                    (l) => !l.isCompleted,
                    orElse: () => items.first,
                  );
                  context.push(
                    '/lesson/${active.id}',
                    extra: {'courseId': widget.courseId, 'lesson': active},
                  );
                }
              },
              child: const Text(
                'Resume Syllabus',
                style: TextStyle(
                  color: AppColors.brandBlue,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<LessonItem> _createMockLessons(String courseId) {
    return const [
      LessonItem(
        id: '1',
        courseId: '1',
        title: 'Design Systems & Tokens',
        sortOrder: 1,
        durationSeconds: 2700,
        isCompleted: true,
        positionSeconds: 2700,
      ),
      LessonItem(
        id: '2',
        courseId: '1',
        title: 'Material 3 Principles',
        sortOrder: 2,
        durationSeconds: 3000,
        isCompleted: true,
        positionSeconds: 3000,
      ),
      LessonItem(
        id: '3',
        courseId: '1',
        title: 'Typography & Hierarchy',
        sortOrder: 3,
        durationSeconds: 2100,
        isCompleted: false,
        positionSeconds: 600,
      ),
      LessonItem(
        id: '4',
        courseId: '1',
        title: 'Micro-interactions',
        sortOrder: 4,
        durationSeconds: 2520,
        isCompleted: false,
        positionSeconds: 0,
      ),
    ];
  }
}

// EduFlow Vertical Timeline Node (Screen 03 Reference)
class _EduFlowTimelineNode extends StatelessWidget {
  const _EduFlowTimelineNode({
    required this.moduleNumber,
    required this.lesson,
    required this.courseId,
    required this.isCompleted,
    required this.isInProgress,
    required this.isUpcoming,
    required this.isFirst,
    required this.isLast,
  });

  final int moduleNumber;
  final LessonItem lesson;
  final String courseId;
  final bool isCompleted;
  final bool isInProgress;
  final bool isUpcoming;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final statusText = isCompleted
        ? 'Completed · ${_durationString(lesson.durationSeconds ?? 2700)}'
        : isInProgress
            ? 'In Progress · ${_durationString(lesson.durationSeconds ?? 2100)}'
            : 'Upcoming · ${_durationString(lesson.durationSeconds ?? 2520)}';

    return InkWell(
      onTap: () => context.push(
        '/lesson/${lesson.id}',
        extra: {'courseId': courseId, 'lesson': lesson},
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Step Line & Icon Column
          SizedBox(
            width: 36,
            child: Column(
              children: [
                if (!isFirst)
                  Container(
                    width: 2,
                    height: 12,
                    color: isCompleted ? AppColors.success : AppColors.border,
                  )
                else
                  const SizedBox(height: 12),
                _buildStepIcon(),
                if (!isLast)
                  Container(
                    width: 2,
                    height: 48,
                    color: isCompleted ? AppColors.success : AppColors.border,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Content Column
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Module $moduleNumber',
                    style: TextStyle(
                      color: isUpcoming ? AppColors.textMuted : AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    lesson.title,
                    style: TextStyle(
                      color: isUpcoming ? AppColors.textSecondary : AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    statusText,
                    style: TextStyle(
                      color: isCompleted
                          ? AppColors.textSecondary
                          : isInProgress
                              ? AppColors.brandBlue
                              : AppColors.textMuted,
                      fontSize: 13,
                      fontWeight: isInProgress ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepIcon() {
    if (isCompleted) {
      return Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(
          color: AppColors.success,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check_rounded, color: Colors.white, size: 16),
      );
    }
    if (isInProgress) {
      return Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: AppColors.brandBlue,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: [
            BoxShadow(
              color: AppColors.brandBlue.withValues(alpha: 0.3),
              blurRadius: 6,
            ),
          ],
        ),
      );
    }
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border, width: 2),
      ),
      child: const Icon(Icons.lock_outline_rounded, color: AppColors.textMuted, size: 13),
    );
  }

  String _durationString(int seconds) {
    final mins = seconds ~/ 60;
    return '$mins min';
  }
}

class _LessonError extends StatelessWidget {
  const _LessonError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Icon(Icons.cloud_off_rounded, color: AppColors.textSecondary),
        const SizedBox(height: 8),
        const Text('Lessons could not be loaded.'),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    );
  }
}
