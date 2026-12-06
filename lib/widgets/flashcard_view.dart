import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/course.dart';
import '../models/study_card.dart';
import '../services/srs_service.dart';
import '../theme/app_theme.dart';
import 'article_badge.dart';
import 'tts_button.dart';

/// Flip-able flashcard with TTS (Language Mode) and Zor / Orta / Kolay SM-2 rating buttons.
class FlashcardView extends StatefulWidget {
  const FlashcardView({
    super.key,
    required this.card,
    required this.course,
    required this.onRate,
    this.isBusy = false,
    this.isRepeat = false,
    this.srsService = const SrsService(),
  });

  final StudyCard card;
  final Course? course;
  final ValueChanged<int> onRate;
  final bool isBusy;
  final bool isRepeat;
  final SrsService srsService;

  @override
  State<FlashcardView> createState() => _FlashcardViewState();
}

class _FlashcardViewState extends State<FlashcardView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipController;
  bool _revealed = false;
  bool _rated = false;

  bool get _isLanguage => widget.course?.isLanguageMode ?? false;
  String? get _languageCode => widget.course?.languageCode;

  String get _frontWithArticle {
    final card = widget.card;
    if (_isLanguage && card.hasArticle) {
      return '${card.article!.trim().toLowerCase()} ${card.front}';
    }
    return card.front;
  }

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  void _toggleFlip() {
    if (_flipController.isAnimating) return;
    if (_flipController.value < 0.5) {
      _flipController.forward();
    } else {
      _flipController.reverse();
    }
    if (!_revealed) setState(() => _revealed = true);
  }

  void _rate(int quality) {
    if (_rated || widget.isBusy) return;
    setState(() => _rated = true);
    widget.onRate(quality);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: GestureDetector(
              onTap: _toggleFlip,
              child: AnimatedBuilder(
                animation: _flipController,
                builder: (context, _) {
                  final t = Curves.easeInOut.transform(_flipController.value);
                  final angle = t * math.pi;
                  final showBack = angle > math.pi / 2;
                  final face = showBack
                      ? Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.rotationY(math.pi),
                          child: _buildFace(context, isBack: true),
                        )
                      : _buildFace(context, isBack: false);

                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0012)
                      ..rotateY(angle),
                    child: face,
                  );
                },
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: _revealed
                ? _buildRatingButtons(context)
                : SizedBox(
                    key: const ValueKey('flip'),
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _toggleFlip,
                      icon: const Icon(Icons.flip_rounded),
                      label: const Text('Kartı Çevir'),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildFace(BuildContext context, {required bool isBack}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isBack
              ? colorScheme.primary.withAlpha(90)
              : colorScheme.outlineVariant,
          width: isBack ? 1.4 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: 14,
            left: 16,
            child: Text(
              isBack ? 'ARKA YÜZ' : 'ÖN YÜZ',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (widget.isRepeat)
            Positioned(
              top: 10,
              right: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.warningColor.withAlpha(26),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Tekrar',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppTheme.warningColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
              child: isBack ? _buildBack(context) : _buildFront(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFront(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final card = widget.card;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_isLanguage && card.hasArticle) ...[
          ArticleBadge(article: card.article),
          const SizedBox(height: 12),
        ],
        Text(
          card.front,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: _isLanguage && card.hasArticle
                ? AppTheme.articleColor(card.article)
                : colorScheme.onSurface,
          ),
        ),
        if (_isLanguage) ...[
          const SizedBox(height: 16),
          TtsButton(text: _frontWithArticle, languageCode: _languageCode),
        ],
        const SizedBox(height: 20),
        Text(
          'Çevirmek için karta dokun',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildBack(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final card = widget.card;
    final plural = card.pluralOrForm?.trim();
    final example = card.exampleSentence?.trim();
    final note = card.extraNote?.trim();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isLanguage && card.hasArticle) ...[
              ArticleBadge(article: card.article, compact: true),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                card.front,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          card.back,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (_isLanguage && plural != null && plural.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: colorScheme.primary.withAlpha(20),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              plural,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
        if (example != null && example.isNotEmpty) ...[
          const SizedBox(height: 16),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  '“$example”',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontStyle: FontStyle.italic,
                    color: colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ),
              if (_isLanguage) ...[
                const SizedBox(width: 8),
                TtsButton(
                  text: example,
                  languageCode: _languageCode,
                  size: 18,
                  tooltip: 'Örnek cümleyi dinle',
                ),
              ],
            ],
          ),
        ],
        if (note != null && note.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            note,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildRatingButtons(BuildContext context) {
    final srs = widget.srsService;
    final card = widget.card;
    final disabled = widget.isBusy || _rated;

    return Row(
      key: const ValueKey('rating'),
      children: [
        Expanded(
          child: _RatingButton(
            label: 'Zor',
            hint: SrsService.formatInterval(
              srs.previewIntervalDays(card, SrsService.qualityHard),
            ),
            color: AppTheme.errorColor,
            onTap: disabled ? null : () => _rate(SrsService.qualityHard),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _RatingButton(
            label: 'Orta',
            hint: SrsService.formatInterval(
              srs.previewIntervalDays(card, SrsService.qualityMedium),
            ),
            color: AppTheme.warningColor,
            onTap: disabled ? null : () => _rate(SrsService.qualityMedium),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _RatingButton(
            label: 'Kolay',
            hint: SrsService.formatInterval(
              srs.previewIntervalDays(card, SrsService.qualityEasy),
            ),
            color: AppTheme.successColor,
            onTap: disabled ? null : () => _rate(SrsService.qualityEasy),
          ),
        ),
      ],
    );
  }
}

class _RatingButton extends StatelessWidget {
  const _RatingButton({
    required this.label,
    required this.hint,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String hint;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = onTap != null;

    return Material(
      color: color.withAlpha(enabled ? 26 : 12),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withAlpha(enabled ? 120 : 50)),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                hint,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
