import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/stats_models.dart';
import '../models/study_card.dart';
import '../models/study_item.dart';
import '../providers/course_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/mastery_distribution_bar.dart';
import '../widgets/weekly_bar_chart.dart';
import 'study_session_screen.dart';

/// Statistics tab with pure-Flutter charts, KPI cards, mastery breakdown, and topic accuracy.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  static const List<String> _weekdayShortTr = [
    'Pzt',
    'Sal',
    'Çar',
    'Per',
    'Cum',
    'Cmt',
    'Paz',
  ];

  List<DailyActivityPoint> _buildLast7DaysPoints(Map<String, int> activity) {
    final now = DateTime.now();
    return List.generate(7, (index) {
      final date = now.subtract(Duration(days: 6 - index));
      final key = StudyCard.formatDateKey(date);
      return DailyActivityPoint(
        date: date,
        dateKey: key,
        weekdayLabel: _weekdayShortTr[date.weekday - 1],
        count: activity[key] ?? 0,
        isToday: index == 6,
      );
    });
  }

  Color _accuracyColor(double accuracy) {
    if (accuracy >= 80) return AppTheme.successColor;
    if (accuracy >= 60) return AppTheme.warningColor;
    return AppTheme.errorColor;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final courses = context.watch<CourseProvider>();
    final settings = context.watch<SettingsProvider>();

    final accuracyText = courses.totalStudyLogs == 0
        ? '-'
        : '%${courses.overallAccuracy.round()}';
    final weeklyPoints = _buildLast7DaysPoints(courses.last7DaysActivity);
    final weeklyTotal = weeklyPoints.fold<int>(0, (sum, p) => sum + p.count);
    final topicStats = courses.topicPerformances;

    return Scaffold(
      appBar: AppBar(
        title: const Text('İstatistik'),
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<CourseProvider>().loadAll(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          children: [
            // KPI Summary Cards
            Row(
              children: [
                Expanded(
                  child: _KpiCard(
                    icon: Icons.style_outlined,
                    iconColor: colorScheme.primary,
                    label: 'Öğrenilen Kart',
                    value: '${courses.learnedCardsCount}',
                    subtitle: 'Toplam ${courses.totalCardsCount} kart',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _KpiCard(
                    icon: Icons.local_fire_department_rounded,
                    iconColor: AppTheme.warningColor,
                    label: 'Mevcut / En Uzun Seri',
                    value: '${settings.currentStreak} / ${settings.longestStreak}',
                    subtitle: 'günlük seri',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _KpiCard(
              icon: Icons.verified_outlined,
              iconColor: AppTheme.successColor,
              label: 'Genel Doğruluk Oranı',
              value: accuracyText,
              subtitle: courses.totalStudyLogs == 0
                  ? 'İlk çalışma oturumunu tamamladığında doğruluk oranın burada hesaplanır.'
                  : '${courses.correctStudyLogs} / ${courses.totalStudyLogs} doğru yanıt',
            ),

            const SizedBox(height: AppTheme.sectionSpacing),

            // Last 7 Days Bar Chart (Pure Flutter)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Son 7 Gün Çözülen Soru',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withAlpha(22),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$weeklyTotal soru',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    WeeklyBarChart(
                      points: weeklyPoints,
                      dailyGoal: settings.dailyGoal,
                    ),
                    if (weeklyTotal == 0) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Son 7 günde henüz soru çözülmedi. Günlük Akıllı Tekrar ile grafiğini doldurmaya başla.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppTheme.sectionSpacing),

            // Card Mastery Distribution (Pure Flutter)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Kart Ustalık Dağılımı',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${courses.masteryDistribution.totalCount} kart',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    MasteryDistributionBar(
                      distribution: courses.masteryDistribution,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppTheme.sectionSpacing),

            // Topic-based Accuracy (Weakest First)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Konu Bazlı Başarı',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (topicStats.isNotEmpty)
                  Text(
                    'Zayıf konular üstte',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),

            if (topicStats.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.insights_outlined,
                        size: 38,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Henüz konu başarısı oluşmadı',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Bir konuda soru çözdüğünde başarı yüzdelerin burada listelenir; en çok zorlandığın konular otomatik olarak en üstte gösterilir.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...topicStats.map((topic) {
                final accuracy = topic.accuracyPercent;
                final percentText = '%${accuracy.round()}';
                final accent = _accuracyColor(accuracy);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: InkWell(
                      onTap: () {
                        StudySessionScreen.open(
                          context,
                          StudySessionConfig.topicFocus(
                            courseId: topic.courseId,
                            topicId: topic.topicId,
                            topicTitle: topic.topicTitle,
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        topic.topicTitle,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${topic.courseName} · ${topic.correctAttempts}/${topic.totalAttempts} doğru',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accent.withAlpha(24),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    percentText,
                                    style:
                                        theme.textTheme.labelMedium?.copyWith(
                                      color: accent,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 20,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                return ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: Container(
                                    height: 7,
                                    width: constraints.maxWidth,
                                    color: colorScheme.surfaceContainerLow,
                                    alignment: Alignment.centerLeft,
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 400),
                                      curve: Curves.easeOutCubic,
                                      width: constraints.maxWidth *
                                          (accuracy / 100).clamp(0.0, 1.0),
                                      color: accent,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconColor.withAlpha(24),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
