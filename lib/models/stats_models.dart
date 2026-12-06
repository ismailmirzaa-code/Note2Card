/// Card mastery distribution buckets matching [StudyCard.masteryLevel].
class MasteryDistribution {
  const MasteryDistribution({
    required this.newCount,
    required this.learningCount,
    required this.masteredCount,
  });

  static const MasteryDistribution empty = MasteryDistribution(
    newCount: 0,
    learningCount: 0,
    masteredCount: 0,
  );

  final int newCount;
  final int learningCount;
  final int masteredCount;

  int get totalCount => newCount + learningCount + masteredCount;

  double get newRatio => totalCount == 0 ? 0 : newCount / totalCount;
  double get learningRatio => totalCount == 0 ? 0 : learningCount / totalCount;
  double get masteredRatio => totalCount == 0 ? 0 : masteredCount / totalCount;
}

/// Accuracy breakdown for a single topic, used to surface weakest topics first.
class TopicPerformance {
  const TopicPerformance({
    required this.topicId,
    required this.courseId,
    required this.topicTitle,
    required this.courseName,
    required this.totalAttempts,
    required this.correctAttempts,
    required this.cardCount,
  });

  final int topicId;
  final int courseId;
  final String topicTitle;
  final String courseName;
  final int totalAttempts;
  final int correctAttempts;
  final int cardCount;

  double get accuracyPercent {
    if (totalAttempts <= 0) return 0;
    return (correctAttempts / totalAttempts) * 100;
  }

  /// Sorts topics from lowest accuracy to highest (ties broken by higher attempts).
  static int compareWeakestFirst(TopicPerformance a, TopicPerformance b) {
    final accCompare = a.accuracyPercent.compareTo(b.accuracyPercent);
    if (accCompare != 0) return accCompare;
    return b.totalAttempts.compareTo(a.totalAttempts);
  }
}

/// Single day bar point for the last-7-days chart.
class DailyActivityPoint {
  const DailyActivityPoint({
    required this.date,
    required this.dateKey,
    required this.weekdayLabel,
    required this.count,
    required this.isToday,
  });

  final DateTime date;
  final String dateKey;
  final String weekdayLabel;
  final int count;
  final bool isToday;
}
