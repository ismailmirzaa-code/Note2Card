import 'dart:math';

import '../models/course.dart';
import '../models/question.dart';
import '../models/study_card.dart';
import '../models/study_item.dart';
import '../models/study_log.dart';
import 'answer_checker.dart';

/// Builds study item queues for each study mode and derives quiz items from cards.
///
/// Pure Dart (no database access) so it can be unit tested with a seeded [Random].
class StudySessionBuilder {
  StudySessionBuilder({Random? random}) : _random = random ?? Random();

  final Random _random;

  static const List<String> germanArticles = ['der', 'die', 'das'];

  // ---------------------------------------------------------------------------
  // Mode builders
  // ---------------------------------------------------------------------------

  /// Due cards as flashcards first, followed by shuffled quiz items
  /// (one derived item per card plus related AI questions).
  List<StudyItem> buildDailyReview({
    required List<StudyCard> dueCards,
    required List<Question> relatedQuestions,
    required Map<int, Course> courses,
    required Map<int, List<StudyCard>> poolByCourse,
    int maxRelatedQuestions = 10,
  }) {
    final flashcards = <StudyItem>[];
    final quizzes = <StudyItem>[];

    for (final card in dueCards) {
      final course = courses[card.courseId];
      if (course == null) continue;
      flashcards.add(flashcardItem(card));
      final quiz = deriveQuizItem(
        card,
        course,
        poolByCourse[card.courseId] ?? const [],
      );
      if (quiz != null) quizzes.add(quiz);
    }

    final questions = List<Question>.from(relatedQuestions)..shuffle(_random);
    for (final question in questions.take(maxRelatedQuestions)) {
      quizzes.add(questionItem(question));
    }

    quizzes.shuffle(_random);
    return [...flashcards, ...quizzes];
  }

  /// All cards of a single topic as flashcards, then derived quizzes and all topic questions.
  List<StudyItem> buildTopicFocus({
    required Course course,
    required List<StudyCard> topicCards,
    required List<Question> topicQuestions,
    List<StudyCard> coursePool = const [],
  }) {
    final cards = List<StudyCard>.from(topicCards)..shuffle(_random);
    final pool = _mergePools(topicCards, coursePool);

    final flashcards = cards.map(flashcardItem).toList();
    final quizzes = <StudyItem>[];
    for (final card in cards) {
      final quiz = deriveQuizItem(card, course, pool);
      if (quiz != null) quizzes.add(quiz);
    }
    for (final question in topicQuestions) {
      quizzes.add(questionItem(question));
    }

    quizzes.shuffle(_random);
    return [...flashcards, ...quizzes];
  }

  /// Random [count] quiz items across all topics of a course (no flashcards),
  /// interleaved by topic for variety.
  List<StudyItem> buildMixedExam({
    required Course course,
    required List<StudyCard> cards,
    required List<Question> questions,
    required int count,
  }) {
    final byTopic = <int, List<StudyItem>>{};

    for (final question in questions) {
      byTopic.putIfAbsent(question.topicId, () => []).add(questionItem(question));
    }
    for (final card in cards) {
      final quiz = deriveQuizItem(card, course, cards);
      if (quiz != null) {
        byTopic.putIfAbsent(card.topicId, () => []).add(quiz);
      }
    }

    for (final list in byTopic.values) {
      list.shuffle(_random);
    }
    final topicIds = byTopic.keys.toList()..shuffle(_random);

    final result = <StudyItem>[];
    var addedInRound = true;
    while (result.length < count && addedInRound) {
      addedInRound = false;
      for (final topicId in topicIds) {
        final list = byTopic[topicId]!;
        if (list.isEmpty) continue;
        result.add(list.removeAt(0));
        addedInRound = true;
        if (result.length >= count) break;
      }
    }

    result.shuffle(_random);
    return result;
  }

