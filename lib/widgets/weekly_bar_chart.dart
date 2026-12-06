import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/stats_models.dart';
import '../theme/app_theme.dart';

/// Pure-Flutter 7-day solved questions bar chart built with LayoutBuilder and AnimatedContainer.
class WeeklyBarChart extends StatelessWidget {
  const WeeklyBarChart({
    super.key,
    required this.points,
    required this.dailyGoal,
    this.chartHeight = 148,
  });

  final List<DailyActivityPoint> points;
  final int dailyGoal;
  final double chartHeight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final maxCount = points.fold<int>(0, (prev, p) => math.max(prev, p.count));
    final maxScale = math.max(maxCount, math.max(dailyGoal, 5));

    return LayoutBuilder(
      builder: (context, constraints) {
        final goalLineBottom =
            (dailyGoal / maxScale).clamp(0.0, 1.0) * chartHeight;

        return Column(
          children: [
            SizedBox(
              height: chartHeight + 28,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  // Subtle baseline
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      height: 1,
                      color: colorScheme.outlineVariant,
                    ),
                  ),
                  // Daily goal reference line
                  if (dailyGoal > 0)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: goalLineBottom,
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 1,
                              color: AppTheme.successColor.withAlpha(85),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Hedef $dailyGoal',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 10,
                              color: AppTheme.successColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  // 7 animated bars
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: points.map((point) {
                      final ratio =
                          maxScale == 0 ? 0.0 : (point.count / maxScale);
                      final barHeight = point.count == 0
                          ? 6.0
                          : math.max(10.0, ratio * chartHeight);
                      final reachedGoal =
                          dailyGoal > 0 && point.count >= dailyGoal;

                      final barColor = point.count == 0
                          ? colorScheme.outlineVariant.withAlpha(140)
                          : (reachedGoal
                              ? AppTheme.successColor
                              : (point.isToday
                                  ? colorScheme.primary
                                  : colorScheme.primary.withAlpha(185)));

                      return Expanded(
                        child: Tooltip(
                          message:
                              '${point.weekdayLabel}: ${point.count} soru',
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                point.count > 0 ? '${point.count}' : '',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontSize: 11,
                                  fontWeight: point.isToday || reachedGoal
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: reachedGoal
                                      ? AppTheme.successColor
                                      : colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 4),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 420),
                                curve: Curves.easeOutCubic,
                                width: math.min(
                                  28,
                                  (constraints.maxWidth / 7) * 0.52,
                                ),
                                height: barHeight,
                                decoration: BoxDecoration(
                                  color: barColor,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(8),
                                    bottom: Radius.circular(3),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: points.map((point) {
                return Expanded(
                  child: Text(
                    point.weekdayLabel,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: point.isToday
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                      fontWeight:
                          point.isToday ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        );
      },
    );
  }
}
