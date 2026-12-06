import 'package:flutter/material.dart';

import '../models/course.dart';
import '../models/study_item.dart';
import '../services/answer_checker.dart';
import '../theme/app_theme.dart';
import 'answer_feedback_panel.dart';

/// 4-option multiple choice question (AI-generated or derived from cards).
class McqView extends StatelessWidget {
  const McqView({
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

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppTheme.pagePadding),
            children: [
              InstructionChip(
                icon: Icons.list_alt_rounded,
                label: item.instruction ?? 'Doğru seçeneği işaretle',
                isRepeat: item.isRepeat,
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    item.prompt,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ...List.generate(item.options.length, (index) {
                final option = item.options[index];
                final isCorrectOption =
                    AnswerChecker.matches(option, item.correctAnswer);
                final isSelected = answered &&
                    AnswerChecker.matches(option, feedback!.givenAnswer);

                Color borderColor = colorScheme.outlineVariant;
                Color? fillColor = colorScheme.surface;
                IconData? trailingIcon;
                Color? iconColor;

                if (answered) {
                  if (isCorrectOption) {
                    borderColor = AppTheme.successColor;
                    fillColor = AppTheme.successColor.withAlpha(24);
                    trailingIcon = Icons.check_circle_rounded;
                    iconColor = AppTheme.successColor;
                  } else if (isSelected) {
                    borderColor = AppTheme.errorColor;
                    fillColor = AppTheme.errorColor.withAlpha(22);
                    trailingIcon = Icons.cancel_rounded;
                    iconColor = AppTheme.errorColor;
                  }
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: fillColor,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: (answered || isBusy) ? null : () => onSelect(option),
                      borderRadius: BorderRadius.circular(14),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: borderColor,
                            width: answered && (isCorrectOption || isSelected)
                                ? 1.6
                                : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colorScheme.surfaceContainerLow,
                                border: Border.all(
                                  color: colorScheme.outlineVariant,
                                ),
                              ),
                              child: Text(
                                String.fromCharCode(65 + index),
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                option,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  fontWeight: answered && isCorrectOption
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                            if (trailingIcon != null)
                              Icon(trailingIcon, color: iconColor, size: 22),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
              if (answered) ...[
                const SizedBox(height: 6),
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
}