  /// Weak cards as active-recall quizzes (fallback: flashcard) plus weak questions.
  List<StudyItem> buildWeakReview({
    required List<StudyCard> weakCards,
    required List<Question> weakQuestions,
    required Map<int, Course> courses,
    required Map<int, List<StudyCard>> poolByCourse,
  }) {
    final items = <StudyItem>[];
    for (final card in weakCards) {
      final course = courses[card.courseId];
      if (course == null) continue;
      final quiz = deriveQuizItem(
        card,
        course,
        poolByCourse[card.courseId] ?? const [],
      );
      items.add(quiz ?? flashcardItem(card));
    }
    for (final question in weakQuestions) {
      items.add(questionItem(question));
    }
    items.shuffle(_random);
    return items;
  }

  // ---------------------------------------------------------------------------
  // Item factories
  // ---------------------------------------------------------------------------

  StudyItem flashcardItem(StudyCard card) {
    return StudyItem(
      type: StudyItemType.flashcard,
      courseId: card.courseId,
      topicId: card.topicId,
      card: card,
      prompt: card.front,
      correctAnswer: card.back,
      instruction: 'Kartı çevir ve ne kadar iyi bildiğini işaretle',
    );
  }

  /// Converts an AI-generated question into an MCQ or fill-in item.
  StudyItem questionItem(Question question) {
    final rawOptions = question.options ?? const <String>[];
    if (question.type == QuestionType.mcq && rawOptions.length >= 2) {
      final options = <String>[];
      final seen = <String>{};
      for (final option in rawOptions) {
        final normalized = AnswerChecker.normalize(option);
        if (normalized.isEmpty || seen.contains(normalized)) continue;
        seen.add(normalized);
        options.add(option.trim());
      }
      if (!seen.contains(AnswerChecker.normalize(question.correctAnswer))) {
        options.add(question.correctAnswer.trim());
      }
      if (options.length >= 2) {
        options.shuffle(_random);
        return StudyItem(
          type: StudyItemType.mcq,
          courseId: question.courseId,
          topicId: question.topicId,
          question: question,
          prompt: question.prompt,
          options: options,
          correctAnswer: question.correctAnswer.trim(),
          explanation: question.explanation,
          instruction: 'Doğru seçeneği işaretle',
        );
      }
    }

    return StudyItem(
      type: StudyItemType.fillBlank,
      courseId: question.courseId,
      topicId: question.topicId,
      question: question,
      prompt: question.prompt,
      correctAnswer: question.correctAnswer.trim(),
      explanation: question.explanation,
      instruction: 'Boşluğa gelecek cevabı yaz',
    );
  }

  /// Picks one quiz presentation for a card (article, meaning MCQ, or typing).
  StudyItem? deriveQuizItem(
    StudyCard card,
    Course course,
    List<StudyCard> pool,
  ) {
    final factories = <StudyItem? Function()>[
      if (course.isLanguageMode && isGermanArticleCard(card))
        () => articleItem(card),
      () => meaningMcqItem(card, course, pool),
      () => translationFillItem(card, course),
    ]..shuffle(_random);

    for (final factory in factories) {
      final item = factory();
      if (item != null) return item;
    }
    return null;
  }

  bool isGermanArticleCard(StudyCard card) {
    final article = card.article?.trim().toLowerCase();
    return article != null && germanArticles.contains(article);
  }

  /// der / die / das selection item (only for cards with a German article).
  StudyItem? articleItem(StudyCard card) {
    if (!isGermanArticleCard(card)) return null;
    final article = card.article!.trim().toLowerCase();
    final plural = card.pluralOrForm?.trim();

    return StudyItem(
      type: StudyItemType.article,
      courseId: card.courseId,
      topicId: card.topicId,
      card: card,
      prompt: card.front,
      options: germanArticles,
      correctAnswer: article,
      explanation:
          '$article ${card.front} – ${card.back}${(plural != null && plural.isNotEmpty) ? ' (Çoğul: $plural)' : ''}',
      instruction: 'Doğru artikeli seç',
    );
  }

