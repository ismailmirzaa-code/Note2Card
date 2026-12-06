enum CourseMode {
  language,
  general;

  String get dbValue => name;

  String get displayLabel {
    switch (this) {
      case CourseMode.language:
        return 'Dil Modu';
      case CourseMode.general:
        return 'Genel Ders';
    }
  }

  static CourseMode fromString(String? value) {
    if (value == 'language') return CourseMode.language;
    return CourseMode.general;
  }
}

class SupportedLanguage {
  const SupportedLanguage({
    required this.code,
    required this.name,
  });

  final String code;
  final String name;

  static const List<SupportedLanguage> defaults = [
    SupportedLanguage(code: 'de-DE', name: 'Almanca'),
    SupportedLanguage(code: 'en-US', name: 'İngilizce'),
    SupportedLanguage(code: 'fr-FR', name: 'Fransızca'),
    SupportedLanguage(code: 'es-ES', name: 'İspanyolca'),
    SupportedLanguage(code: 'it-IT', name: 'İtalyanca'),
    SupportedLanguage(code: 'ja-JP', name: 'Japonca'),
    SupportedLanguage(code: 'ru-RU', name: 'Rusça'),
  ];

  static String nameForCode(String? code) {
    if (code == null || code.isEmpty) return 'Belirtilmedi';
    for (final lang in defaults) {
      if (lang.code.toLowerCase() == code.toLowerCase()) {
        return lang.name;
      }
    }
    return code;
  }
}

class Course {
  const Course({
    this.id,
    required this.name,
    required this.mode,
    this.languageCode,
    this.description,
    required this.createdAt,
  });

  final int? id;
  final String name;
  final CourseMode mode;
  final String? languageCode;
  final String? description;
  final DateTime createdAt;

  bool get isLanguageMode => mode == CourseMode.language;

  bool get isGerman =>
      isLanguageMode &&
      (languageCode?.toLowerCase().startsWith('de') ?? false);

  String get languageDisplayName =>
      SupportedLanguage.nameForCode(languageCode);

  Course copyWith({
    int? id,
    String? name,
    CourseMode? mode,
    String? languageCode,
    bool clearLanguageCode = false,
    String? description,
    bool clearDescription = false,
    DateTime? createdAt,
  }) {
    return Course(
      id: id ?? this.id,
      name: name ?? this.name,
      mode: mode ?? this.mode,
      languageCode:
          clearLanguageCode ? null : (languageCode ?? this.languageCode),
      description:
          clearDescription ? null : (description ?? this.description),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'mode': mode.dbValue,
      'language_code': languageCode,
      'description': description,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Course.fromMap(Map<String, dynamic> map) {
    return Course(
      id: map['id'] as int?,
      name: map['name'] as String,
      mode: CourseMode.fromString(map['mode'] as String?),
      languageCode: map['language_code'] as String?,
      description: map['description'] as String?,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class CourseWithStats {
  const CourseWithStats({
    required this.course,
    required this.topicCount,
    required this.cardCount,
    required this.dueCardCount,
  });

  final Course course;
  final int topicCount;
  final int cardCount;
  final int dueCardCount;
}
