import 'package:flutter/material.dart';

import '../models/stats_models.dart';
import '../theme/app_theme.dart';

/// Pure-Flutter horizontal stacked bar showing New / Learning / Mastered card distribution.
class MasteryDistributionBar extends StatelessWidget {
  const MasteryDistributionBar({
    super.key,
    required this.distribution,
  });

  final MasteryDistribution distribution;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final newColor = colorScheme.onSurfaceVariant.withAlpha(120);
    final learningColor = colorScheme.primary;
    const masteredColor = AppTheme.successColor;

    final total = distribution.totalCount;

    if (total == 0) {
      return Text(
        'Henüz kart eklenmedi. Dersler sekmesinden not ekleyerek kartlarını oluşturabilirsin.',
        style: theme.textTheme.bodySmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
          height: 1.4,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final fullWidth = constraints.maxWidth;
            final newWidth = fullWidth * distribution.newRatio;
            final learningWidth = fullWidth * distribution.learningRatio;
            final masteredWidth = fullWidth * distribution.masteredRatio;

            return ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: 16,
                width: fullWidth,
                color: colorScheme.surfaceContainerLow,
                child: Row(
                  children: [
                    if (distribution.masteredCount > 0)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOutCubic,
                        width: masteredWidth,
                        color: masteredColor,
                      ),
                    if (distribution.learningCount > 0)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOutCubic,
                        width: learningWidth,
                        color: learningColor,
                      ),
                    if (distribution.newCount > 0)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOutCubic,
                        width: newWidth,
                        color: newColor,
                      ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            _LegendItem(
              color: masteredColor,
              label: 'Ustalaşıldı',
              count: distribution.masteredCount,
              percent: (distribution.masteredRatio * 100).round(),
            ),
            _LegendItem(
              color: learningColor,
              label: 'Öğreniliyor',
              count: distribution.learningCount,
              percent: (distribution.learningRatio * 100).round(),
            ),
            _LegendItem(
              color: newColor,
              label: 'Yeni',
              count: distribution.newCount,
              percent: (distribution.newRatio * 100).round(),
            ),
          ],
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    required this.count,
    required this.percent,
  });

  final Color color;
  final String label;
  final int count;
  final int percent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '$label: ',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          '$count (%$percent)',
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}
