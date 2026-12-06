import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/study_card.dart';
import '../models/study_item.dart';
import '../providers/course_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_theme.dart';
import 'study_session_screen.dart';
import 'weak_points_screen.dart';

/// Home dashboard tab: streak card, 7-day chain, daily goal progress, smart review CTA, and weak points.
class TodayScreen extends StatelessWidget {
  const TodayScreen({
    super.key,
    required this.onNavigateToTab,
  });

  final ValueChanged<int> onNavigateToTab;

  static const List<String> _weekdayShortTr = [
    'Pzt',
    'Sal',
    'Çar',
    'Per',
    'Cum',
    'Cmt',
    'Paz',
  ];

  static const List<String> _monthNamesTr = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];

  String _formatTodayHeader() {
    final now = DateTime.now();
    final dayName = _weekdayShortTr[now.weekday - 1];
    final monthName = _monthNamesTr[now.month - 1];
    return '${now.day} $monthName, $dayName';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final settings = context.watch<SettingsProvider>();
    final courses = context.watch<CourseProvider>();

    final todayCount = courses.todayStudyCount;
    final dailyGoal = settings.dailyGoal;
    final progress = dailyGoal > 0 ? (todayCount / dailyGoal).clamp(0.0, 1.0) : 0.0;
    final progressPercent = (progress * 100).round();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Bugün'),
            Text(
              _formatTodayHeader(),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<CourseProvider>().loadAll(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          children: [
            if (settings.isLoaded && !settings.hasApiKey) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.warningColor.withAlpha(28),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.key_outlined,
                          color: AppTheme.warningColor,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Gemini API Anahtarı Gerekli',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Notlarını yapay zeka ile analiz etmek için Ayarlar\'dan anahtarını ekleyebilirsin.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => onNavigateToTab(3),
                        child: const Text('Ayarlar'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.sectionSpacing),
            ],

            // Streak Card & 7-Day Activity Chain
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppTheme.warningColor.withAlpha(28),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.local_fire_department_rounded,
                            color: AppTheme.warningColor,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${settings.currentStreak} Günlük Seri',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'En uzun seri: ${settings.longestStreak} gün',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (progress >= 1.0 || settings.isTodayGoalCompleted)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.successColor.withAlpha(24),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Hedef Tamam',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppTheme.successColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _SevenDayChain(
                      activity: courses.last7DaysActivity,
                      completedGoalDates: settings.completedGoalDates,
                      weekdayShortTr: _weekdayShortTr,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppTheme.sectionSpacing),

            // Daily Goal Progress Card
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
                          'Günlük Soru Hedefi',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withAlpha(24),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '%$progressPercent',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: progress),
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) => LinearProgressIndicator(
                          value: value,
                          minHeight: 10,
                          backgroundColor: colorScheme.surfaceContainerLow,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            progress >= 1.0
                                ? AppTheme.successColor
                                : colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      progress >= 1.0
                          ? 'Harika! Bugünkü $dailyGoal soruluk hedefini tamamladın.'
                          : '$todayCount / $dailyGoal soru tamamlandı. Hedef için ${dailyGoal - todayCount} soru kaldı.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppTheme.sectionSpacing),

            // Prominent Smart Daily Review Card
            Container(
              decoration: BoxDecoration(
                color: colorScheme.primary.withAlpha(18),
                borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                border: Border.all(
                  color: colorScheme.primary.withAlpha(70),
                  width: 1.2,
                ),
              ),
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        color: colorScheme.primary,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Günlük Akıllı Tekrar',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: (courses.dueCardsCount > 0
                                  ? colorScheme.primary
                                  : AppTheme.successColor)
                              .withAlpha(28),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          courses.dueCardsCount > 0
                              ? '${courses.dueCardsCount} kart'
                              : 'Güncel',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: courses.dueCardsCount > 0
                                ? colorScheme.primary
                                : AppTheme.successColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    courses.dueCardsCount > 0
                        ? 'Bugün tekrar zamanı gelen ${courses.dueCardsCount} kartın var. Aralıklı tekrar algoritmasıyla kalıcı öğrenmeye devam et.'
                        : (courses.courses.isEmpty
                            ? 'Henüz ders oluşturmadın. Dersler sekmesinden ilk dersini ve çalışma notlarını ekleyerek başlayabilirsin.'
                            : 'Bugün tekrar bekleyen kart kalmadı. Harika gidiyorsun! İstersen Dersler sekmesinden yeni not ekleyebilir veya Karma Sınav çözebilirsin.'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        if (courses.courses.isEmpty ||
                            courses.dueCardsCount == 0) {
                          onNavigateToTab(1);
                          return;
                        }
                        StudySessionScreen.open(
                          context,
                          StudySessionConfig.dailyReview(),
                        );
                      },
                      icon: Icon(
                        courses.dueCardsCount > 0
                            ? Icons.play_arrow_rounded
                            : Icons.menu_book_outlined,
                      ),
                      label: Text(
                        courses.courses.isEmpty
                            ? 'Derslere Git ve Başla'
                            : (courses.dueCardsCount > 0
                                ? 'Günlük Akıllı Tekrarı Başlat (${courses.dueCardsCount})'
                                : 'Derslere Göz At'),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppTheme.sectionSpacing),

            // Weak Points (Hata Defteri) Card
            Card(
              child: InkWell(
                onTap: () async {
                  final courseProvider = context.read<CourseProvider>();
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => const WeakPointsScreen(),
                    ),
                  );
                  await courseProvider.loadAll();
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: (courses.weakItemsCount > 0
                                  ? AppTheme.errorColor
                                  : AppTheme.successColor)
                              .withAlpha(24),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          courses.weakItemsCount > 0
                              ? Icons.bookmark_remove_outlined
                              : Icons.verified_outlined,
                          color: courses.weakItemsCount > 0
                              ? AppTheme.errorColor
                              : AppTheme.successColor,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hata Defteri (Zayıf Noktalar)',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              courses.weakItemsCount > 0
                                  ? '${courses.weakItemsCount} öğe pekiştirilmeyi bekliyor'
                                  : 'Harika gidiyorsun! Şu an zayıf nokta kaydı yok.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: (courses.weakItemsCount > 0
                                  ? AppTheme.errorColor
                                  : AppTheme.successColor)
                              .withAlpha(24),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${courses.weakItemsCount}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: courses.weakItemsCount > 0
                                ? AppTheme.errorColor
                                : AppTheme.successColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SevenDayChain extends StatelessWidget {
  const _SevenDayChain({
    required this.activity,
    required this.completedGoalDates,
    required this.weekdayShortTr,
  });

  final Map<String, int> activity;
  final Set<String> completedGoalDates;
  final List<String> weekdayShortTr;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final now = DateTime.now();

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (index) {
        final date = now.subtract(Duration(days: 6 - index));
        final key = StudyCard.formatDateKey(date);
        final count = activity[key] ?? 0;
        final goalCompleted = completedGoalDates.contains(key);
        final hasActivity = count > 0 || goalCompleted;
        final isToday = index == 6;

        final fillColor = goalCompleted
            ? AppTheme.successColor
            : (hasActivity
                ? colorScheme.primary
                : colorScheme.surfaceContainerLow);

        return Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: fillColor,
                border: Border.all(
                  color: isToday
                      ? colorScheme.primary
                      : (hasActivity ? fillColor : colorScheme.outlineVariant),
                  width: isToday ? 1.8 : 1,
                ),
              ),
              child: Center(
                child: hasActivity
                    ? Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: goalCompleted
                            ? Colors.white
                            : colorScheme.onPrimary,
                      )
                    : Text(
                        '${date.day}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isToday
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant,
                          fontWeight:
                              isToday ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              weekdayShortTr[date.weekday - 1],
              style: theme.textTheme.labelSmall?.copyWith(
                color: isToday
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        );
      }),
    );
  }
}
