import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/study_item.dart';
import '../models/study_log.dart';
import '../providers/course_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/study_session_controller.dart';
import '../services/tts_service.dart';
import '../theme/app_theme.dart';
import '../widgets/article_choice_view.dart';
import '../widgets/fill_blank_view.dart';
import '../widgets/flashcard_view.dart';
import '../widgets/mcq_view.dart';

/// Runs a study session (Daily Review, Topic Focus, Mixed Exam, or Weak Points).
class StudySessionScreen extends StatefulWidget {
  const StudySessionScreen({
    super.key,
    required this.config,
  });

  final StudySessionConfig config;

  /// Opens a session and refreshes dashboard counters when it closes.
  static Future<void> open(
    BuildContext context,
    StudySessionConfig config,
  ) async {
    final courseProvider = context.read<CourseProvider>();
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => StudySessionScreen(config: config),
      ),
    );
    await courseProvider.loadAll();
  }

  @override
  State<StudySessionScreen> createState() => _StudySessionScreenState();
}

class _StudySessionScreenState extends State<StudySessionScreen> {
  late final StudySessionController _controller;

  @override
  void initState() {
    super.initState();
    _controller = StudySessionController(
      config: widget.config,
      settings: context.read<SettingsProvider>(),
    );
    _controller.addListener(_handleControllerEvents);
    _controller.load();
  }

  @override
  void dispose() {
    _controller.removeListener(_handleControllerEvents);
    _controller.dispose();
    TtsService.instance.stop();
    super.dispose();
  }

  void _handleControllerEvents() {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);

    if (_controller.consumeGoalCompletedEvent()) {
      final streak = context.read<SettingsProvider>().currentStreak;
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.successColor,
          content: Text(
            'Tebrikler! Günlük hedefini tamamladın. Serin $streak gün oldu.',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    final error = _controller.consumeActionError();
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: 'Kapat',
              icon: const Icon(Icons.close_rounded),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            title: Text(
              widget.config.displayTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          body: SafeArea(
            top: false,
            child: _buildBody(context),
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context) {
    final controller = _controller;

    if (controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (controller.loadError != null) {
      return _MessageState(
        icon: Icons.error_outline_rounded,
        title: 'Bir sorun oluştu',
        message: controller.loadError!,
        actionLabel: 'Tekrar Dene',
        onAction: controller.load,
      );
    }

    if (controller.isEmpty) {
      return _MessageState(
        icon: Icons.task_alt_rounded,
        title: 'Çalışılacak öğe yok',
        message: widget.config.emptyMessage,
        actionLabel: 'Geri Dön',
        onAction: () => Navigator.of(context).maybePop(),
      );
    }

    if (controller.isFinished) {
      return _SessionSummary(
        controller: controller,
        config: widget.config,
        onFinish: () => Navigator.of(context).maybePop(),
      );
    }

    final item = controller.currentItem;
    if (item == null) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        _ProgressHeader(controller: controller),
        Expanded(child: _buildItemView(item)),
      ],
    );
  }

  Widget _buildItemView(StudyItem item) {
    final controller = _controller;
    final course = controller.courseFor(item);
    final key = ValueKey('${controller.currentIndex}-${item.itemKey}');

    return switch (item.type) {
      StudyItemType.flashcard => FlashcardView(
          key: key,
          card: controller.latestCardFor(item) ?? item.card!,
          course: course,
          isBusy: controller.isSubmitting,
          isRepeat: item.isRepeat,
          onRate: controller.rateFlashcard,
        ),
      StudyItemType.mcq => McqView(
          key: key,
          item: item,
          course: course,
          feedback: controller.feedback,
          isBusy: controller.isSubmitting,
          onSelect: controller.submitAnswer,
          onContinue: controller.continueToNext,
        ),
      StudyItemType.fillBlank => FillBlankView(
          key: key,
          item: item,
          course: course,
          feedback: controller.feedback,
          isBusy: controller.isSubmitting,
          onSubmit: controller.submitAnswer,
          onGiveUp: () => controller.submitAnswer('', gaveUp: true),
          onContinue: controller.continueToNext,
        ),
      StudyItemType.article => ArticleChoiceView(
          key: key,
          item: item,
          course: course,
          feedback: controller.feedback,
          isBusy: controller.isSubmitting,
          onSelect: controller.submitAnswer,
          onContinue: controller.continueToNext,
        ),
    };
  }
}

class _ProgressHeader extends StatelessWidget {
  const _ProgressHeader({required this.controller});

  final StudySessionController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final position =
        (controller.currentIndex + 1).clamp(1, controller.totalCount);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                '$position / ${controller.totalCount}',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.check_circle_rounded,
                size: 16,
                color: AppTheme.successColor,
              ),
              const SizedBox(width: 4),
              Text(
                '${controller.correctCount}',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: AppTheme.successColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 12),
              const Icon(
                Icons.cancel_rounded,
                size: 16,
                color: AppTheme.errorColor,
              ),
              const SizedBox(width: 4),
              Text(
                '${controller.wrongCount}',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: AppTheme.errorColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: controller.progress),
              duration: const Duration(milliseconds: 300),
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 8,
                backgroundColor: colorScheme.surfaceContainerLow,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionSummary extends StatelessWidget {
  const _SessionSummary({
    required this.controller,
    required this.config,
    required this.onFinish,
  });

  final StudySessionController controller;
  final StudySessionConfig config;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final settings = context.watch<SettingsProvider>();
    final dailyGoal = settings.dailyGoal;
    final todayCount = controller.todayStudyCount;
    final goalProgress =
        dailyGoal > 0 ? (todayCount / dailyGoal).clamp(0.0, 1.0) : 0.0;
    final accuracy = controller.accuracyPercent.round();
    final isGreat = accuracy >= 80;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 12),
        Center(
          child: Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: (isGreat ? AppTheme.successColor : colorScheme.primary)
                  .withAlpha(28),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isGreat ? Icons.emoji_events_rounded : Icons.flag_rounded,
              size: 42,
              color: isGreat ? AppTheme.successColor : colorScheme.primary,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Oturum Tamamlandı',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          config.displayTitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                label: 'Doğru',
                value: '${controller.correctCount}',
                color: AppTheme.successColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatTile(
                label: 'Yanlış',
                value: '${controller.wrongCount}',
                color: AppTheme.errorColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatTile(
                label: 'Başarı',
                value: '%$accuracy',
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      color: AppTheme.warningColor,
                      size: 20,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Günlük Hedef',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '$todayCount / $dailyGoal',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: goalProgress,
                    minHeight: 8,
                    backgroundColor: colorScheme.surfaceContainerLow,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      goalProgress >= 1
                          ? AppTheme.successColor
                          : colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  goalProgress >= 1
                      ? 'Bugünkü hedef tamam! Seri: ${settings.currentStreak} gün.'
                      : 'Hedefe ${dailyGoal - todayCount} soru kaldı.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (controller.removedFromWeakCount > 0) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(
                    Icons.celebration_rounded,
                    color: AppTheme.successColor,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${controller.removedFromWeakCount} öğe Hata Defteri\'nden çıkarıldı.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (controller.wrongCount > 0 &&
            config.mode != StudyMode.weakReview) ...[
          const SizedBox(height: 12),
          Text(
            'Yanlış cevapladığın öğeler Hata Defteri\'ne eklendi. Bugün sekmesinden tekrar çalışabilirsin.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: onFinish,
          icon: const Icon(Icons.check_rounded),
          label: const Text('Bitir'),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withAlpha(70)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: colorScheme.primary),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: onAction,
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}
