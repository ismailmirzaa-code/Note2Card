import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Displays a color-coded German article badge (`der`, `die`, `das`).
class ArticleBadge extends StatelessWidget {
  const ArticleBadge({
    super.key,
    required this.article,
    this.compact = false,
  });

  final String? article;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final trimmed = article?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return const SizedBox.shrink();
    }

    final color = AppTheme.articleColor(trimmed) ??
        Theme.of(context).colorScheme.primary;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withAlpha(28),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withAlpha(90), width: 1),
      ),
      child: Text(
        trimmed.toLowerCase(),
        style: TextStyle(
          color: color,
          fontSize: compact ? 12 : 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
