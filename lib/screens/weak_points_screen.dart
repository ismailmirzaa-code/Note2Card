import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/course.dart';
import '../models/question.dart';
import '../models/study_card.dart';
import '../models/study_item.dart';
import '../providers/course_provider.dart';
import '../services/weak_tracker.dart';
import '../theme/app_theme.dart';
import '../widgets/article_badge.dart';
import '../widgets/tts_button.dart';
import 'study_session_screen.dart';

class _WeakPointsData {
  const _WeakPointsData({
    required this.cards,
    required this.questions,
    required this.courses,
  });

  final List<StudyCard> cards;
  final List<Question> questions;
  final Map<int, Course> courses;

  int get totalCount => cards.length + questions.length;
}

/// Lists weak cards & questions (Hata Defteri) and launches focused weak-points practice.
class WeakPointsScreen extends StatefulWidget {
  const WeakPointsScreen({super.key});

  @override
  State<WeakPointsScreen> createState() => _WeakPointsScreenState();
}

class _WeakPointsScreenState extends State<WeakPointsScreen> {
  late Future<_WeakPointsData> _dataFuture;

  @override
  void initState() {
    super.initState();
    _dataFuture = _load();
  }

  Future<_WeakPointsData> _load() async {
    final provider = context.read<CourseProvider>();
    final results = await Future.wait([
      provider.getWeakCards(),
      provider.getWeakQuestions(),
      provider.getCourseMap(),
    ]);

    return _WeakPointsData(
      cards: results[0] as List<StudyCard>,
      questions: results[1] as List<Question>,
      courses: results[2] as Map<int, Course>,
    );
  }

  Future<void> _refresh() async {
    setState(() {
      _dataFuture = _load();
    });
    await _dataFuture;
  }

  Future<void> _startWeakReview() async {
    await StudySessionScreen.open(
      context,
      StudySessionConfig.weakReview(),
    );
    if (mounted) {
      await _refresh();
    }
  }

  Future<void> _removeCard(StudyCard card) async {
    await context.read<CourseProvider>().removeCardFromWeak(card);
    if (!mounted) return;
    await _refresh();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('“${card.front}” listeden çıkarıldı.')),
    );
  }

  Future<void> _removeQuestion(Question question) async {
    await context.read<CourseProvider>().removeQuestionFromWeak(question);
    if (!mounted) return;
    await _refresh();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Soru Hata Defteri\'nden çıkarıldı.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hata Defteri'),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<_WeakPointsData>(
          future: _dataFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final data = snapshot.data ??
                const _WeakPointsData(
                  cards: [],
                  questions: [],
                  courses: {},
                );

            if (data.totalCount == 0) {
              return ListView(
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
                              color: AppTheme.successColor.withAlpha(24),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Icon(
                              Icons.verified_rounded,
                              size: 34,
                              color: AppTheme.successColor,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Hata defterin tertemiz!',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Yanlış cevapladığın kartlar ve sorular otomatik olarak burada toplanır. Aynı öğeyi art arda ${WeakTracker.clearStreak} kez doğru bildiğinde listeden çıkar.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppTheme.pagePadding),
              children: [
                // Summary & CTA
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.errorColor.withAlpha(16),
                    borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                    border: Border.all(
                      color: AppTheme.errorColor.withAlpha(70),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${data.totalCount} zayıf nokta bekliyor',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Bir öğeyi bu modda art arda ${WeakTracker.clearStreak} kez doğru bildiğinde listeden otomatik olarak çıkarılır.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _startWeakReview,
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Zayıf Noktalara Çalış'),
                        ),
                      ),
                    ],
                  ),
                ),

                if (data.cards.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    'Kartlar (${data.cards.length})',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...data.cards.map((card) {
                    final course = data.courses[card.courseId];
                    final isLanguage = course?.isLanguageMode ?? false;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Wrap(
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        if (isLanguage && card.hasArticle)
                                          ArticleBadge(
                                            article: card.article,
                                            compact: true,
                                          ),
                                        Text(
                                          card.front,
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isLanguage)
                                    TtsButton(
                                      text: card.hasArticle
                                          ? '${card.article} ${card.front}'
                                          : card.front,
                                      languageCode: course?.languageCode,
                                      size: 18,
                                    ),
                                  IconButton(
                                    tooltip: 'Listeden çıkar',
                                    visualDensity: VisualDensity.compact,
                                    icon: Icon(
                                      Icons.check_circle_outline_rounded,
                                      size: 20,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                    onPressed: () => _removeCard(card),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                card.back,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  if (course != null)
                                    _MetaPill(label: course.name),
                                  _MetaPill(
                                    label: '${card.wrongCount} hata',
                                    color: AppTheme.errorColor,
                                  ),
                                  _MetaPill(
                                    label:
                                        'Seri: ${card.weakStreak}/${WeakTracker.clearStreak}',
                                    color: card.weakStreak > 0
                                        ? AppTheme.successColor
                                        : colorScheme.onSurfaceVariant,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],

                if (data.questions.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    'Sorular (${data.questions.length})',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...data.questions.map((question) {
                    final course = data.courses[question.courseId];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      question.prompt,
                                      style:
                                          theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Listeden çıkar',
                                    visualDensity: VisualDensity.compact,
                                    icon: Icon(
                                      Icons.check_circle_outline_rounded,
                                      size: 20,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                    onPressed: () => _removeQuestion(question),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Doğru cevap: ${question.correctAnswer}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppTheme.successColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  if (course != null)
                                    _MetaPill(label: course.name),
                                  _MetaPill(
                                    label: '${question.wrongCount} hata',
                                    color: AppTheme.errorColor,
                                  ),
                                  _MetaPill(
                                    label:
                                        'Seri: ${question.weakStreak}/${WeakTracker.clearStreak}',
                                    color: question.weakStreak > 0
                                        ? AppTheme.successColor
                                        : colorScheme.onSurfaceVariant,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
                const SizedBox(height: 24),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.label,
    this.color,
  });

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveColor = color ?? theme.colorScheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: effectiveColor.withAlpha(20),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: effectiveColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
