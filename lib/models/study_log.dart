import 'study_card.dart';

enum StudyItemType {
  flashcard,
  mcq,
  fillBlank,
  article;

  String get dbValue {
    switch (this) {
      case StudyItemType.flashcard:
        return 'flashcard';
      case StudyItemType.mcq:
        return 'mcq';
      case StudyItemType.fillBlank:
        return 'fill_blank';
      case StudyItemType.article:
        return 'article';
    }
  }

  static StudyItemType fromString(String? value) {
    switch (value) {
      case 'mcq':
        return StudyItemType.mcq;
      case 'fill_blank':
        return StudyItemType.fillBlank;
      case 'article':
        return StudyItemType.article;
      default:
        return StudyItemType.flashcard;
    }
  }
}

class StudyLog {
  const StudyLog({
    this.id,
    required this.courseId,
    required this.topicId,
    this.cardId,
    this.questionId,
    required this.itemType,
    required this.isCorrect,
    required this.studiedAt,
    required this.studyDate,
  });

  final int? id;
  final int courseId;
  final int topicId;
  final int? cardId;
  final int? questionId;
  final StudyItemType itemType;
  final bool isCorrect;
  final DateTime studiedAt;

  /// Stored as `YYYY-MM-DD` for fast daily aggregation.
  final String studyDate;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'course_id': courseId,
      'topic_id': topicId,
      'card_id': cardId,
      'question_id': questionId,
      'item_type': itemType.dbValue,
      'is_correct': isCorrect ? 1 : 0,
      'studied_at': studiedAt.toIso8601String(),
      'study_date': studyDate,
    };
  }

  factory StudyLog.fromMap(Map<String, dynamic> map) {
    final studiedAt =
        DateTime.tryParse(map['studied_at'] as String? ?? '') ?? DateTime.now();
    return StudyLog(
      id: map['id'] as int?,
      courseId: map['course_id'] as int,
      topicId: map['topic_id'] as int,
      cardId: map['card_id'] as int?,
      questionId: map['question_id'] as int?,
      itemType: StudyItemType.fromString(map['item_type'] as String?),
      isCorrect: (map['is_correct'] as num?)?.toInt() == 1,
      studiedAt: studiedAt,
      studyDate:
          map['study_date'] as String? ?? StudyCard.formatDateKey(studiedAt),
    );
  }
}
