import 'package:flutter/material.dart';

import '../models/study_item.dart';
import '../theme/app_theme.dart';

/// Correct / wrong feedback panel with the right answer and explanation.
class AnswerFeedbackPanel extends StatelessWidget {
  const AnswerFeedbackPanel({
    super.key,
    required this.feedback,
    this.showGivenAnswer = false,
  });

  final AnswerFeedback feedback;
  final bool showGivenAnswer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final color =
        feedback.isCorrect ? AppTheme.successColor : AppTheme.errorColor;

    final title = feedback.isCorrect
        ? 'Doğru!'
        : (feedback.gaveUp ? 'Sorun değil, birlikte öğrenelim' : 'Yanlış');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withAlpha(22),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withAlpha(110)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                feedback.isCorrect
                    ? Icons.check_circle_rounded
                    : Icons.cancel_rounded,
                color: color,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (!feedback.isCorrect) ...[
            if (showGivenAnswer && feedback.givenAnswer.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Senin cevabın: ${feedback.givenAnswer}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
            ],
            const SizedBox(height: 6),
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'Doğru cevap: '),
                  TextSpan(
                    text: feedback.correctAnswer,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface,
              ),
            ),
          ],
          if (feedback.explanation != null &&
              feedback.explanation!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              feedback.explanation!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ],
          if (feedback.removedFromWeak) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.celebration_rounded,
                  size: 18,
                  color: AppTheme.successColor,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Art arda 2 kez doğru! Hata Defteri\'nden çıkarıldı.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppTheme.successColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Small instruction pill shown above each question.
class InstructionChip extends StatelessWidget {
  const InstructionChip({
    super.key,
    required this.icon,
    required this.label,
    this.isRepeat = false,
  });

  final IconData icon;
  final String label;
  final bool isRepeat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: colorScheme.primary.withAlpha(20),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: colorScheme.primary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (isRepeat)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppTheme.warningColor.withAlpha(26),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'Tekrar',
              style: theme.textTheme.labelMedium?.copyWith(
                color: AppTheme.warningColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}

/// Bottom "Devam" button shown after feedback.
class ContinueButtonBar extends StatelessWidget {
  const ContinueButtonBar({
    super.key,
    required this.onContinue,
    this.isCorrect = true,
  });

  final VoidCallback onContinue;
  final bool isCorrect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: onContinue,
          style: FilledButton.styleFrom(
            backgroundColor: isCorrect ? AppTheme.successColor : null,
            foregroundColor: isCorrect ? Colors.white : null,
          ),
          icon: const Icon(Icons.arrow_forward_rounded),
          label: const Text('Devam'),
        ),
      ),
    );
  }
}
