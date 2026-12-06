import '../models/question.dart';
import '../models/study_card.dart';

/// Outcome of applying an answer to an item's Weak Points (Hata Defteri) state.
class WeakOutcome<T> {
  const WeakOutcome({required this.item, required this.removed});

  final T item;

  /// True when the item was just cleared from the Weak Points list.
  final bool removed;
}

/// Pure rules for the Weak Points list (Hata Defteri).
///
/// - Any wrong answer marks the item weak and resets its streak.
/// - While studying in Weak Points mode, [clearStreak] consecutive correct
///   answers remove the item from the list.
/// - Correct answers outside Weak Points mode leave the streak unchanged.
class WeakTracker {
  WeakTracker._();

  static const int clearStreak = 2;

  static WeakOutcome<StudyCard> applyToCard(
    StudyCard card, {
    required bool isCorrect,
    required bool inWeakMode,
  }) {
    if (!isCorrect) {
      return WeakOutcome(
        item: card.copyWith(isWeak: true, weakStreak: 0),
        removed: false,
      );
    }
    if (!inWeakMode || !card.isWeak) {
      return WeakOutcome(item: card, removed: false);
    }

    final streak = card.weakStreak + 1;
    if (streak >= clearStreak) {
      return WeakOutcome(
        item: card.copyWith(isWeak: false, weakStreak: 0),
        removed: true,
      );
    }
    return WeakOutcome(item: card.copyWith(weakStreak: streak), removed: false);
  }

  /// Same rules for AI questions; also increments the question's wrong count.
  static WeakOutcome<Question> applyToQuestion(
    Question question, {
    required bool isCorrect,
    required bool inWeakMode,
  }) {
    if (!isCorrect) {
      return WeakOutcome(
        item: question.copyWith(
          isWeak: true,
          weakStreak: 0,
          wrongCount: question.wrongCount + 1,
        ),
        removed: false,
      );
    }
    if (!inWeakMode || !question.isWeak) {
      return WeakOutcome(item: question, removed: false);
    }

    final streak = question.weakStreak + 1;
    if (streak >= clearStreak) {
      return WeakOutcome(
        item: question.copyWith(isWeak: false, weakStreak: 0),
        removed: true,
      );
    }
    return WeakOutcome(
      item: question.copyWith(weakStreak: streak),
      removed: false,
    );
  }
}
