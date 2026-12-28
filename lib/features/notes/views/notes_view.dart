import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/note_model.dart';
import '../view_models/notes_view_model.dart';

class NotesView extends ConsumerStatefulWidget {
  const NotesView({super.key});

  @override
  ConsumerState<NotesView> createState() => _NotesViewState();
}

class _NotesViewState extends ConsumerState<NotesView> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      if (mounted) {
        setState(() {
          _searchQuery = _searchController.text.trim().toLowerCase();
        });
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notes = ref.watch(notesViewModelProvider);

    return SafeArea(
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                // Header Title (EduFlow Screen 05 Reference)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'My Learning Notes',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 22,
                        ),
                  ),
                ),
                const SizedBox(height: 16),
                // Search Input Field
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    controller: _searchController,
                    style: const TextStyle(fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Search notes...',
                      prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textMuted, size: 20),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () => _searchController.clear(),
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // All Notes Section Header
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'All Notes',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                // Notes List
                Expanded(
                  child: notes.when(
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (err, stack) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.error_outline_rounded, size: 44, color: AppColors.error),
                            const SizedBox(height: 12),
                            const Text('Notes could not be loaded.', style: TextStyle(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () => ref.refresh(notesViewModelProvider),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    data: (items) {
                      final filtered = _searchQuery.isEmpty
                          ? items
                          : items.where((note) {
                              return note.content.toLowerCase().contains(_searchQuery) ||
                                     note.courseId.toLowerCase().contains(_searchQuery);
                            }).toList();

                      if (filtered.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.note_alt_outlined,
                                  size: 48,
                                  color: AppColors.textMuted,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _searchQuery.isEmpty
                                      ? 'Capture your learning'
                                      : 'No notes found',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _searchQuery.isEmpty
                                      ? 'Save key ideas and revise them anytime, even offline.'
                                      : 'Try searching for a different keyword.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final note = filtered[index];
                          return _EduFlowNoteCard(
                            note: note,
                            onEdit: () => _showNoteDialog(context, ref, note: note),
                            onDelete: () {
                              ref.read(notesViewModelProvider.notifier).delete(note.id);
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
            // Floating Action Button ("+ Add Note")
            Positioned(
              right: 20,
              bottom: 96,
              child: FloatingActionButton.extended(
                elevation: 4,
                backgroundColor: AppColors.navyButton,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
                onPressed: () => _showNoteDialog(context, ref),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text(
                  'Add Note',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showNoteDialog(
    BuildContext context,
    WidgetRef ref, {
    NoteModel? note,
  }) async {
    final controller = TextEditingController(text: note?.content);
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          note == null ? 'Add Note' : 'Edit Note',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 4,
          maxLines: 8,
          decoration: const InputDecoration(
            hintText: 'Write something worth remembering…',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.navyButton,
              minimumSize: const Size(80, 42),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (!mounted) {
      controller.dispose();
      return;
    }

    if (saved == true && controller.text.trim().isNotEmpty) {
      try {
        if (note == null) {
          await ref.read(notesViewModelProvider.notifier).create(
            courseId: 'ui-ux',
            content: controller.text.trim(),
          );
        } else {
          await ref.read(notesViewModelProvider.notifier).updateNote(
            note.copyWith(
              content: controller.text.trim(),
              updatedAt: DateTime.now(),
            ),
          );
        }
      } catch (_) {
        // Handled safely
      }
    }
    controller.dispose();
  }
}

// EduFlow Note Card (Screen 05 Reference)
class _EduFlowNoteCard extends StatelessWidget {
  const _EduFlowNoteCard({
    required this.note,
    required this.onEdit,
    required this.onDelete,
  });

  final NoteModel note;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final categoryInfo = _getCategoryInfo(note.courseId, note.content);
    final text = note.content.trim();
    final lines = text.split('\n').where((l) => l.trim().isNotEmpty).toList();
    final title = lines.isNotEmpty ? lines.first : 'Untitled Note';
    final body = lines.length > 1 ? lines.sublist(1).join('\n') : null;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: categoryInfo.bgColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      categoryInfo.label,
                      style: TextStyle(
                        color: categoryInfo.textColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        onEdit();
                      } else if (value == 'delete') {
                        onDelete();
                      }
                    },
                    icon: const Icon(Icons.more_vert_rounded, size: 18, color: AppColors.textMuted),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  height: 1.3,
                ),
              ),
              if (body != null && body.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatTimeAgo(note.updatedAt),
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF59E0B),
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  _CategoryTagInfo _getCategoryInfo(String courseId, String content) {
    final lowerContent = content.toLowerCase();
    if (courseId.contains('python') || lowerContent.contains('python') || lowerContent.contains('loop') || lowerContent.contains('code')) {
      return const _CategoryTagInfo(
        label: 'Python',
        bgColor: AppColors.blueTagBg,
        textColor: AppColors.blueTagText,
      );
    } else if (courseId.contains('ui') || lowerContent.contains('design') || lowerContent.contains('token') || lowerContent.contains('architecture')) {
      return const _CategoryTagInfo(
        label: 'UI/UX Design',
        bgColor: AppColors.purpleTagBg,
        textColor: AppColors.purpleTagText,
      );
    }
    return const _CategoryTagInfo(
      label: 'General',
      bgColor: AppColors.greenTagBg,
      textColor: AppColors.greenTagText,
    );
  }

  String _formatTimeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.isNegative || diff.inSeconds < 60) {
      return 'Just now';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes} min ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} hours ago';
    } else {
      return '${diff.inDays} days ago';
    }
  }
}

class _CategoryTagInfo {
  const _CategoryTagInfo({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  final String label;
  final Color bgColor;
  final Color textColor;
}
