import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/course.dart';
import '../providers/course_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/course_form_sheet.dart';
import 'course_detail_screen.dart';

/// Displays all courses and allows creating, editing, deleting, and opening them.
class CoursesScreen extends StatelessWidget {
  const CoursesScreen({super.key});

  Future<void> _openCreateCourse(BuildContext context) async {
    final result = await CourseFormSheet.show(context);
    if (result == null || !context.mounted) return;

    await context.read<CourseProvider>().createCourse(
          name: result.name,
          mode: result.mode,
          languageCode: result.languageCode,
          description: result.description,
        );

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('“${result.name}” dersi oluşturuldu.')),
      );
    }
  }

  Future<void> _openEditCourse(BuildContext context, Course course) async {
    final result = await CourseFormSheet.show(
      context,
      initialCourse: course,
    );
    if (result == null || !context.mounted) return;

    final updated = course.copyWith(
      name: result.name,
      mode: result.mode,
      languageCode: result.languageCode,
      clearLanguageCode: result.mode == CourseMode.general,
      description: result.description,
      clearDescription: result.description == null,
    );

    await context.read<CourseProvider>().updateCourse(updated);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('“${result.name}” güncellendi.')),
      );
    }
  }

  Future<void> _confirmDeleteCourse(BuildContext context, Course course) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dersi Sil'),
        content: Text(
          '“${course.name}” dersi ve bu derse ait tüm konular, kartlar ve çalışma geçmişi silinecek. Devam etmek istiyor musun?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirmed == true && course.id != null && context.mounted) {
      await context.read<CourseProvider>().deleteCourse(course.id!);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('“${course.name}” silindi.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final courseProvider = context.watch<CourseProvider>();
    final courses = courseProvider.courses;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dersler'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: () => _openCreateCourse(context),
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text('Yeni Ders'),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<CourseProvider>().loadAll(),
        child: courseProvider.isLoading && courses.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : courses.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppTheme.pagePadding),
                    children: [
                      const SizedBox(height: 48),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: colorScheme.primary.withAlpha(24),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Icon(
                                  Icons.school_outlined,
                                  size: 32,
                                  color: colorScheme.primary,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'İlk dersini oluştur',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Dil öğrenimi veya genel dersler için ayrı profiller oluşturup çalışma notlarını düzenli tutabilirsin.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  height: 1.45,
                                ),
                              ),
                              const SizedBox(height: 20),
                              FilledButton.icon(
                                onPressed: () => _openCreateCourse(context),
                                icon: const Icon(Icons.add_rounded),
                                label: const Text('Yeni Ders Oluştur'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppTheme.pagePadding,
                      AppTheme.pagePadding,
                      AppTheme.pagePadding,
                      96,
                    ),
                    itemCount: courses.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = courses[index];
                      return _CourseCard(
                        item: item,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  CourseDetailScreen(course: item.course),
                            ),
                          );
                        },
                        onEdit: () => _openEditCourse(context, item.course),
                        onDelete: () =>
                            _confirmDeleteCourse(context, item.course),
                      );
                    },
                  ),
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({
    required this.item,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final CourseWithStats item;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final course = item.course;
    final isLanguage = course.isLanguageMode;

    final badgeLabel = isLanguage
        ? '${course.mode.displayLabel} · ${course.languageDisplayName}'
        : course.mode.displayLabel;

    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withAlpha(24),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isLanguage
                          ? Icons.translate_rounded
                          : Icons.auto_stories_rounded,
                      color: colorScheme.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          course.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          badgeLabel,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Ders seçenekleri',
                    onSelected: (value) {
                      if (value == 'edit') onEdit();
                      if (value == 'delete') onDelete();
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 18),
                            SizedBox(width: 8),
                            Text('Düzenle'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline_rounded, size: 18),
                            SizedBox(width: 8),
                            Text('Sil'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (course.description != null &&
                  course.description!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  course.description!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(
                    Icons.folder_outlined,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${item.topicCount} konu',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    Icons.style_outlined,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${item.cardCount} kart',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  if (item.dueCardCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withAlpha(24),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${item.dueCardCount} tekrar bekliyor',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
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
}
