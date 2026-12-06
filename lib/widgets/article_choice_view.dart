import 'package:flutter/material.dart';

import '../models/course.dart';
import '../models/study_item.dart';
import '../services/answer_checker.dart';
import '../theme/app_theme.dart';
import 'answer_feedback_panel.dart';
import 'article_badge.dart';
import 'tts_button.dart';

/// Quick der / die / das selection for German noun cards.
class ArticleChoiceView extends StatelessWidget {
  const ArticleChoiceView({
    super.key,
    required this.item,
    required this.course,
    required this.feedback,
    required this.onSelect,
    required this.onContinue,
    this.isBusy = false,
  });

  final StudyItem item;
  final Course? course;
  final AnswerFeedback? feedback;
  final ValueChanged<String> onSelect;
  final VoidCallback onContinue;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final answered = feedback != null;
    final card = item.card;
    final meaning = card?.back.trim();

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppTheme.pagePadding),
            children: [
              InstructionChip(
                icon: Icons.label_outline_rounded,
                label: item.instruction ?? 'Doğru artikeli seç',
                isRepeat: item.isRepeat,
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 32,
                  ),
                  child: Column(
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: answered
                            ? Padding(
                                key: const ValueKey('badge'),
                                padding: const EdgeInsets.only(bottom: 12),
                                child: ArticleBadge(article: item.correctAnswer),
                              )
                            : const SizedBox(
                                key: ValueKey('empty'),
                                height: 0,
                              ),
                      ),
                      Text(
                        item.prompt,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: answered
                              ? AppTheme.articleColor(item.correctAnswer)
                              : colorScheme.onSurface,
                        ),
                      ),
                      if (meaning != null && meaning.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          meaning,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (course?.isLanguageMode ?? false) ...[
                        const SizedBox(height: 14),
                        TtsButton(
                          // Speak without article before answering, so the audio does not reveal it.
                          text: answered
                              ? '${item.correctAnswer} ${item.prompt}'
                              : item.prompt,
                          languageCode: course?.languageCode,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  for (final article in item.options) ...[
                    Expanded(
                      child: _ArticleButton(
                        article: article,
                        state: _stateFor(article),
                        onTap: (answered || isBusy)
                            ? null
                            : () => onSelect(article),
                      ),
                    ),
                    if (article != item.options.last) const SizedBox(width: 10),
                  ],
                ],
              ),
              if (answered) ...[
                const SizedBox(height: 16),
                AnswerFeedbackPanel(feedback: feedback!),
              ],
            ],
          ),
        ),
        if (answered)
          ContinueButtonBar(
            onContinue: onContinue,
            isCorrect: feedback!.isCorrect,
          ),
      ],
    );
  }

  _ArticleButtonState _stateFor(String article) {
    final current = feedback;
    if (current == null) return _ArticleButtonState.idle;
    if (AnswerChecker.matches(article, item.correctAnswer)) {
      return _ArticleButtonState.correct;
    }
    if (AnswerChecker.matches(article, current.givenAnswer)) {
      return _ArticleButtonState.wrong;
    }
    return _ArticleButtonState.dimmed;
  }
}

enum _ArticleButtonState { idle, correct, wrong, dimmed }

class _ArticleButton extends StatelessWidget {
  const _ArticleButton({
    required this.article,
    required this.state,
    required this.onTap,
  });

  final String article;
  final _ArticleButtonState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final baseColor =
        AppTheme.articleColor(article) ?? theme.colorScheme.primary;

    final (Color fill, Color border, IconData? icon) = switch (state) {
      _ArticleButtonState.idle => (
          baseColor.withAlpha(26),
          baseColor.withAlpha(140),
          null,
        ),
      _ArticleButtonState.correct => (
          AppTheme.successColor.withAlpha(36),
          AppTheme.successColor,
          Icons.check_circle_rounded,
        ),
      _ArticleButtonState.wrong => (
          AppTheme.errorColor.withAlpha(30),
          AppTheme.errorColor,
          Icons.cancel_rounded,
        ),
      _ArticleButtonState.dimmed => (
          baseColor.withAlpha(10),
          baseColor.withAlpha(50),
          null,
        ),
    };

    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 72,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border, width: 1.6),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                article,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: state == _ArticleButtonState.dimmed
                      ? baseColor.withAlpha(110)
                      : baseColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (icon != null) ...[
                const SizedBox(width: 6),
                Icon(icon, size: 20, color: border),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
