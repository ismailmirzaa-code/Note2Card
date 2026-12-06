import 'package:flutter/foundation.dart';

import '../models/course.dart';
import '../models/note_analysis_result.dart';
import '../models/question.dart';
import '../models/stats_models.dart';
import '../models/study_card.dart';
import '../models/topic.dart';
import '../services/database_service.dart';

/// Manages course list, topic summaries, and dashboard counters from local SQLite.
class CourseProvider extends ChangeNotifier {
  CourseProvider({DatabaseService? databaseService})
      : _db = databaseService ?? DatabaseService.instance;

  final DatabaseService _db;

  bool _isLoading = false;
  String? _errorMessage;
  List<CourseWithStats> _courses = const [];
  int _dueCardsCount = 0;
  int _weakItemsCount = 0;
  int _todayStudyCount = 0;
  Map<String, int> _last7DaysActivity = const {};
  int _learnedCardsCount = 0;
  int _totalCardsCount = 0;
  int _totalStudyLogs = 0;
  int _correctStudyLogs = 0;
  MasteryDistribution _masteryDistribution = MasteryDistribution.empty;
  List<TopicPerformance> _topicPerformances = const [];

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<CourseWithStats> get courses => _courses;
  int get dueCardsCount => _dueCardsCount;
  int get weakItemsCount => _weakItemsCount;
  int get todayStudyCount => _todayStudyCount;
  Map<String, int> get last7DaysActivity => _last7DaysActivity;
  int get learnedCardsCount => _learnedCardsCount;
  int get totalCardsCount => _totalCardsCount;
  int get totalStudyLogs => _totalStudyLogs;
  int get correctStudyLogs => _correctStudyLogs;
  MasteryDistribution get masteryDistribution => _masteryDistribution;
  List<TopicPerformance> get topicPerformances => _topicPerformances;

  double get overallAccuracy {
    if (_totalStudyLogs == 0) return 0;
    return (_correctStudyLogs / _totalStudyLogs) * 100;
  }

  Future<void> loadAll() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _db.getCoursesWithStats(),
        _db.getDueCardsCount(),
        _db.getWeakItemsCount(),
        _db.getTodayStudyCount(),
        _db.getLast7DaysActivity(),
        _db.getBasicStatsSummary(),
        _db.getMasteryDistribution(),
        _db.getTopicPerformanceStats(),
      ]);

      _courses = results[0] as List<CourseWithStats>;
      _dueCardsCount = results[1] as int;
      _weakItemsCount = results[2] as int;
      _todayStudyCount = results[3] as int;
      _last7DaysActivity = results[4] as Map<String, int>;

      final summary = results[5] as Map<String, dynamic>;
      _learnedCardsCount = summary['learned_cards'] as int? ?? 0;
      _totalCardsCount = summary['total_cards'] as int? ?? 0;
      _totalStudyLogs = summary['total_logs'] as int? ?? 0;
      _correctStudyLogs = summary['correct_logs'] as int? ?? 0;

      _masteryDistribution = results[6] as MasteryDistribution;
      _topicPerformances = results[7] as List<TopicPerformance>;
    } catch (e) {
      _errorMessage = 'Veriler yüklenirken bir hata oluştu: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Course?> createCourse({
    required String name,
    required CourseMode mode,
    String? languageCode,
    String? description,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return null;

    final trimmedDesc = description?.trim();
    final newCourse = Course(
      name: trimmedName,
      mode: mode,
      languageCode: mode == CourseMode.language
          ? (languageCode ?? 'de-DE')
          : null,
      description:
          (trimmedDesc == null || trimmedDesc.isEmpty) ? null : trimmedDesc,
      createdAt: DateTime.now(),
    );

    final id = await _db.insertCourse(newCourse);
    await loadAll();
    return newCourse.copyWith(id: id);
  }

  Future<void> updateCourse(Course course) async {
    if (course.id == null) return;
    await _db.updateCourse(course);
    await loadAll();
  }

  Future<void> deleteCourse(int courseId) async {
    await _db.deleteCourse(courseId);
    await loadAll();
  }

  Future<List<TopicWithStats>> getTopicsForCourse(int courseId) {
    return _db.getTopicsWithStats(courseId);
  }

  Future<List<StudyCard>> getCardsForTopic(int topicId) {
    return _db.getCardsByTopic(topicId);
  }

  Future<List<Question>> getQuestionsForTopic(int topicId) {
    return _db.getQuestionsByTopic(topicId);
  }

  /// Persists a user-approved Gemini analysis (topic, cards, questions) atomically.
  Future<int> saveAnalyzedTopic({
    required int courseId,
    required NoteAnalysisResult analysis,
    String? rawNote,
  }) async {
    final now = DateTime.now();
    final trimmedRaw = rawNote?.trim();

    final topic = Topic(
      courseId: courseId,
      title: analysis.topicTitle.trim().isEmpty
          ? 'Yeni Çalışma Konusu'
          : analysis.topicTitle.trim(),
      summary: analysis.summary.trim(),
      rawNote: (trimmedRaw == null || trimmedRaw.isEmpty) ? null : trimmedRaw,
      createdAt: now,
    );

    final cards = analysis.cards
        .where((c) => c.front.trim().isNotEmpty && c.back.trim().isNotEmpty)
        .map((c) => c.toStudyCard(courseId: courseId, createdAt: now))
        .toList();

    final questions = analysis.questions
        .where(
          (q) =>
              q.prompt.trim().isNotEmpty && q.correctAnswer.trim().isNotEmpty,
        )
        .map((q) => q.toQuestion(courseId: courseId, createdAt: now))
        .toList();

    final topicId = await _db.insertTopicWithContent(
      topic: topic,
      cards: cards,
      questions: questions,
    );

    await loadAll();
    return topicId;
  }

  Future<void> deleteTopic(int topicId) async {
    await _db.deleteTopic(topicId);
    await loadAll();
  }

  // ---------------------------------------------------------------------------
  // Weak Points (Hata Defteri)
  // ---------------------------------------------------------------------------

  Future<List<StudyCard>> getWeakCards() => _db.getWeakCards();

  Future<List<Question>> getWeakQuestions() => _db.getWeakQuestions();

  Future<Map<int, Course>> getCourseMap() async {
    final list = await _db.getAllCourses();
    return {
      for (final course in list)
        if (course.id != null) course.id!: course,
    };
  }

  Future<void> removeCardFromWeak(StudyCard card) async {
    if (card.id == null) return;
    await _db.updateCardProgress(card.copyWith(isWeak: false, weakStreak: 0));
    await loadAll();
  }

  Future<void> removeQuestionFromWeak(Question question) async {
    if (question.id == null) return;
    await _db.updateQuestionProgress(
      question.copyWith(isWeak: false, weakStreak: 0),
    );
    await loadAll();
  }
}
