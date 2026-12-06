import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/course.dart';
import '../models/note_analysis_result.dart';
import '../models/question.dart';
import '../providers/course_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/article_badge.dart';
import '../widgets/draft_card_editor_sheet.dart';
import '../widgets/draft_question_editor_sheet.dart';

/// Preview and edit screen shown after Gemini analysis and before persisting to SQLite.
class NotePreviewScreen extends StatefulWidget {
  const NotePreviewScreen({
    super.key,
    required this.course,
    required this.initialResult,
    this.rawNote,
  });

  final Course course;
  final NoteAnalysisResult initialResult;
  final String? rawNote;

  @override
  State<NotePreviewScreen> createState() => _NotePreviewScreenState();
}

class _NotePreviewScreenState extends State<NotePreviewScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _summaryController;
  late List<DraftCard> _cards;
  late List<DraftQuestion> _questions;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _titleController =
        TextEditingController(text: widget.initialResult.topicTitle);
    _summaryController =
        TextEditingController(text: widget.initialResult.summary);
    _cards = List<DraftCard>.from(widget.initialResult.cards);
    _questions = List<DraftQuestion>.from(widget.initialResult.questions);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _summaryController.dispose();
    super.dispose();
  }

  Future<void> _addOrEditCard({int? index}) async {
    final result = await DraftCardEditorSheet.show(
      context,
      course: widget.course,
      initialCard: index == null ? null : _cards[index],
    );
    if (result == null || !mounted) return;

    setState(() {
      if (index == null) {
        _cards.add(result);
      } else {
        _cards[index] = result;
      }
    });
  }

  void _deleteCard(int index) {
    final removed = _cards[index];
    setState(() => _cards.removeAt(index));

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('“${removed.front}” kartı kaldırıldı.'),
          action: SnackBarAction(
            label: 'Geri Al',
            onPressed: () {
              if (!mounted) return;
              setState(() {
                _cards.insert(index.clamp(0, _cards.length), removed);
              });
            },
          ),
        ),
      );
  }

  Future<void> _addOrEditQuestion({int? index}) async {
    final result = await DraftQuestionEditorSheet.show(
      context,
      initialQuestion: index == null ? null : _questions[index],
    );
    if (result == null || !mounted) return;

    setState(() {
      if (index == null) {
        _questions.add(result);
      } else {
        _questions[index] = result;
      }
    });
  }

  void _deleteQuestion(int index) {
    final removed = _questions[index];
    setState(() => _questions.removeAt(index));

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Soru kaldırıldı.'),
          action: SnackBarAction(
            label: 'Geri Al',
            onPressed: () {
              if (!mounted) return;
              setState(() {
                _questions.insert(index.clamp(0, _questions.length), removed);
              });
            },
          ),
        ),
      );
  }

  Future<void> _saveToDatabase() async {
    final courseId = widget.course.id;
    if (courseId == null) return;

    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen bir konu başlığı girin.')),
      );
      return;
    }

    if (_cards.isEmpty && _questions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kaydetmek için en az 1 kart veya 1 soru bulunmalıdır.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final finalResult = NoteAnalysisResult(
        topicTitle: title,
        summary: _summaryController.text.trim(),
        cards: _cards,
        questions: _questions,
      );

      await context.read<CourseProvider>().saveAnalyzedTopic(
            courseId: courseId,
            analysis: finalResult,
            rawNote: widget.rawNote,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '“$title” kaydedildi (${_cards.length} kart, ${_questions.length} soru).',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kaydederken hata oluştu: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isLanguageMode = widget.course.isLanguageMode;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Önizleme ve Düzenleme'),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(
              top: BorderSide(color: colorScheme.outlineVariant, width: 1),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.course.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${_cards.length} kart · ${_questions.length} soru',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: _isSaving ? null : _saveToDatabase,
                icon: _isSaving
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.onPrimary,
                        ),
                      )
                    : const Icon(Icons.check_rounded, size: 18),
                label: Text(_isSaving ? 'Kaydediliyor...' : 'Kaydet'),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        children: [
          // Info banner
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.primary.withAlpha(18),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colorScheme.primary.withAlpha(60)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.edit_note_rounded,
                  color: colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Veriler henüz kaydedilmedi. Kart ve soruları gözden geçirip düzenledikten sonra “Kaydet” butonuna dokun.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurface,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Topic title & summary
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Konu Bilgileri',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _titleController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Konu Başlığı',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _summaryController,
                    maxLines: 6,
                    minLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Konu Özeti',
                      alignLabelWithHint: true,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Cards header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Kartlar (${_cards.length})',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              TextButton.icon(
                onPressed: () => _addOrEditCard(),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Kart Ekle'),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (_cards.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Hiç kart bulunmuyor. İstersen “Kart Ekle” ile manuel kart ekleyebilirsin.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            ...List.generate(_cards.length, (index) {
              final card = _cards[index];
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
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  if (isLanguageMode && card.hasArticle)
                                    ArticleBadge(
                                      article: card.article,
                                      compact: true,
                                    ),
                                  Text(
                                    card.front,
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Kartı düzenle',
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.edit_outlined, size: 19),
                              onPressed: () => _addOrEditCard(index: index),
                            ),
                            IconButton(
                              tooltip: 'Kartı sil',
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                size: 19,
                                color: colorScheme.error,
                              ),
                              onPressed: () => _deleteCard(index),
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
                        if (isLanguageMode &&
                            card.pluralOrForm != null &&
                            card.pluralOrForm!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            card.pluralOrForm!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        if (card.exampleSentence != null &&
                            card.exampleSentence!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            '“${card.exampleSentence!}”',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontStyle: FontStyle.italic,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        if (card.extraNote != null &&
                            card.extraNote!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Not: ${card.extraNote!}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }),

          const SizedBox(height: 20),

          // Questions header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Sorular (${_questions.length})',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              TextButton.icon(
                onPressed: () => _addOrEditQuestion(),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Soru Ekle'),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (_questions.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Hiç soru bulunmuyor. İstersen “Soru Ekle” ile yeni soru ekleyebilirsin.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            ...List.generate(_questions.length, (index) {
              final q = _questions[index];
              final isMcq = q.type == QuestionType.mcq;

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.primary.withAlpha(24),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                isMcq ? 'Çoktan Seçmeli' : 'Boşluk Doldurma',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              tooltip: 'Soruyu düzenle',
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.edit_outlined, size: 19),
                              onPressed: () => _addOrEditQuestion(index: index),
                            ),
                            IconButton(
                              tooltip: 'Soruyu sil',
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                size: 19,
                                color: colorScheme.error,
                              ),
                              onPressed: () => _deleteQuestion(index),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          q.prompt,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (isMcq &&
                            q.options != null &&
                            q.options!.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          ...q.options!.map((opt) {
                            final isCorrect = opt.trim().toLowerCase() ==
                                q.correctAnswer.trim().toLowerCase();
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: isCorrect
                                      ? AppTheme.successColor.withAlpha(24)
                                      : colorScheme.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isCorrect
                                        ? AppTheme.successColor.withAlpha(110)
                                        : colorScheme.outlineVariant,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      isCorrect
                                          ? Icons.check_circle_rounded
                                          : Icons.radio_button_unchecked,
                                      size: 16,
                                      color: isCorrect
                                          ? AppTheme.successColor
                                          : colorScheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        opt,
                                        style:
                                            theme.textTheme.bodyMedium?.copyWith(
                                          fontWeight: isCorrect
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ] else ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.successColor.withAlpha(24),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Cevap: ${q.correctAnswer}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppTheme.successColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                        if (q.explanation != null &&
                            q.explanation!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            q.explanation!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
