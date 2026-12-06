import 'question.dart';
import 'study_card.dart';
import 'study_log.dart';

/// The three study modes plus the Weak Points (Hata Defteri) review.
enum StudyMode {
  dailyReview,
  topicFocus,
  mixedExam,
  weakReview,
}

/// Parameters describing which study session to build.
class StudySessionConfig {
  const StudySessionConfig._({
    required this.mode,
    this.courseId,
    this.topicId,
    this.topicTitle,
    this.examSize = 10,
    this.dailyCardLimit = 40,
  });

  factory StudySessionConfig.dailyReview({int dailyCardLimit = 40}) {
    return StudySessionConfig._(
      mode: StudyMode.dailyReview,
      dailyCardLimit: dailyCardLimit,
    );
  }

  factory StudySessionConfig.topicFocus({
    required int courseId,
    required int topicId,
    required String topicTitle,
  }) {
    return StudySessionConfig._(
      mode: StudyMode.topicFocus,
      courseId: courseId,
      topicId: topicId,
      topicTitle: topicTitle,
    );
  }

  factory StudySessionConfig.mixedExam({
    required int courseId,
    required int examSize,
  }) {
    return StudySessionConfig._(
      mode: StudyMode.mixedExam,
      courseId: courseId,
      examSize: examSize,
    );
  }

  factory StudySessionConfig.weakReview() {
    return const StudySessionConfig._(mode: StudyMode.weakReview);
  }

  final StudyMode mode;
  final int? courseId;
  final int? topicId;
  final String? topicTitle;
  final int examSize;
  final int dailyCardLimit;

  String get displayTitle {
    switch (mode) {
      case StudyMode.dailyReview:
        return 'Günlük Akıllı Tekrar';
      case StudyMode.topicFocus:
        return topicTitle ?? 'Konu Odaklı Çalışma';
      case StudyMode.mixedExam:
        return 'Karma Sınav ($examSize Soru)';
      case StudyMode.weakReview:
        return 'Hata Defteri';
    }
  }

  String get emptyMessage {
    switch (mode) {
      case StudyMode.dailyReview:
        return 'Bugün tekrar zamanı gelen kart yok. Harika gidiyorsun!';
      case StudyMode.topicFocus:
        return 'Bu konuda çalışılacak kart veya soru bulunamadı.';
      case StudyMode.mixedExam:
        return 'Bu derste sınav oluşturmak için yeterli soru veya kart yok.';
      case StudyMode.weakReview:
        return 'Hata defterin boş. Zayıf nokta kalmadı!';
    }
  }
}

/// A single screen in a study session (flashcard, MCQ, fill-in, or article).
class StudyItem {
  const StudyItem({
    required this.type,
    required this.courseId,
    required this.topicId,
    this.card,
    this.question,
    required this.prompt,
    this.options = const [],
    required this.correctAnswer,
    this.acceptedAnswers = const [],
    this.explanation,
    this.instruction,
    this.isRepeat = false,
  });

  final StudyItemType type;
  final int courseId;
  final int topicId;
  final StudyCard? card;
  final Question? question;
  final String prompt;
  final List<String> options;
  final String correctAnswer;
  final List<String> acceptedAnswers;
  final String? explanation;
  final String? instruction;

  /// True when the item was re-queued at the end of the session.
  final bool isRepeat;

  /// Identifies the underlying card/question (shared across item types).
  String get trackingKey {
    if (card != null) return 'card:${card!.id ?? card!.front}';
    return 'question:${question?.id ?? prompt}';
  }

  /// Identifies this specific item (card/question + presentation type).
  String get itemKey => '$trackingKey:${type.dbValue}';

  StudyItem copyWith({
    List<String>? options,
    bool? isRepeat,
  }) {
    return StudyItem(
      type: type,
      courseId: courseId,
      topicId: topicId,
      card: card,
      question: question,
      prompt: prompt,
      options: options ?? this.options,
      correctAnswer: correctAnswer,
      acceptedAnswers: acceptedAnswers,
      explanation: explanation,
      instruction: instruction,
      isRepeat: isRepeat ?? this.isRepeat,
    );
  }
}

/// Result shown after answering a non-flashcard item.
class AnswerFeedback {
  const AnswerFeedback({
    required this.givenAnswer,
    required this.isCorrect,
    required this.correctAnswer,
    this.explanation,
    this.removedFromWeak = false,
    this.gaveUp = false,
  });

  final String givenAnswer;
  final bool isCorrect;
  final String correctAnswer;
  final String? explanation;
  final bool removedFromWeak;
  final bool gaveUp;
}
