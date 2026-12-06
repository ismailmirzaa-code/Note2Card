import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/course.dart';
import '../models/question.dart';
import '../models/study_card.dart';
import '../models/study_item.dart';
import '../models/topic.dart';
import '../providers/course_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/article_badge.dart';
import '../widgets/tts_button.dart';
import 'study_session_screen.dart';

/// Displays a topic's summary, cards, and study launch actions.
class TopicDetailScreen extends StatefulWidget {
  const TopicDetailScreen({
    super.key,
    required this.course,
    required this.topic,
  });

  final Course course;
  final Topic topic;

  @override
  State<TopicDetailScreen> createState() => _TopicDetailScreenState();
}

class _TopicContent {
  const _TopicContent({
    required this.cards,
    required this.questions,
  });

  final List<StudyCard> cards;
  final List<Question> questions;
}

class _TopicDetailScreenState extends State<TopicDetailScreen> {
  late Future<_TopicContent> _contentFuture;

  @override
  void initState() {
    super.initState();
    _contentFuture = _loadContent();
  }

  Future<_TopicContent> _loadContent() async {
    final topicId = widget.topic.id;
    if (topicId == null) {
      return const _TopicContent(cards: [], questions: []);
    }
    final provider = context.read<CourseProvider>();
    final results = await Future.wait([
      provider.getCardsForTopic(topicId),
      provider.getQuestionsForTopic(topicId),
    ]);
    return _TopicContent(
      cards: results[0] as List<StudyCard>,
      questions: results[1] as List<Question>,
    );
  }

  Future<void> _refresh() async {
    setState(() {
      _contentFuture = _loadContent();
    });
    await _contentFuture;
  }

  Future<void> _startTopicStudy() async {
    final courseId = widget.course.id;
    final topicId = widget.topic.id;
    if (courseId == null || topicId == null) return;

    await StudySessionScreen.open(
      context,
      StudySessionConfig.topicFocus(
        courseId: courseId,
        topicId: topicId,
        topicTitle: widget.topic.title,
      ),
    );
    if (mounted) {
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.topic.title),
      ),
      body: FutureBuilder<_TopicContent>(
        future: _contentFuture,
        builder: (context, snapshot) {
          final content = snapshot.data ??
              const _TopicContent(cards: [], questions: []);
          final cards = content.cards;
          final questions = content.questions;
          final canStudy = cards.isNotEmpty || questions.isNotEmpty;

          return ListView(
            padding: const EdgeInsets.all(AppTheme.pagePadding),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.summarize_outlined,
                            size: 20,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Konu Özeti',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        widget.topic.summary.trim().isEmpty
                            ? 'Bu konu için özet bulunmuyor.'
                            : widget.topic.summary,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.5,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: canStudy ? _startTopicStudy : null,
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(
                  'Konu Odaklı Çalışmayı Başlat (${cards.length} kart · ${questions.length} soru)',
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.course.isLanguageMode
                        ? 'Kelime ve İfade Kartları'
                        : 'Kavram Kartları',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${cards.length} kart',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (cards.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Bu konuya ait henüz kart eklenmemiş.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              else
                ...cards.map(
                  (card) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                if (widget.course.isLanguageMode &&
                                    card.hasArticle) ...[
                                  ArticleBadge(
                                    article: card.article,
                                    compact: true,
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Expanded(
                                  child: Text(
                                    card.front,
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (widget.course.isLanguageMode)
                                  TtsButton(
                                    text: card.hasArticle
                                        ? '${card.article} ${card.front}'
                                        : card.front,
                                    languageCode: widget.course.languageCode,
                                    size: 18,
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
                            if (widget.course.isLanguageMode &&
                                card.pluralOrForm != null &&
                                card.pluralOrForm!.trim().isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                card.pluralOrForm!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            if (widget.course.isLanguageMode &&
                                card.exampleSentence != null &&
                                card.exampleSentence!.trim().isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                '“${card.exampleSentence!}”',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontStyle: FontStyle.italic,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
