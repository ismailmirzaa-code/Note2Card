import 'dart:math';

import '../models/study_card.dart';

/// Result of a single SM-2 calculation step.
class SrsUpdate {
  const SrsUpdate({
    required this.easeFactor,
    required this.intervalDays,
    required this.repetitions,
    required this.isLapse,
  });

  final double easeFactor;
  final int intervalDays;
  final int repetitions;

  /// True when the answer quality was below 3 (card is relearned from scratch).
  final bool isLapse;
}

/// Pure SM-2 (SuperMemo 2) spaced repetition implementation.
///
/// Quality mapping used by the UI:
/// - Zor (Hard)   -> 1 (lapse: repetitions reset, review tomorrow)
/// - Orta (Medium)-> 3
/// - Kolay (Easy) -> 5
/// Quiz answers derived from a card use 4 for correct and 1 for wrong.
class SrsService {
  const SrsService();

  static const int qualityHard = 1;
  static const int qualityMedium = 3;
  static const int qualityGood = 4;
  static const int qualityEasy = 5;

  static const double defaultEaseFactor = 2.5;
  static const double minEaseFactor = 1.3;

  /// Computes the next SM-2 state from the current state and an answer quality (0-5).
  SrsUpdate calculate({
    required double easeFactor,
    required int intervalDays,
    required int repetitions,
    required int quality,
  }) {
    final q = quality.clamp(0, 5);
    final currentEase = easeFactor < minEaseFactor ? minEaseFactor : easeFactor;

    // EF' = EF + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02))
    final diff = 5 - q;
    var newEase = currentEase + (0.1 - diff * (0.08 + diff * 0.02));
    if (newEase < minEaseFactor) newEase = minEaseFactor;
    newEase = (newEase * 1000).round() / 1000;

    if (q < 3) {
      return SrsUpdate(
        easeFactor: newEase,
        intervalDays: 1,
        repetitions: 0,
        isLapse: true,
      );
    }

    int newInterval;
    if (repetitions <= 0) {
      newInterval = 1;
    } else if (repetitions == 1) {
      newInterval = 6;
    } else {
      newInterval = (max(intervalDays, 1) * currentEase).round();
      if (newInterval < 1) newInterval = 1;
    }

    return SrsUpdate(
      easeFactor: newEase,
      intervalDays: newInterval,
      repetitions: repetitions + 1,
      isLapse: false,
    );
  }

  /// Returns a copy of [card] with SM-2 fields, next review date, and wrong count updated.
  StudyCard applyReview(StudyCard card, int quality, {DateTime? now}) {
    final update = calculate(
      easeFactor: card.easeFactor,
      intervalDays: card.intervalDays,
      repetitions: card.repetitions,
      quality: quality,
    );
    final today = now ?? DateTime.now();
    final nextDate = DateTime(
      today.year,
      today.month,
      today.day + update.intervalDays,
    );

    return card.copyWith(
      easeFactor: update.easeFactor,
      intervalDays: update.intervalDays,
      repetitions: update.repetitions,
      nextReviewDate: StudyCard.formatDateKey(nextDate),
      wrongCount: update.isLapse ? card.wrongCount + 1 : card.wrongCount,
    );
  }

  /// Interval (days) the card would get for [quality], used for button hints.
  int previewIntervalDays(StudyCard card, int quality) {
    return calculate(
      easeFactor: card.easeFactor,
      intervalDays: card.intervalDays,
      repetitions: card.repetitions,
      quality: quality,
    ).intervalDays;
  }

  /// Human-readable Turkish label for an interval in days.
  static String formatInterval(int days) {
    if (days <= 1) return 'Yarın';
    if (days < 30) return '$days gün';
    if (days < 365) return '${(days / 30).round()} ay';
    return '${(days / 365).toStringAsFixed(1)} yıl';
  }
}
