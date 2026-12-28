import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
        appBar: AppBar(),
        body: const Center(
          child: Text('Lesson details are not available on this device.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(lesson.title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildPlayer(),
          const SizedBox(height: 24),
          Text(
            lesson.title,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Text(
            lesson.content?.isNotEmpty == true
                ? lesson.content!
                : 'Review this lesson, take notes, and mark it complete when '
                    'you have finished.',
            style: const TextStyle(
              color: AppColors.textSecondary,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 28),
          FilledButton.icon(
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
                const SnackBar(content: Text('Lesson marked complete')),
              );
            },
            icon: Icon(
              _completed || lesson.isCompleted
                  ? Icons.check_circle_rounded
                  : Icons.check_circle_outline_rounded,
            ),
            label: Text(
              _completed || lesson.isCompleted
                  ? 'Completed'
                  : 'Mark lesson complete',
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
            color: const Color(0xFF111827),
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
            color: const Color(0xFF111827),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 44,
                color: Colors.white70,
              ),
              const SizedBox(height: 10),
              const Text(
                'Playback is unavailable right now.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white),
              ),
              TextButton(
                onPressed: _loadPlayback,
                child: const Text(
                  'Retry',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final controller = _controller!;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: AspectRatio(
        aspectRatio: controller.value.aspectRatio,
        child: Stack(
          alignment: Alignment.center,
          children: [
            VideoPlayer(controller),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: VideoProgressIndicator(
                controller,
                allowScrubbing: true,
                padding: const EdgeInsets.all(8),
              ),
            ),
            IconButton(
              iconSize: 64,
              color: Colors.white,
              onPressed: () {
                setState(() {
                  controller.value.isPlaying
                      ? controller.pause()
                      : controller.play();
                });
              },
              icon: Icon(
                controller.value.isPlaying
                    ? Icons.pause_circle_filled_rounded
                    : Icons.play_circle_fill_rounded,
              ),
            ),
          ],
        ),
      ),
    );
  }
}