  /// 4-option MCQ built from other cards' meanings (or terms in reverse).
  /// Returns null when the pool cannot provide 3 distinct distractors.
  StudyItem? meaningMcqItem(
    StudyCard card,
    Course course,
    List<StudyCard> pool, {
    bool? reverse,
  }) {
    final useReverse = reverse ?? _random.nextBool();

    String displayFront(StudyCard c) {
      if (course.isLanguageMode && isGermanArticleCard(c)) {
        return '${c.article!.trim().toLowerCase()} ${c.front.trim()}';
      }
      return c.front.trim();
    }

    final correct = useReverse ? displayFront(card) : card.back.trim();
    final seen = <String>{AnswerChecker.normalize(correct)};
    final distractors = <String>[];

    final shuffledPool = List<StudyCard>.from(pool)..shuffle(_random);
    for (final other in shuffledPool) {
      if (card.id != null && other.id == card.id) continue;
      if (identical(other, card)) continue;
      final value = useReverse ? displayFront(other) : other.back.trim();
      final normalized = AnswerChecker.normalize(value);
      if (normalized.isEmpty || seen.contains(normalized)) continue;
      seen.add(normalized);
      distractors.add(value);
      if (distractors.length == 3) break;
    }

    if (distractors.length < 3) return null;

    final options = [correct, ...distractors]..shuffle(_random);
    final String prompt;
    if (course.isLanguageMode) {
      prompt = useReverse
          ? '“${card.back.trim()}” ifadesinin ${course.languageDisplayName} karşılığı hangisidir?'
          : '“${displayFront(card)}” ne anlama gelir?';
    } else {
      prompt = useReverse
          ? 'Aşağıdaki açıklama hangi kavrama aittir?\n\n${card.back.trim()}'
          : '“${card.front.trim()}” kavramının doğru açıklaması hangisidir?';
    }

    final note = card.extraNote?.trim();
    return StudyItem(
      type: StudyItemType.mcq,
      courseId: card.courseId,
      topicId: card.topicId,
      card: card,
      prompt: prompt,
      options: options,
      correctAnswer: correct,
      explanation:
          '${displayFront(card)} → ${card.back.trim()}${(note != null && note.isNotEmpty) ? '\n$note' : ''}',
      instruction: 'Doğru seçeneği işaretle',
    );
  }

  /// Typing item: shows the meaning/definition, learner writes the word/term.
  StudyItem? translationFillItem(StudyCard card, Course course) {
    final answer = card.front.trim();
    if (answer.isEmpty) return null;

    if (!course.isLanguageMode) {
      final wordCount = answer.split(RegExp(r'\s+')).length;
      if (answer.length > 40 || wordCount > 4) return null;
    }

    final accepted = <String>[];
    if (course.isLanguageMode && isGermanArticleCard(card)) {
      accepted.add('${card.article!.trim().toLowerCase()} $answer');
    }

    final example = card.exampleSentence?.trim();
    return StudyItem(
      type: StudyItemType.fillBlank,
      courseId: card.courseId,
      topicId: card.topicId,
      card: card,
      prompt: course.isLanguageMode
          ? '“${card.back.trim()}” ifadesinin ${course.languageDisplayName} karşılığını yaz.'
          : 'Açıklaması verilen kavramı yaz:\n\n${card.back.trim()}',
      correctAnswer: answer,
      acceptedAnswers: accepted,
      explanation: (example != null && example.isNotEmpty)
          ? 'Örnek: $example'
          : null,
      instruction: course.isLanguageMode
          ? 'Kelimeyi yaz (büyük/küçük harf önemli değil)'
          : 'Kavramı yaz (büyük/küçük harf önemli değil)',
    );
  }

  /// Copy of [item] for re-queueing at the end of a session (MCQ options reshuffled).
  StudyItem requeued(StudyItem item) {
    if (item.type == StudyItemType.mcq && item.options.isNotEmpty) {
      final options = List<String>.from(item.options)..shuffle(_random);
      return item.copyWith(options: options, isRepeat: true);
    }
    return item.copyWith(isRepeat: true);
  }

  List<StudyCard> _mergePools(List<StudyCard> primary, List<StudyCard> secondary) {
    final ids = <int>{};
    final merged = <StudyCard>[];
    for (final card in [...primary, ...secondary]) {
      final id = card.id;
      if (id != null) {
        if (ids.contains(id)) continue;
        ids.add(id);
      }
      merged.add(card);
    }
    return merged;
  }
}
