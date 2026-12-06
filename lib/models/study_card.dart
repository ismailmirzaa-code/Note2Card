enum CardMasteryLevel {
  newCard,
  learning,
  mastered,
}

class StudyCard {
  const StudyCard({
    this.id,
    required this.topicId,
    required this.courseId,
    required this.front,
    required this.back,
    this.article,
    this.pluralOrForm,
    this.exampleSentence,
    this.extraNote,
    this.easeFactor = 2.5,
    this.intervalDays = 0,
    this.repetitions = 0,
    required this.nextReviewDate,
    this.wrongCount = 0,
    this.weakStreak = 0,
    this.isWeak = false,
    required this.createdAt,
  });

  final int? id;
  final int topicId;
  final int courseId;
  final String front;
  final String back;
  final String? article;
  final String? pluralOrForm;
  final String? exampleSentence;
  final String? extraNote;
  final double easeFactor;
  final int intervalDays;
  final int repetitions;

  /// Stored as `YYYY-MM-DD` for straightforward SQLite date comparison.
  final String nextReviewDate;
  final int wrongCount;

  /// Consecutive correct answers while in the Weak Points (Hata Defteri) queue.
  final int weakStreak;
  final bool isWeak;
  final DateTime createdAt;

  bool get hasArticle => article != null && article!.trim().isNotEmpty;

  CardMasteryLevel get masteryLevel {
    if (repetitions == 0) return CardMasteryLevel.newCard;
    if (repetitions >= 3 && intervalDays >= 21) {
      return CardMasteryLevel.mastered;
    }
    return CardMasteryLevel.learning;
  }

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  StudyCard copyWith({
    int? id,
    int? topicId,
    int? courseId,
    String? front,
    String? back,
    String? article,
    bool clearArticle = false,
    String? pluralOrForm,
    bool clearPluralOrForm = false,
    String? exampleSentence,
    bool clearExampleSentence = false,
    String? extraNote,
    bool clearExtraNote = false,
    double? easeFactor,
    int? intervalDays,
    int? repetitions,
    String? nextReviewDate,
    int? wrongCount,
    int? weakStreak,
    bool? isWeak,
    DateTime? createdAt,
  }) {
    return StudyCard(
      id: id ?? this.id,
      topicId: topicId ?? this.topicId,
      courseId: courseId ?? this.courseId,
      front: front ?? this.front,
      back: back ?? this.back,
      article: clearArticle ? null : (article ?? this.article),
      pluralOrForm:
          clearPluralOrForm ? null : (pluralOrForm ?? this.pluralOrForm),
      exampleSentence: clearExampleSentence
          ? null
          : (exampleSentence ?? this.exampleSentence),
      extraNote: clearExtraNote ? null : (extraNote ?? this.extraNote),
      easeFactor: easeFactor ?? this.easeFactor,
      intervalDays: intervalDays ?? this.intervalDays,
      repetitions: repetitions ?? this.repetitions,
      nextReviewDate: nextReviewDate ?? this.nextReviewDate,
      wrongCount: wrongCount ?? this.wrongCount,
      weakStreak: weakStreak ?? this.weakStreak,
      isWeak: isWeak ?? this.isWeak,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'topic_id': topicId,
      'course_id': courseId,
      'front': front,
      'back': back,
      'article': article,
      'plural_or_form': pluralOrForm,
      'example_sentence': exampleSentence,
      'extra_note': extraNote,
      'ease_factor': easeFactor,
      'interval_days': intervalDays,
      'repetitions': repetitions,
      'next_review_date': nextReviewDate,
      'wrong_count': wrongCount,
      'weak_streak': weakStreak,
      'is_weak': isWeak ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory StudyCard.fromMap(Map<String, dynamic> map) {
    return StudyCard(
      id: map['id'] as int?,
      topicId: map['topic_id'] as int,
      courseId: map['course_id'] as int,
      front: map['front'] as String,
      back: map['back'] as String,
      article: map['article'] as String?,
      pluralOrForm: map['plural_or_form'] as String?,
      exampleSentence: map['example_sentence'] as String?,
      extraNote: map['extra_note'] as String?,
      easeFactor: (map['ease_factor'] as num?)?.toDouble() ?? 2.5,
      intervalDays: (map['interval_days'] as num?)?.toInt() ?? 0,
      repetitions: (map['repetitions'] as num?)?.toInt() ?? 0,
      nextReviewDate: map['next_review_date'] as String? ??
          formatDateKey(DateTime.now()),
      wrongCount: (map['wrong_count'] as num?)?.toInt() ?? 0,
      weakStreak: (map['weak_streak'] as num?)?.toInt() ?? 0,
      isWeak: (map['is_weak'] as num?)?.toInt() == 1,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
