class Topic {
  const Topic({
    this.id,
    required this.courseId,
    required this.title,
    required this.summary,
    this.rawNote,
    required this.createdAt,
  });

  final int? id;
  final int courseId;
  final String title;
  final String summary;
  final String? rawNote;
  final DateTime createdAt;

  Topic copyWith({
    int? id,
    int? courseId,
    String? title,
    String? summary,
    String? rawNote,
    bool clearRawNote = false,
    DateTime? createdAt,
  }) {
    return Topic(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      title: title ?? this.title,
      summary: summary ?? this.summary,
      rawNote: clearRawNote ? null : (rawNote ?? this.rawNote),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'course_id': courseId,
      'title': title,
      'summary': summary,
      'raw_note': rawNote,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Topic.fromMap(Map<String, dynamic> map) {
    return Topic(
      id: map['id'] as int?,
      courseId: map['course_id'] as int,
      title: map['title'] as String,
      summary: map['summary'] as String? ?? '',
      rawNote: map['raw_note'] as String?,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class TopicWithStats {
  const TopicWithStats({
    required this.topic,
    required this.cardCount,
    required this.questionCount,
    required this.dueCardCount,
  });

  final Topic topic;
  final int cardCount;
  final int questionCount;
  final int dueCardCount;
}
