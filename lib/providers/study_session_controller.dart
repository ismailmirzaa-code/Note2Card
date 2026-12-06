import 'package:flutter/foundation.dart';

import '../models/course.dart';
import '../models/question.dart';
import '../models/study_card.dart';
import '../models/study_item.dart';
import '../models/study_log.dart';
import '../services/answer_checker.dart';
import '../services/database_service.dart';
import '../services/srs_service.dart';
import '../services/study_session_builder.dart';
import '../services/weak_tracker.dart';
import 'settings_provider.dart';

/// Drives a single study session: queue, answers, SM-2 updates, Weak Points, logs, and streak.
///
/// SM-2 policy within one session:
/// - The first successful interaction with a card applies SM-2 once (not in Mixed Exam).
/// - The first wrong interaction applies a lapse (review tomorrow), even after a pass.
/// - Wrong answers / "Zor" are re-queued once at the end of the session (not in Mixed Exam).
/// - In Weak Points mode, items are re-queued so they can be answered correctly twice in a row.
class StudySessionController extends ChangeNotifier {
  StudySessionController({
    required this.config,
    required SettingsProvider settings,
    DatabaseService? databaseService,
    StudySessionBuilder? builder,
    SrsService srsService = const SrsService(),
  })  : _settings = settings,
        _db = databaseService ?? DatabaseService.instance,
        _builder = builder ?? StudySessionBuilder(),
        _srs = srsService;

  static const int maxRequeuesPerItem = 2;

  final StudySessionConfig config;
  final SettingsProvider _settings;
  final DatabaseService _db;
  final StudySessionBuilder _builder;
  final SrsService _srs;

  bool _isLoading = true;
  String? _loadError;
  final List<StudyItem> _items = [];
  int _currentIndex = 0;
  Map<int, Course> _courses = const {};
  AnswerFeedback? _feedback;
  bool _isSubmitting = false;
  bool _disposed = false;

  int _correctCount = 0;
  int _wrongCount = 0;
  int _removedFromWeakCount = 0;
  int _todayStudyCount = 0;
  bool _goalCompletedEvent = false;
  String? _actionError;

  final Map<int, StudyCard> _latestCards = {};
  final Map<int, Question> _latestQuestions = {};
  final Set<int> _srsPassedCardIds = {};
  final Set<int> _srsLapsedCardIds = {};
  final Map<String, int> _requeueCounts = {};

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------

  bool get isLoading => _isLoading;
  String? get loadError => _loadError;
  bool get isSubmitting => _isSubmitting;
  AnswerFeedback? get feedback => _feedback;
  int get currentIndex => _currentIndex;
  int get totalCount => _items.length;
  int get correctCount => _correctCount;
  int get wrongCount => _wrongCount;
  int get answeredCount => _correctCount + _wrongCount;
  int get removedFromWeakCount => _removedFromWeakCount;
  int get todayStudyCount => _todayStudyCount;

  bool get isEmpty => !_isLoading && _loadError == null && _items.isEmpty;

  bool get isFinished =>
      !_isLoading &&
      _loadError == null &&
      _items.isNotEmpty &&
      _currentIndex >= _items.length;

  StudyItem? get currentItem {
    if (_isLoading || _currentIndex >= _items.length) return null;
    return _items[_currentIndex];
  }

  double get progress {
    if (_items.isEmpty) return 0;
    final done = _feedback != null ? _currentIndex + 1 : _currentIndex;
    return (done / _items.length).clamp(0.0, 1.0);
  }

  double get accuracyPercent {
    if (answeredCount == 0) return 0;
    return _correctCount / answeredCount * 100;
  }

  bool get _isWeakMode => config.mode == StudyMode.weakReview;
  bool get _isExamMode => config.mode == StudyMode.mixedExam;

  Course? courseFor(StudyItem item) => _courses[item.courseId];

  /// Latest persisted version of the item's card (SM-2 fields may change mid-session).
  StudyCard? latestCardFor(StudyItem item) {
    final card = item.card;
    if (card == null) return null;
    final id = card.id;
    if (id == null) return card;
    return _latestCards[id] ?? card;
  }

  Question? latestQuestionFor(StudyItem item) {
    final question = item.question;
    if (question == null) return null;
    final id = question.id;
    if (id == null) return question;
    return _latestQuestions[id] ?? question;
  }

  /// Returns true once after the daily goal was reached in this session.
  bool consumeGoalCompletedEvent() {
    final value = _goalCompletedEvent;
    _goalCompletedEvent = false;
    return value;
  }

  String? consumeActionError() {
    final value = _actionError;
    _actionError = null;
    return value;
  }

  // ---------------------------------------------------------------------------
  // Loading
  // ---------------------------------------------------------------------------

