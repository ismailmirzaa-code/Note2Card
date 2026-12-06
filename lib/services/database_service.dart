import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/course.dart';
import '../models/question.dart';
import '../models/stats_models.dart';
import '../models/study_card.dart';
import '../models/study_log.dart';
import '../models/topic.dart';

/// Local SQLite database service storing courses, topics, cards, questions, and study logs.
class DatabaseService {
  DatabaseService._();

  static final DatabaseService instance = DatabaseService._();

  static const String _dbName = 'study_notes_srs.db';
  static const int _dbVersion = 1;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);

    return openDatabase(
      fullPath,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE courses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        mode TEXT NOT NULL,
        language_code TEXT,
        description TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE topics (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        course_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        summary TEXT NOT NULL,
        raw_note TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE cards (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        topic_id INTEGER NOT NULL,
        course_id INTEGER NOT NULL,
        front TEXT NOT NULL,
        back TEXT NOT NULL,
        article TEXT,
        plural_or_form TEXT,
        example_sentence TEXT,
        extra_note TEXT,
        ease_factor REAL NOT NULL DEFAULT 2.5,
        interval_days INTEGER NOT NULL DEFAULT 0,
        repetitions INTEGER NOT NULL DEFAULT 0,
        next_review_date TEXT NOT NULL,
        wrong_count INTEGER NOT NULL DEFAULT 0,
        weak_streak INTEGER NOT NULL DEFAULT 0,
        is_weak INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        FOREIGN KEY (topic_id) REFERENCES topics (id) ON DELETE CASCADE,
        FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE questions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        topic_id INTEGER NOT NULL,
        course_id INTEGER NOT NULL,
        type TEXT NOT NULL,
        prompt TEXT NOT NULL,
        options_json TEXT,
        correct_answer TEXT NOT NULL,
        explanation TEXT,
        wrong_count INTEGER NOT NULL DEFAULT 0,
        weak_streak INTEGER NOT NULL DEFAULT 0,
        is_weak INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        FOREIGN KEY (topic_id) REFERENCES topics (id) ON DELETE CASCADE,
        FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE study_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        course_id INTEGER NOT NULL,
        topic_id INTEGER NOT NULL,
        card_id INTEGER,
        question_id INTEGER,
        item_type TEXT NOT NULL,
        is_correct INTEGER NOT NULL,
        studied_at TEXT NOT NULL,
        study_date TEXT NOT NULL,
        FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE CASCADE,
        FOREIGN KEY (topic_id) REFERENCES topics (id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_topics_course_id ON topics (course_id)',
    );
    await db.execute(
      'CREATE INDEX idx_cards_topic_id ON cards (topic_id)',
    );
    await db.execute(
      'CREATE INDEX idx_cards_course_id ON cards (course_id)',
    );
    await db.execute(
      'CREATE INDEX idx_cards_next_review ON cards (next_review_date)',
    );
    await db.execute(
      'CREATE INDEX idx_questions_topic_id ON questions (topic_id)',
    );
    await db.execute(
      'CREATE INDEX idx_study_logs_study_date ON study_logs (study_date)',
    );
    await db.execute(
      'CREATE INDEX idx_study_logs_topic_id ON study_logs (topic_id)',
    );
  }

  // ---------------------------------------------------------------------------
  // Courses
  // ---------------------------------------------------------------------------

  Future<int> insertCourse(Course course) async {
    final db = await database;
    return db.insert('courses', course.toMap());
  }

  Future<int> updateCourse(Course course) async {
    final db = await database;
    return db.update(
      'courses',
      course.toMap(),
      where: 'id = ?',
      whereArgs: [course.id],
    );
  }

  Future<int> deleteCourse(int courseId) async {
    final db = await database;
    return db.delete(
      'courses',
      where: 'id = ?',
      whereArgs: [courseId],
    );
  }

  Future<Course?> getCourseById(int courseId) async {
    final db = await database;
    final rows = await db.query(
      'courses',
      where: 'id = ?',
      whereArgs: [courseId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Course.fromMap(rows.first);
  }

  Future<List<CourseWithStats>> getCoursesWithStats() async {
    final db = await database;
    final todayKey = StudyCard.formatDateKey(DateTime.now());

    final rows = await db.rawQuery('''
      SELECT
        c.*,
        (SELECT COUNT(*) FROM topics t WHERE t.course_id = c.id) AS topic_count,
        (SELECT COUNT(*) FROM cards ca WHERE ca.course_id = c.id) AS card_count,
        (SELECT COUNT(*) FROM cards ca WHERE ca.course_id = c.id AND ca.next_review_date <= ?) AS due_card_count
      FROM courses c
      ORDER BY c.created_at DESC
    ''', [todayKey]);

    return rows.map((row) {
      return CourseWithStats(
        course: Course.fromMap(row),
        topicCount: (row['topic_count'] as num?)?.toInt() ?? 0,
        cardCount: (row['card_count'] as num?)?.toInt() ?? 0,
        dueCardCount: (row['due_card_count'] as num?)?.toInt() ?? 0,
      );
    }).toList();
  }

  // ---------------------------------------------------------------------------
  // Topics, Cards & Questions
  // ---------------------------------------------------------------------------

  Future<List<TopicWithStats>> getTopicsWithStats(int courseId) async {
    final db = await database;
    final todayKey = StudyCard.formatDateKey(DateTime.now());

    final rows = await db.rawQuery('''
      SELECT
        t.*,
        (SELECT COUNT(*) FROM cards ca WHERE ca.topic_id = t.id) AS card_count,
        (SELECT COUNT(*) FROM questions q WHERE q.topic_id = t.id) AS question_count,
        (SELECT COUNT(*) FROM cards ca WHERE ca.topic_id = t.id AND ca.next_review_date <= ?) AS due_card_count
      FROM topics t
      WHERE t.course_id = ?
      ORDER BY t.created_at DESC
    ''', [todayKey, courseId]);

    return rows.map((row) {
      return TopicWithStats(
        topic: Topic.fromMap(row),
        cardCount: (row['card_count'] as num?)?.toInt() ?? 0,
        questionCount: (row['question_count'] as num?)?.toInt() ?? 0,
        dueCardCount: (row['due_card_count'] as num?)?.toInt() ?? 0,
      );
    }).toList();
  }

  Future<int> insertTopicWithContent({
    required Topic topic,
    required List<StudyCard> cards,
    required List<Question> questions,
  }) async {
    final db = await database;
    return db.transaction((txn) async {
      final topicId = await txn.insert('topics', topic.toMap());
      for (final card in cards) {
        await txn.insert(
          'cards',
          card.copyWith(topicId: topicId, courseId: topic.courseId).toMap(),
        );
      }
      for (final question in questions) {
        await txn.insert(
          'questions',
          question.copyWith(topicId: topicId, courseId: topic.courseId).toMap(),
        );
      }
      return topicId;
    });
  }

  Future<int> deleteTopic(int topicId) async {
    final db = await database;
    return db.delete(
      'topics',
      where: 'id = ?',
      whereArgs: [topicId],
    );
  }

  Future<List<StudyCard>> getCardsByTopic(int topicId) async {
    final db = await database;
    final rows = await db.query(
      'cards',
      where: 'topic_id = ?',
      whereArgs: [topicId],
      orderBy: 'id ASC',
    );
    return rows.map(StudyCard.fromMap).toList();
  }

  Future<List<Question>> getQuestionsByTopic(int topicId) async {
    final db = await database;
    final rows = await db.query(
      'questions',
      where: 'topic_id = ?',
      whereArgs: [topicId],
      orderBy: 'id ASC',
    );
    return rows.map(Question.fromMap).toList();
  }

  // ---------------------------------------------------------------------------
  // Dashboard & Summary Queries
  // ---------------------------------------------------------------------------

  Future<int> getDueCardsCount() async {
    final db = await database;
    final todayKey = StudyCard.formatDateKey(DateTime.now());
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM cards WHERE next_review_date <= ?',
      [todayKey],
    );
    return (result.first['cnt'] as num?)?.toInt() ?? 0;
  }

  Future<int> getWeakItemsCount() async {
    final db = await database;
    final cardResult = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM cards WHERE is_weak = 1',
    );
    final questionResult = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM questions WHERE is_weak = 1',
    );
    final cardCount = (cardResult.first['cnt'] as num?)?.toInt() ?? 0;
    final questionCount = (questionResult.first['cnt'] as num?)?.toInt() ?? 0;
    return cardCount + questionCount;
  }

  Future<int> getTodayStudyCount() async {
    final db = await database;
    final todayKey = StudyCard.formatDateKey(DateTime.now());
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM study_logs WHERE study_date = ?',
      [todayKey],
    );
    return (result.first['cnt'] as num?)?.toInt() ?? 0;
  }

  Future<Map<String, int>> getLast7DaysActivity() async {
    final db = await database;
    final now = DateTime.now();
    final startDate = now.subtract(const Duration(days: 6));
    final startKey = StudyCard.formatDateKey(startDate);

    final rows = await db.rawQuery('''
      SELECT study_date, COUNT(*) AS cnt
      FROM study_logs
      WHERE study_date >= ?
      GROUP BY study_date
    ''', [startKey]);

    final activity = <String, int>{};
    for (var i = 6; i >= 0; i--) {
      final dateKey = StudyCard.formatDateKey(now.subtract(Duration(days: i)));
      activity[dateKey] = 0;
    }
    for (final row in rows) {
      final date = row['study_date'] as String?;
      if (date != null && activity.containsKey(date)) {
        activity[date] = (row['cnt'] as num?)?.toInt() ?? 0;
      }
    }
    return activity;
  }

  Future<Map<String, dynamic>> getBasicStatsSummary() async {
    final db = await database;
    final learnedRows = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM cards WHERE repetitions > 0',
    );
    final totalCardRows = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM cards',
    );
    final logRows = await db.rawQuery('''
      SELECT
        COUNT(*) AS total_logs,
        COALESCE(SUM(CASE WHEN is_correct = 1 THEN 1 ELSE 0 END), 0) AS correct_logs
      FROM study_logs
    ''');

    final learnedCards = (learnedRows.first['cnt'] as num?)?.toInt() ?? 0;
    final totalCards = (totalCardRows.first['cnt'] as num?)?.toInt() ?? 0;
    final totalLogs = (logRows.first['total_logs'] as num?)?.toInt() ?? 0;
    final correctLogs = (logRows.first['correct_logs'] as num?)?.toInt() ?? 0;

    return {
      'learned_cards': learnedCards,
      'total_cards': totalCards,
      'total_logs': totalLogs,
      'correct_logs': correctLogs,
    };
  }

  /// Returns counts of New / Learning / Mastered cards across all courses.
  Future<MasteryDistribution> getMasteryDistribution() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN repetitions = 0 THEN 1 ELSE 0 END), 0) AS new_count,
        COALESCE(SUM(CASE WHEN repetitions >= 3 AND interval_days >= 21 THEN 1 ELSE 0 END), 0) AS mastered_count,
        COALESCE(SUM(CASE WHEN repetitions > 0 AND NOT (repetitions >= 3 AND interval_days >= 21) THEN 1 ELSE 0 END), 0) AS learning_count
      FROM cards
    ''');

    final row = rows.first;
    return MasteryDistribution(
      newCount: (row['new_count'] as num?)?.toInt() ?? 0,
      learningCount: (row['learning_count'] as num?)?.toInt() ?? 0,
      masteredCount: (row['mastered_count'] as num?)?.toInt() ?? 0,
    );
  }

  /// Returns studied topics sorted by lowest accuracy first so weak topics stand out.
  Future<List<TopicPerformance>> getTopicPerformanceStats() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        t.id AS topic_id,
        t.course_id AS course_id,
        t.title AS topic_title,
        c.name AS course_name,
        COUNT(sl.id) AS total_attempts,
        COALESCE(SUM(CASE WHEN sl.is_correct = 1 THEN 1 ELSE 0 END), 0) AS correct_attempts,
        (SELECT COUNT(*) FROM cards ca WHERE ca.topic_id = t.id) AS card_count
      FROM topics t
      INNER JOIN courses c ON c.id = t.course_id
      INNER JOIN study_logs sl ON sl.topic_id = t.id
      GROUP BY t.id, t.course_id, t.title, c.name
      HAVING COUNT(sl.id) > 0
      ORDER BY (CAST(correct_attempts AS REAL) / COUNT(sl.id)) ASC, COUNT(sl.id) DESC
    ''');

    final list = rows.map((row) {
      return TopicPerformance(
        topicId: (row['topic_id'] as num).toInt(),
        courseId: (row['course_id'] as num).toInt(),
        topicTitle: row['topic_title'] as String? ?? '',
        courseName: row['course_name'] as String? ?? '',
        totalAttempts: (row['total_attempts'] as num?)?.toInt() ?? 0,
        correctAttempts: (row['correct_attempts'] as num?)?.toInt() ?? 0,
        cardCount: (row['card_count'] as num?)?.toInt() ?? 0,
      );
    }).toList();

    list.sort(TopicPerformance.compareWeakestFirst);
    return list;
  }

  // ---------------------------------------------------------------------------
  // Full Export / Import for JSON Backup
  // ---------------------------------------------------------------------------

  Future<Map<String, List<Map<String, dynamic>>>> exportAllTables() async {
    final db = await database;
    final courses = await db.query('courses', orderBy: 'id ASC');
    final topics = await db.query('topics', orderBy: 'id ASC');
    final cards = await db.query('cards', orderBy: 'id ASC');
    final questions = await db.query('questions', orderBy: 'id ASC');
    final studyLogs = await db.query('study_logs', orderBy: 'id ASC');

    return {
      'courses': courses.map((e) => Map<String, dynamic>.from(e)).toList(),
      'topics': topics.map((e) => Map<String, dynamic>.from(e)).toList(),
      'cards': cards.map((e) => Map<String, dynamic>.from(e)).toList(),
      'questions': questions.map((e) => Map<String, dynamic>.from(e)).toList(),
      'study_logs': studyLogs.map((e) => Map<String, dynamic>.from(e)).toList(),
    };
  }

  /// Restores all 5 tables atomically in either overwrite or merge (ID-remapped) mode.
  Future<void> importAllTables({
    required List<Map<String, dynamic>> courses,
    required List<Map<String, dynamic>> topics,
    required List<Map<String, dynamic>> cards,
    required List<Map<String, dynamic>> questions,
    required List<Map<String, dynamic>> studyLogs,
    required bool overwriteExisting,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      if (overwriteExisting) {
        await txn.delete('study_logs');
        await txn.delete('questions');
        await txn.delete('cards');
        await txn.delete('topics');
        await txn.delete('courses');

        for (final row in courses) {
          await txn.insert('courses', _sanitizeCourseRow(row, includeId: true));
        }
        for (final row in topics) {
          await txn.insert('topics', _sanitizeTopicRow(row, includeId: true));
        }
        for (final row in cards) {
          await txn.insert('cards', _sanitizeCardRow(row, includeId: true));
        }
        for (final row in questions) {
          await txn.insert(
            'questions',
            _sanitizeQuestionRow(row, includeId: true),
          );
        }
        for (final row in studyLogs) {
          await txn.insert(
            'study_logs',
            _sanitizeStudyLogRow(row, includeId: true),
          );
        }
        return;
      }

      // Merge mode: insert new rows and remap foreign keys safely without ID collisions.
      final courseIdMap = <int, int>{};
      final topicIdMap = <int, int>{};
      final cardIdMap = <int, int>{};
      final questionIdMap = <int, int>{};

      for (final row in courses) {
        final oldId = (row['id'] as num).toInt();
        final newId = await txn.insert(
          'courses',
          _sanitizeCourseRow(row, includeId: false),
        );
        courseIdMap[oldId] = newId;
      }

      for (final row in topics) {
        final oldId = (row['id'] as num).toInt();
        final mappedCourseId = courseIdMap[(row['course_id'] as num).toInt()];
        if (mappedCourseId == null) continue;
        final newId = await txn.insert(
          'topics',
          _sanitizeTopicRow(
            row,
            includeId: false,
            overrideCourseId: mappedCourseId,
          ),
        );
        topicIdMap[oldId] = newId;
      }

      for (final row in cards) {
        final oldId = (row['id'] as num).toInt();
        final mappedCourseId = courseIdMap[(row['course_id'] as num).toInt()];
        final mappedTopicId = topicIdMap[(row['topic_id'] as num).toInt()];
        if (mappedCourseId == null || mappedTopicId == null) continue;
        final newId = await txn.insert(
          'cards',
          _sanitizeCardRow(
            row,
            includeId: false,
            overrideCourseId: mappedCourseId,
            overrideTopicId: mappedTopicId,
          ),
        );
        cardIdMap[oldId] = newId;
      }

      for (final row in questions) {
        final oldId = (row['id'] as num).toInt();
        final mappedCourseId = courseIdMap[(row['course_id'] as num).toInt()];
        final mappedTopicId = topicIdMap[(row['topic_id'] as num).toInt()];
        if (mappedCourseId == null || mappedTopicId == null) continue;
        final newId = await txn.insert(
          'questions',
          _sanitizeQuestionRow(
            row,
            includeId: false,
            overrideCourseId: mappedCourseId,
            overrideTopicId: mappedTopicId,
          ),
        );
        questionIdMap[oldId] = newId;
      }

      for (final row in studyLogs) {
        final mappedCourseId = courseIdMap[(row['course_id'] as num).toInt()];
        final mappedTopicId = topicIdMap[(row['topic_id'] as num).toInt()];
        if (mappedCourseId == null || mappedTopicId == null) continue;
        final oldCardId = (row['card_id'] as num?)?.toInt();
        final oldQuestionId = (row['question_id'] as num?)?.toInt();
        await txn.insert(
          'study_logs',
          _sanitizeStudyLogRow(
            row,
            includeId: false,
            overrideCourseId: mappedCourseId,
            overrideTopicId: mappedTopicId,
            overrideCardId: oldCardId == null ? null : cardIdMap[oldCardId],
            overrideQuestionId:
                oldQuestionId == null ? null : questionIdMap[oldQuestionId],
          ),
        );
      }
    });
  }

  Map<String, dynamic> _sanitizeCourseRow(
    Map<String, dynamic> row, {
    required bool includeId,
  }) {
    return {
      if (includeId && row['id'] != null) 'id': (row['id'] as num).toInt(),
      'name': row['name'].toString(),
      'mode': CourseMode.fromString(row['mode']?.toString()).dbValue,
      'language_code': row['language_code']?.toString(),
      'description': row['description']?.toString(),
      'created_at':
          row['created_at']?.toString() ?? DateTime.now().toIso8601String(),
    };
  }

  Map<String, dynamic> _sanitizeTopicRow(
    Map<String, dynamic> row, {
    required bool includeId,
    int? overrideCourseId,
  }) {
    return {
      if (includeId && row['id'] != null) 'id': (row['id'] as num).toInt(),
      'course_id': overrideCourseId ?? (row['course_id'] as num).toInt(),
      'title': row['title'].toString(),
      'summary': row['summary']?.toString() ?? '',
      'raw_note': row['raw_note']?.toString(),
      'created_at':
          row['created_at']?.toString() ?? DateTime.now().toIso8601String(),
    };
  }

  Map<String, dynamic> _sanitizeCardRow(
    Map<String, dynamic> row, {
    required bool includeId,
    int? overrideCourseId,
    int? overrideTopicId,
  }) {
    return {
      if (includeId && row['id'] != null) 'id': (row['id'] as num).toInt(),
      'topic_id': overrideTopicId ?? (row['topic_id'] as num).toInt(),
      'course_id': overrideCourseId ?? (row['course_id'] as num).toInt(),
      'front': row['front'].toString(),
      'back': row['back'].toString(),
      'article': row['article']?.toString(),
      'plural_or_form': row['plural_or_form']?.toString(),
      'example_sentence': row['example_sentence']?.toString(),
      'extra_note': row['extra_note']?.toString(),
      'ease_factor': (row['ease_factor'] as num?)?.toDouble() ?? 2.5,
      'interval_days': (row['interval_days'] as num?)?.toInt() ?? 0,
      'repetitions': (row['repetitions'] as num?)?.toInt() ?? 0,
      'next_review_date': row['next_review_date']?.toString() ??
          StudyCard.formatDateKey(DateTime.now()),
      'wrong_count': (row['wrong_count'] as num?)?.toInt() ?? 0,
      'weak_streak': (row['weak_streak'] as num?)?.toInt() ?? 0,
      'is_weak': (row['is_weak'] as num?)?.toInt() == 1 ? 1 : 0,
      'created_at':
          row['created_at']?.toString() ?? DateTime.now().toIso8601String(),
    };
  }

  Map<String, dynamic> _sanitizeQuestionRow(
    Map<String, dynamic> row, {
    required bool includeId,
    int? overrideCourseId,
    int? overrideTopicId,
  }) {
    return {
      if (includeId && row['id'] != null) 'id': (row['id'] as num).toInt(),
      'topic_id': overrideTopicId ?? (row['topic_id'] as num).toInt(),
      'course_id': overrideCourseId ?? (row['course_id'] as num).toInt(),
      'type': QuestionType.fromString(row['type']?.toString()).dbValue,
      'prompt': row['prompt'].toString(),
      'options_json': row['options_json']?.toString(),
      'correct_answer': row['correct_answer'].toString(),
      'explanation': row['explanation']?.toString(),
      'wrong_count': (row['wrong_count'] as num?)?.toInt() ?? 0,
      'weak_streak': (row['weak_streak'] as num?)?.toInt() ?? 0,
      'is_weak': (row['is_weak'] as num?)?.toInt() == 1 ? 1 : 0,
      'created_at':
          row['created_at']?.toString() ?? DateTime.now().toIso8601String(),
    };
  }

  Map<String, dynamic> _sanitizeStudyLogRow(
    Map<String, dynamic> row, {
    required bool includeId,
    int? overrideCourseId,
    int? overrideTopicId,
    int? overrideCardId,
    int? overrideQuestionId,
  }) {
    final studiedAt =
        row['studied_at']?.toString() ?? DateTime.now().toIso8601String();
    final parsedDate = DateTime.tryParse(studiedAt) ?? DateTime.now();
    return {
      if (includeId && row['id'] != null) 'id': (row['id'] as num).toInt(),
      'course_id': overrideCourseId ?? (row['course_id'] as num).toInt(),
      'topic_id': overrideTopicId ?? (row['topic_id'] as num).toInt(),
      'card_id': overrideCardId ?? (row['card_id'] as num?)?.toInt(),
      'question_id':
          overrideQuestionId ?? (row['question_id'] as num?)?.toInt(),
      'item_type': StudyItemType.fromString(row['item_type']?.toString()).dbValue,
      'is_correct': (row['is_correct'] as num?)?.toInt() == 1 ? 1 : 0,
      'studied_at': studiedAt,
      'study_date':
          row['study_date']?.toString() ?? StudyCard.formatDateKey(parsedDate),
    };
  }

  // ---------------------------------------------------------------------------
  // Study Engine Queries
  // ---------------------------------------------------------------------------

  Future<List<Course>> getAllCourses() async {
    final db = await database;
    final rows = await db.query('courses', orderBy: 'created_at DESC');
    return rows.map(Course.fromMap).toList();
  }

  /// Cards with `next_review_date <= today`, most overdue and most-missed first.
  Future<List<StudyCard>> getDueCards({int limit = 40}) async {
    final db = await database;
    final todayKey = StudyCard.formatDateKey(DateTime.now());
    final rows = await db.query(
      'cards',
      where: 'next_review_date <= ?',
      whereArgs: [todayKey],
      orderBy: 'next_review_date ASC, wrong_count DESC, id ASC',
      limit: limit,
    );
    return rows.map(StudyCard.fromMap).toList();
  }

  Future<List<StudyCard>> getCardsByCourse(int courseId) async {
    final db = await database;
    final rows = await db.query(
      'cards',
      where: 'course_id = ?',
      whereArgs: [courseId],
      orderBy: 'id ASC',
    );
    return rows.map(StudyCard.fromMap).toList();
  }

  Future<List<Question>> getQuestionsByCourse(int courseId) async {
    final db = await database;
    final rows = await db.query(
      'questions',
      where: 'course_id = ?',
      whereArgs: [courseId],
      orderBy: 'id ASC',
    );
    return rows.map(Question.fromMap).toList();
  }

  Future<List<Question>> getQuestionsByTopicIds(List<int> topicIds) async {
    if (topicIds.isEmpty) return const [];
    final db = await database;
    final placeholders = List.filled(topicIds.length, '?').join(', ');
    final rows = await db.query(
      'questions',
      where: 'topic_id IN ($placeholders)',
      whereArgs: topicIds,
      orderBy: 'wrong_count DESC, id ASC',
    );
    return rows.map(Question.fromMap).toList();
  }

  Future<List<StudyCard>> getWeakCards() async {
    final db = await database;
    final rows = await db.query(
      'cards',
      where: 'is_weak = 1',
      orderBy: 'wrong_count DESC, id ASC',
    );
    return rows.map(StudyCard.fromMap).toList();
  }

  Future<List<Question>> getWeakQuestions() async {
    final db = await database;
    final rows = await db.query(
      'questions',
      where: 'is_weak = 1',
      orderBy: 'wrong_count DESC, id ASC',
    );
    return rows.map(Question.fromMap).toList();
  }

  /// Persists SM-2 fields, wrong count, and Weak Points state of a card.
  Future<void> updateCardProgress(StudyCard card) async {
    if (card.id == null) return;
    final db = await database;
    await db.update(
      'cards',
      {
        'ease_factor': card.easeFactor,
        'interval_days': card.intervalDays,
        'repetitions': card.repetitions,
        'next_review_date': card.nextReviewDate,
        'wrong_count': card.wrongCount,
        'weak_streak': card.weakStreak,
        'is_weak': card.isWeak ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [card.id],
    );
  }

  /// Persists wrong count and Weak Points state of a question.
  Future<void> updateQuestionProgress(Question question) async {
    if (question.id == null) return;
    final db = await database;
    await db.update(
      'questions',
      {
        'wrong_count': question.wrongCount,
        'weak_streak': question.weakStreak,
        'is_weak': question.isWeak ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [question.id],
    );
  }

  Future<int> insertStudyLog(StudyLog log) async {
    final db = await database;
    return db.insert('study_logs', log.toMap());
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
