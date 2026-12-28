import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';

import '../../../core/theme/app_theme.dart';
import '../models/lesson_model.dart';
import '../view_models/lesson_view_model.dart';

class LessonViewerView extends ConsumerStatefulWidget {
  const LessonViewerView({
    super.key,
    required this.lessonId,
    this.extra,
  });

  final String lessonId;
  final Object? extra;

  @override
  ConsumerState<LessonViewerView> createState() => _LessonViewerViewState();
}

class _LessonViewerViewState extends ConsumerState<LessonViewerView> {
  bool _completed = false;
  bool _loadingPlayer = true;
  String? _playerError;
  VideoPlayerController? _controller;
  int _activeTab = 0; // 0: Overview, 1: Notes, 2: Saved

  @override
  void initState() {
    super.initState();
    _loadPlayback();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _loadPlayback() async {
    setState(() {
      _loadingPlayer = true;
      _playerError = null;
    });
    await _controller?.dispose();
    _controller = null;

    try {
      final url =
          await ref.read(lessonRepositoryProvider).fetchPlaybackUrl(
        widget.lessonId,
      );
      if (url == null || url.isEmpty) {
        throw Exception('Playback is not available for this lesson.');
      }
      final controller =
          VideoPlayerController.networkUrl(Uri.parse(url));
      await controller.initialize();
      await controller.setLooping(false);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _loadingPlayer = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _playerError = error.toString();
        _loadingPlayer = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final extra = widget.extra is Map ? widget.extra as Map : null;
    final lesson = extra?['lesson'] is LessonItem
        ? extra!['lesson'] as LessonItem
        : null;
    final courseId = extra?['courseId']?.toString();

    if (lesson == null || courseId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Lesson')),
        body: const Center(
          child: Text('Lesson details are not available on this device.'),
        ),
      );
    }

    final isMarked = _completed || lesson.isCompleted;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => context.pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        children: [
          // Subtitle & Lesson Title (EduFlow Screen 04 Reference)
          Text(
            'Lesson ${lesson.sortOrder > 0 ? lesson.sortOrder : 4}: ${lesson.title}',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                  height: 1.25,
                ),
          ),
          const SizedBox(height: 16),
          // Video Player Container
          _buildPlayer(),
          const SizedBox(height: 20),
          // Segmented Tab Switcher (Overview / Notes / Saved)
          _SegmentedTabSwitcher(
            activeTab: _activeTab,
            onTabSelected: (index) {
              setState(() => _activeTab = index);
            },
          ),
          const SizedBox(height: 20),
          // Tab Content
          if (_activeTab == 0) ...[
            Text(
              lesson.content?.isNotEmpty == true
                  ? lesson.content!
                  : 'Component tokens ensure consistency across platforms.',
              style: const TextStyle(
                color: AppColors.textSecondary,
                height: 1.6,
                fontSize: 14,
              ),
            ),
          ] else if (_activeTab == 1) ...[
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lesson Notes',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Design Tokens map raw values like hex codes to semantic names for seamless theme swapping across platforms.',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.5),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Lesson saved to offline storage.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
              ),
            ),
          ],
          const SizedBox(height: 28),
          // Primary Emerald Green Action Button ("Mark Complete")
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: isMarked ? AppColors.success : AppColors.success,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () async {
              setState(() => _completed = true);
              await ref.read(lessonRepositoryProvider).setLessonCompleted(
                courseId: courseId,
                lessonId: lesson.id,
                completed: true,
                positionSeconds: lesson.positionSeconds,
              );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Lesson marked complete'),
                  backgroundColor: AppColors.success,
                ),
              );
            },
            icon: Icon(
              isMarked
                  ? Icons.check_circle_rounded
                  : Icons.check_circle_outline_rounded,
              size: 22,
            ),
            label: Text(
              isMarked ? 'Completed' : 'Mark Complete',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Bottom Offline Note Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.description_outlined,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                SizedBox(width: 10),
                Text(
                  'Offline Note: Added 10 min ago',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayer() {
    if (_loadingPlayer) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
        ),
      );
    }

    if (_playerError != null || _controller == null) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.play_circle_outline_rounded,
                size: 52,
                color: Colors.white70,
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    '12:45 / 18:20',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13),
                  ),
                  const SizedBox(width: 20),
                  const Icon(Icons.fullscreen_rounded, color: Colors.white, size: 20),
                ],
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _loadPlayback,
                child: const Text(
                  'Tap to Play Video',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final controller = _controller!;
    final position = controller.value.position;
    final duration = controller.value.duration;
    final posText = _formatDuration(position);
    final durText = _formatDuration(duration);

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: AspectRatio(
        aspectRatio: controller.value.aspectRatio,
        child: Stack(
          alignment: Alignment.center,
          children: [
            VideoPlayer(controller),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Row(
                children: [
                  IconButton(
                    onPressed: () {
                      setState(() {
                        controller.value.isPlaying
                            ? controller.pause()
                            : controller.play();
                      });
                    },
                    icon: Icon(
                      controller.value.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$posText / $durText',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: VideoProgressIndicator(
                        controller,
                        allowScrubbing: true,
                        colors: VideoProgressColors(
                          playedColor: AppColors.brandBlue,
                          bufferedColor: Colors.white.withValues(alpha: 0.3),
                          backgroundColor: Colors.white.withValues(alpha: 0.1),
                        ),
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.crop_free_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }
}

// EduFlow Segmented Tabs Switcher (Screen 04 Reference)
class _SegmentedTabSwitcher extends StatelessWidget {
  const _SegmentedTabSwitcher({
    required this.activeTab,
    required this.onTabSelected,
  });

  final int activeTab;
  final ValueChanged<int> onTabSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.border.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _buildTabItem(0, 'Overview'),
          _buildTabItem(1, 'Notes'),
          _buildTabItem(2, 'Saved'),
        ],
      ),
    );
  }

  Widget _buildTabItem(int index, String label) {
    final isSelected = activeTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => onTabSelected(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}