  Future<void> load() async {
    _isLoading = true;
    _loadError = null;
    _safeNotify();

    try {
      final courses = await _db.getAllCourses();
      _courses = {
        for (final course in courses)
          if (course.id != null) course.id!: course,
      };

      final items = await _buildItems();
      _items
        ..clear()
        ..addAll(items);
      _currentIndex = 0;
      _todayStudyCount = await _db.getTodayStudyCount();
    } catch (e) {
      _loadError = 'Çalışma oturumu hazırlanırken bir hata oluştu: $e';
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<List<StudyItem>> _buildItems() {
    return switch (config.mode) {
      StudyMode.dailyReview => _buildDailyReview(),
      StudyMode.topicFocus => _buildTopicFocus(),
      StudyMode.mixedExam => _buildMixedExam(),
      StudyMode.weakReview => _buildWeakReview(),
    };
  }

  Future<List<StudyItem>> _buildDailyReview() async {
    final dueCards = await _db.getDueCards(limit: config.dailyCardLimit);
    if (dueCards.isEmpty) return const [];

    final topicIds = dueCards.map((c) => c.topicId).toSet().toList();
    final relatedQuestions = await _db.getQuestionsByTopicIds(topicIds);
    final pools = await _loadPools(dueCards.map((c) => c.courseId).toSet());

    return _builder.buildDailyReview(
      dueCards: dueCards,
      relatedQuestions: relatedQuestions,
      courses: _courses,
      poolByCourse: pools,
    );
  }

  Future<List<StudyItem>> _buildTopicFocus() async {
    final courseId = config.courseId;
    final topicId = config.topicId;
    if (courseId == null || topicId == null) return const [];
    final course = _courses[courseId];
    if (course == null) return const [];

    final topicCards = await _db.getCardsByTopic(topicId);
    final topicQuestions = await _db.getQuestionsByTopic(topicId);
    final coursePool = await _db.getCardsByCourse(courseId);

    return _builder.buildTopicFocus(
      course: course,
      topicCards: topicCards,
      topicQuestions: topicQuestions,
      coursePool: coursePool,
    );
  }

  Future<List<StudyItem>> _buildMixedExam() async {
    final courseId = config.courseId;
    if (courseId == null) return const [];
    final course = _courses[courseId];
    if (course == null) return const [];

    final cards = await _db.getCardsByCourse(courseId);
    final questions = await _db.getQuestionsByCourse(courseId);

    return _builder.buildMixedExam(
      course: course,
      cards: cards,
      questions: questions,
      count: config.examSize,
    );
  }

  Future<List<StudyItem>> _buildWeakReview() async {
    final weakCards = await _db.getWeakCards();
    final weakQuestions = await _db.getWeakQuestions();
    if (weakCards.isEmpty && weakQuestions.isEmpty) return const [];

    final courseIds = <int>{
      ...weakCards.map((c) => c.courseId),
    };
    final pools = await _loadPools(courseIds);

    return _builder.buildWeakReview(
      weakCards: weakCards,
      weakQuestions: weakQuestions,
      courses: _courses,
      poolByCourse: pools,
    );
  }

  Future<Map<int, List<StudyCard>>> _loadPools(Set<int> courseIds) async {
    final pools = <int, List<StudyCard>>{};
    for (final courseId in courseIds) {
      pools[courseId] = await _db.getCardsByCourse(courseId);
    }
    return pools;
  }

  // ---------------------------------------------------------------------------
  // Answering
  // ---------------------------------------------------------------------------

  /// Records a flashcard self-rating (Zor = 1, Orta = 3, Kolay = 5) and advances.
  Future<void> rateFlashcard(int quality) async {
    final item = currentItem;
    if (item == null || _isSubmitting) return;
    if (item.type != StudyItemType.flashcard) return;

    _isSubmitting = true;
    _safeNotify();

    try {
      final isCorrect = quality >= SrsService.qualityMedium;
      final card = latestCardFor(item);
      if (card != null) {
        await _applyCardOutcome(card, quality: quality, isCorrect: isCorrect);
      }
      await _recordLog(item, isCorrect);
      _registerResult(isCorrect);
      _handleRequeue(item, isCorrect);
      _currentIndex++;
    } catch (e) {
      _actionError = 'Cevap kaydedilemedi: $e';
    } finally {
      _isSubmitting = false;
      _safeNotify();
    }
  }

  /// Checks an MCQ / fill-in / article answer, persists results, and shows feedback.
  ///
  /// When [gaveUp] is true the answer is counted as wrong ("Bilmiyorum").
  Future<void> submitAnswer(String answer, {bool gaveUp = false}) async {
    final item = currentItem;
    if (item == null || _isSubmitting || _feedback != null) return;
    if (item.type == StudyItemType.flashcard) return;
    if (!gaveUp && answer.trim().isEmpty) return;

    _isSubmitting = true;
    _safeNotify();

    try {
      final bool isCorrect;
      if (gaveUp) {
        isCorrect = false;
      } else if (item.type == StudyItemType.fillBlank) {
        isCorrect = AnswerChecker.isCorrect(
          answer,
          item.correctAnswer,
          alternatives: item.acceptedAnswers,
        );
      } else {
        isCorrect = AnswerChecker.matches(answer, item.correctAnswer);
      }

      var removed = false;
      final card = latestCardFor(item);
      final question = latestQuestionFor(item);
      if (card != null) {
        removed = await _applyCardOutcome(
          card,
          quality: isCorrect ? SrsService.qualityGood : SrsService.qualityHard,
          isCorrect: isCorrect,
        );
      } else if (question != null) {
        removed = await _applyQuestionOutcome(question, isCorrect: isCorrect);
      }

      await _recordLog(item, isCorrect);
      _registerResult(isCorrect);
      _handleRequeue(item, isCorrect);

      _feedback = AnswerFeedback(
        givenAnswer: gaveUp ? '' : answer.trim(),
        isCorrect: isCorrect,
        correctAnswer: item.correctAnswer,
        explanation: item.explanation,
        removedFromWeak: removed,
        gaveUp: gaveUp,
      );
    } catch (e) {
      _actionError = 'Cevap kaydedilemedi: $e';
    } finally {
      _isSubmitting = false;
      _safeNotify();
    }
  }

  /// Moves on after feedback has been shown.
  void continueToNext() {
    if (_feedback == null) return;
    _feedback = null;
    _currentIndex++;
    _safeNotify();
  }

  // ---------------------------------------------------------------------------
  // Internal outcome handling
  // ---------------------------------------------------------------------------

  /// Applies SM-2 + Weak Points rules to a card and persists it.
  /// Returns true when the card was removed from the Weak Points list.
  Future<bool> _applyCardOutcome(
    StudyCard card, {
    required int quality,
    required bool isCorrect,
  }) async {
    final id = card.id;
    if (id == null) return false;

    var updated = card;
    if (isCorrect) {
      final shouldApplySrs = !_isExamMode &&
          !_srsPassedCardIds.contains(id) &&
          !_srsLapsedCardIds.contains(id);
      if (shouldApplySrs) {
        updated = _srs.applyReview(updated, quality);
        _srsPassedCardIds.add(id);
      }
    } else {
      if (!_srsLapsedCardIds.contains(id)) {
        final lapseQuality =
            quality < SrsService.qualityMedium ? quality : SrsService.qualityHard;
        updated = _srs.applyReview(updated, lapseQuality);
        _srsLapsedCardIds.add(id);
      } else {
        updated = updated.copyWith(wrongCount: updated.wrongCount + 1);
      }
    }

    final weakOutcome = WeakTracker.applyToCard(
      updated,
      isCorrect: isCorrect,
      inWeakMode: _isWeakMode,
    );
    updated = weakOutcome.item;
    if (weakOutcome.removed) _removedFromWeakCount++;

    await _db.updateCardProgress(updated);
    _latestCards[id] = updated;
    return weakOutcome.removed;
  }

  Future<bool> _applyQuestionOutcome(
    Question question, {
    required bool isCorrect,
  }) async {
    final id = question.id;
    if (id == null) return false;

    final weakOutcome = WeakTracker.applyToQuestion(
      question,
      isCorrect: isCorrect,
      inWeakMode: _isWeakMode,
    );
    if (weakOutcome.removed) _removedFromWeakCount++;

    await _db.updateQuestionProgress(weakOutcome.item);
    _latestQuestions[id] = weakOutcome.item;
    return weakOutcome.removed;
  }

  bool _isStillWeak(StudyItem item) {
    final card = latestCardFor(item);
    if (card != null) return card.isWeak;
    final question = latestQuestionFor(item);
    return question?.isWeak ?? false;
  }

  void _handleRequeue(StudyItem item, bool isCorrect) {
    if (_isExamMode) return;

    final key = item.itemKey;
    final count = _requeueCounts[key] ?? 0;
    if (count >= maxRequeuesPerItem) return;

    final bool shouldRequeue;
    if (_isWeakMode) {
      // Wrong -> try again; correct but not yet cleared -> needs a 2nd correct in a row.
      shouldRequeue = !isCorrect || _isStillWeak(item);
    } else {
      shouldRequeue = !isCorrect && count < 1;
    }

    if (shouldRequeue) {
      _requeueCounts[key] = count + 1;
      _items.add(_builder.requeued(item));
    }
  }

  void _registerResult(bool isCorrect) {
    if (isCorrect) {
      _correctCount++;
    } else {
      _wrongCount++;
    }
  }

  Future<void> _recordLog(StudyItem item, bool isCorrect) async {
    final now = DateTime.now();
    await _db.insertStudyLog(
      StudyLog(
        courseId: item.courseId,
        topicId: item.topicId,
        cardId: item.card?.id,
        questionId: item.question?.id,
        itemType: item.type,
        isCorrect: isCorrect,
        studiedAt: now,
        studyDate: StudyCard.formatDateKey(now),
      ),
    );

    _todayStudyCount = await _db.getTodayStudyCount();
    if (_todayStudyCount >= _settings.dailyGoal) {
      final newlyCompleted = await _settings.markDailyGoalCompleted();
      if (newlyCompleted) _goalCompletedEvent = true;
    }
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
