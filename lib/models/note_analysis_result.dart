import 'dart:convert';
import 'dart:typed_data';

import 'question.dart';
import 'study_card.dart';

/// Represents an optional image or PDF attachment sent to Gemini as inline_data.
class NoteAttachment {
  const NoteAttachment({
    required this.fileName,
    required this.mimeType,
    required this.bytes,
  });

  final String fileName;
  final String mimeType;
  final Uint8List bytes;

  bool get isPdf => mimeType.toLowerCase() == 'application/pdf';
  bool get isImage => mimeType.toLowerCase().startsWith('image/');
  int get sizeBytes => bytes.length;
  String get base64Data => base64Encode(bytes);

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

/// Editable draft flashcard produced by Gemini before persisting to SQLite.
class DraftCard {
  const DraftCard({
    required this.front,
    required this.back,
    this.article,
    this.pluralOrForm,
    this.exampleSentence,
    this.extraNote,
  });

  final String front;
  final String back;
  final String? article;
  final String? pluralOrForm;
  final String? exampleSentence;
  final String? extraNote;

  bool get hasArticle => article != null && article!.trim().isNotEmpty;

  DraftCard copyWith({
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
  }) {
    return DraftCard(
      front: front ?? this.front,
      back: back ?? this.back,
      article: clearArticle ? null : (article ?? this.article),
      pluralOrForm:
          clearPluralOrForm ? null : (pluralOrForm ?? this.pluralOrForm),
      exampleSentence: clearExampleSentence
          ? null
          : (exampleSentence ?? this.exampleSentence),
      extraNote: clearExtraNote ? null : (extraNote ?? this.extraNote),
    );
  }

  StudyCard toStudyCard({
    required int courseId,
    int topicId = 0,
    DateTime? createdAt,
  }) {
    final now = createdAt ?? DateTime.now();
    return StudyCard(
      topicId: topicId,
      courseId: courseId,
      front: front.trim(),
      back: back.trim(),
      article: _normalizeOptional(article),
      pluralOrForm: _normalizeOptional(pluralOrForm),
      exampleSentence: _normalizeOptional(exampleSentence),
      extraNote: _normalizeOptional(extraNote),
      nextReviewDate: StudyCard.formatDateKey(now),
      createdAt: now,
    );
  }

  factory DraftCard.fromJson(Map<String, dynamic> json) {
    final front = (json['front'] ?? '').toString().trim();
    final back = (json['back'] ?? '').toString().trim();
    return DraftCard(
      front: front,
      back: back,
      article: _normalizeOptional(json['article']?.toString()),
      pluralOrForm: _normalizeOptional(json['plural_or_form']?.toString()),
      exampleSentence: _normalizeOptional(json['example_sentence']?.toString()),
      extraNote: _normalizeOptional(json['extra_note']?.toString()),
    );
  }
}

/// Editable draft question produced by Gemini before persisting to SQLite.
class DraftQuestion {
  const DraftQuestion({
    required this.type,
    required this.prompt,
    this.options,
    required this.correctAnswer,
    this.explanation,
  });

  final QuestionType type;
  final String prompt;
  final List<String>? options;
  final String correctAnswer;
  final String? explanation;

  DraftQuestion copyWith({
    QuestionType? type,
    String? prompt,
    List<String>? options,
    bool clearOptions = false,
    String? correctAnswer,
    String? explanation,
    bool clearExplanation = false,
  }) {
    return DraftQuestion(
      type: type ?? this.type,
      prompt: prompt ?? this.prompt,
      options: clearOptions ? null : (options ?? this.options),
      correctAnswer: correctAnswer ?? this.correctAnswer,
      explanation:
          clearExplanation ? null : (explanation ?? this.explanation),
    );
  }

  Question toQuestion({
    required int courseId,
    int topicId = 0,
    DateTime? createdAt,
  }) {
    final now = createdAt ?? DateTime.now();
    final cleanedOptions = type == QuestionType.mcq
        ? options
            ?.map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : null;

    return Question(
      topicId: topicId,
      courseId: courseId,
      type: type,
      prompt: prompt.trim(),
      options: (cleanedOptions != null && cleanedOptions.isNotEmpty)
          ? cleanedOptions
          : null,
      correctAnswer: correctAnswer.trim(),
      explanation: _normalizeOptional(explanation),
      createdAt: now,
    );
  }

