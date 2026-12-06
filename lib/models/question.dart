import 'dart:convert';

enum QuestionType {
  mcq,
  fillBlank;

  String get dbValue {
    switch (this) {
      case QuestionType.mcq:
        return 'mcq';
      case QuestionType.fillBlank:
        return 'fill_blank';
    }
  }

  static QuestionType fromString(String? value) {
    if (value == 'fill_blank') return QuestionType.fillBlank;
    return QuestionType.mcq;
  }
}

class Question {
  const Question({
    this.id,
    required this.topicId,
    required this.courseId,
    required this.type,
    required this.prompt,
    this.options,
    required this.correctAnswer,
    this.explanation,
    this.wrongCount = 0,
    this.weakStreak = 0,
    this.isWeak = false,
    required this.createdAt,
  });

  final int? id;
  final int topicId;
  final int courseId;
  final QuestionType type;
  final String prompt;
  final List<String>? options;
  final String correctAnswer;
  final String? explanation;
  final int wrongCount;
  final int weakStreak;
  final bool isWeak;
  final DateTime createdAt;

  Question copyWith({
    int? id,
    int? topicId,
    int? courseId,
    QuestionType? type,
    String? prompt,
    List<String>? options,
    bool clearOptions = false,
    String? correctAnswer,
    String? explanation,
    bool clearExplanation = false,
    int? wrongCount,
    int? weakStreak,
    bool? isWeak,
    DateTime? createdAt,
  }) {
    return Question(
      id: id ?? this.id,
      topicId: topicId ?? this.topicId,
      courseId: courseId ?? this.courseId,
      type: type ?? this.type,
      prompt: prompt ?? this.prompt,
      options: clearOptions ? null : (options ?? this.options),
      correctAnswer: correctAnswer ?? this.correctAnswer,
      explanation:
          clearExplanation ? null : (explanation ?? this.explanation),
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
      'type': type.dbValue,
      'prompt': prompt,
      'options_json': options == null ? null : jsonEncode(options),
      'correct_answer': correctAnswer,
      'explanation': explanation,
      'wrong_count': wrongCount,
      'weak_streak': weakStreak,
      'is_weak': isWeak ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Question.fromMap(Map<String, dynamic> map) {
    List<String>? parsedOptions;
    final rawOptions = map['options_json'] as String?;
    if (rawOptions != null && rawOptions.isNotEmpty) {
      final decoded = jsonDecode(rawOptions);
      if (decoded is List) {
        parsedOptions = decoded.map((e) => e.toString()).toList();
      }
    }

    return Question(
      id: map['id'] as int?,
      topicId: map['topic_id'] as int,
      courseId: map['course_id'] as int,
      type: QuestionType.fromString(map['type'] as String?),
      prompt: map['prompt'] as String,
      options: parsedOptions,
      correctAnswer: map['correct_answer'] as String,
      explanation: map['explanation'] as String?,
      wrongCount: (map['wrong_count'] as num?)?.toInt() ?? 0,
      weakStreak: (map['weak_streak'] as num?)?.toInt() ?? 0,
      isWeak: (map['is_weak'] as num?)?.toInt() == 1,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