  factory DraftQuestion.fromJson(Map<String, dynamic> json) {
    final rawType = json['type']?.toString().trim().toLowerCase();
    final type = QuestionType.fromString(rawType);
    final prompt = (json['prompt'] ?? '').toString().trim();
    final correctAnswer = (json['correct_answer'] ?? '').toString().trim();
    final explanation = _normalizeOptional(json['explanation']?.toString());

    List<String>? parsedOptions;
    final rawOptions = json['options'];
    if (rawOptions is List) {
      final list = rawOptions
          .map((item) => item?.toString().trim() ?? '')
          .where((item) => item.isNotEmpty)
          .toList();
      if (list.isNotEmpty) {
        parsedOptions = list;
      }
    }

    // If an MCQ arrived without valid options, degrade gracefully to fill_blank.
    final effectiveType =
        (type == QuestionType.mcq && (parsedOptions == null || parsedOptions.length < 2))
            ? QuestionType.fillBlank
            : type;

    return DraftQuestion(
      type: effectiveType,
      prompt: prompt,
      options: effectiveType == QuestionType.mcq ? parsedOptions : null,
      correctAnswer: correctAnswer,
      explanation: explanation,
    );
  }
}

/// Complete structured output parsed from Gemini JSON response.
class NoteAnalysisResult {
  const NoteAnalysisResult({
    required this.topicTitle,
    required this.summary,
    required this.cards,
    required this.questions,
  });

  final String topicTitle;
  final String summary;
  final List<DraftCard> cards;
  final List<DraftQuestion> questions;

  NoteAnalysisResult copyWith({
    String? topicTitle,
    String? summary,
    List<DraftCard>? cards,
    List<DraftQuestion>? questions,
  }) {
    return NoteAnalysisResult(
      topicTitle: topicTitle ?? this.topicTitle,
      summary: summary ?? this.summary,
      cards: cards ?? this.cards,
      questions: questions ?? this.questions,
    );
  }

  /// Parses raw JSON text (stripping optional markdown code fences if present).
  factory NoteAnalysisResult.fromRawJson(String rawText) {
    final cleaned = _stripCodeFences(rawText);
    final dynamic decoded;
    try {
      decoded = jsonDecode(cleaned);
    } on FormatException {
      throw const FormatException('Geçersiz JSON formatı.');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Beklenen JSON nesnesi alınamadı.');
    }
    return NoteAnalysisResult.fromJson(decoded);
  }

  factory NoteAnalysisResult.fromJson(Map<String, dynamic> json) {
    final rawTitle = (json['topic_title'] ?? '').toString().trim();
    final topicTitle = rawTitle.isEmpty ? 'Yeni Çalışma Konusu' : rawTitle;

    final rawSummary = json['summary'];
    String summary;
    if (rawSummary is List) {
      summary = rawSummary
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .map((e) => e.startsWith('•') || e.startsWith('-') ? e : '• $e')
          .join('\n');
    } else {
      summary = (rawSummary ?? '').toString().trim();
    }

    final cards = <DraftCard>[];
    final rawCards = json['cards'];
    if (rawCards is List) {
      for (final item in rawCards) {
        if (item is Map<String, dynamic>) {
          final card = DraftCard.fromJson(item);
          if (card.front.isNotEmpty && card.back.isNotEmpty) {
            cards.add(card);
          }
        }
      }
    }

    final questions = <DraftQuestion>[];
    final rawQuestions = json['questions'];
    if (rawQuestions is List) {
      for (final item in rawQuestions) {
        if (item is Map<String, dynamic>) {
          final q = DraftQuestion.fromJson(item);
          if (q.prompt.isNotEmpty && q.correctAnswer.isNotEmpty) {
            questions.add(q);
          }
        }
      }
    }

    if (cards.isEmpty && questions.isEmpty && summary.isEmpty) {
      throw const FormatException(
        'Yapay zeka nottan kart veya soru çıkaramadı.',
      );
    }

    return NoteAnalysisResult(
      topicTitle: topicTitle,
      summary: summary,
      cards: cards,
      questions: questions,
    );
  }

  static String _stripCodeFences(String input) {
    var text = input.trim();
    if (text.startsWith('```')) {
      final firstNewline = text.indexOf('\n');
      if (firstNewline != -1) {
        text = text.substring(firstNewline + 1);
      }
      if (text.endsWith('```')) {
        text = text.substring(0, text.length - 3);
      }
    }
    return text.trim();
  }
}

String? _normalizeOptional(String? value) {
  if (value == null) return null;
  final trimmed = value.trim();
  if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') return null;
  return trimmed;
}
