import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'database_service.dart';
import 'settings_service.dart';

enum BackupRestoreMode {
  overwrite,
  merge,
}

/// User-facing Turkish exception thrown when backup export/import or validation fails.
class BackupException implements Exception {
  const BackupException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Validated representation of a full local SQLite backup file.
class BackupPayload {
  const BackupPayload({
    required this.schemaVersion,
    required this.exportedAt,
    required this.courses,
    required this.topics,
    required this.cards,
    required this.questions,
    required this.studyLogs,
    this.streakSummary,
  });

  static const int currentSchemaVersion = 1;
  static const String appIdentifier = 'study_notes_srs';

  final int schemaVersion;
  final DateTime exportedAt;
  final List<Map<String, dynamic>> courses;
  final List<Map<String, dynamic>> topics;
  final List<Map<String, dynamic>> cards;
  final List<Map<String, dynamic>> questions;
  final List<Map<String, dynamic>> studyLogs;

  /// Optional streak metadata (API key is intentionally never exported).
  final Map<String, dynamic>? streakSummary;

  int get totalRecords =>
      courses.length +
      topics.length +
      cards.length +
      questions.length +
      studyLogs.length;

  Map<String, dynamic> toJson() {
    return {
      'app': appIdentifier,
      'schema_version': schemaVersion,
      'exported_at': exportedAt.toIso8601String(),
      'tables': {
        'courses': courses,
        'topics': topics,
        'cards': cards,
        'questions': questions,
        'study_logs': studyLogs,
      },
      if (streakSummary != null) 'streak_summary': streakSummary,
    };
  }

  String toPrettyJson() {
    return const JsonEncoder.withIndent('  ').convert(toJson());
  }

  /// Parses and strictly validates a JSON backup string, throwing [BackupException] on any schema mismatch.
  factory BackupPayload.parseAndValidate(String jsonString) {
    final trimmed = jsonString.trim();
    if (trimmed.isEmpty) {
      throw const BackupException('Seçilen yedek dosyası boş.');
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(trimmed);
    } on FormatException {
      throw const BackupException(
        'Geçersiz JSON dosyası. Lütfen bu uygulamadan dışa aktarılmış bir yedek dosyası seçin.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const BackupException('Yedek dosyası beklenen JSON yapısında değil.');
    }

    final rawVersion = decoded['schema_version'];
    if (rawVersion is! int) {
      throw const BackupException(
        'Yedek dosyasında geçerli bir şema sürümü (schema_version) bulunamadı.',
      );
    }
    if (rawVersion > currentSchemaVersion || rawVersion < 1) {
      throw BackupException(
        'Desteklenmeyen yedek sürümü (v$rawVersion). Lütfen uygulamayı güncelleyin.',
      );
    }

    final tables = decoded['tables'];
    if (tables is! Map<String, dynamic>) {
      throw const BackupException(
        'Yedek dosyasında veritabanı tabloları (tables) eksik.',
      );
    }

    final courses = _readTableRows(tables, 'courses');
    final topics = _readTableRows(tables, 'topics');
    final cards = _readTableRows(tables, 'cards');
    final questions = _readTableRows(tables, 'questions');
    final studyLogs = _readTableRows(tables, 'study_logs');

    // Validate primary keys and foreign key integrity across all 5 tables.
    final courseIds = <int>{};
    for (var i = 0; i < courses.length; i++) {
      final row = courses[i];
      final id = _requireInt(row, 'id', 'courses', i);
      final name = _requireNonEmptyString(row, 'name', 'courses', i);
      final mode = row['mode']?.toString();
      if (mode != 'language' && mode != 'general') {
        throw BackupException(
          'Ders kaydı geçersiz mod içeriyor ("$name").',
        );
      }
      courseIds.add(id);
    }

    final topicIds = <int>{};
    for (var i = 0; i < topics.length; i++) {
      final row = topics[i];
      final id = _requireInt(row, 'id', 'topics', i);
      final courseId = _requireInt(row, 'course_id', 'topics', i);
      _requireNonEmptyString(row, 'title', 'topics', i);
      if (!courseIds.contains(courseId)) {
        throw BackupException(
          'Konu kaydı (#${i + 1}) mevcut olmayan bir derse (id: $courseId) bağlı.',
        );
      }
      topicIds.add(id);
    }

    for (var i = 0; i < cards.length; i++) {
      final row = cards[i];
      _requireInt(row, 'id', 'cards', i);
      final courseId = _requireInt(row, 'course_id', 'cards', i);
      final topicId = _requireInt(row, 'topic_id', 'cards', i);
      _requireNonEmptyString(row, 'front', 'cards', i);
      _requireNonEmptyString(row, 'back', 'cards', i);
      if (!courseIds.contains(courseId) || !topicIds.contains(topicId)) {
        throw BackupException(
          'Kart kaydı (#${i + 1}) geçersiz ders veya konu referansı içeriyor.',
        );
      }
    }

    for (var i = 0; i < questions.length; i++) {
      final row = questions[i];
      _requireInt(row, 'id', 'questions', i);
      final courseId = _requireInt(row, 'course_id', 'questions', i);
      final topicId = _requireInt(row, 'topic_id', 'questions', i);
      _requireNonEmptyString(row, 'prompt', 'questions', i);
      _requireNonEmptyString(row, 'correct_answer', 'questions', i);
      if (!courseIds.contains(courseId) || !topicIds.contains(topicId)) {
        throw BackupException(
          'Soru kaydı (#${i + 1}) geçersiz ders veya konu referansı içeriyor.',
        );
      }
    }

    for (var i = 0; i < studyLogs.length; i++) {
      final row = studyLogs[i];
      final courseId = _requireInt(row, 'course_id', 'study_logs', i);
      final topicId = _requireInt(row, 'topic_id', 'study_logs', i);
      if (!courseIds.contains(courseId) || !topicIds.contains(topicId)) {
        throw BackupException(
          'Çalışma geçmişi kaydı (#${i + 1}) geçersiz ders veya konu referansı içeriyor.',
        );
      }
    }

    final exportedAt =
        DateTime.tryParse(decoded['exported_at']?.toString() ?? '') ??
            DateTime.now();

    final rawStreak = decoded['streak_summary'];
    final streakSummary =
        rawStreak is Map<String, dynamic> ? Map<String, dynamic>.from(rawStreak) : null;

    return BackupPayload(
      schemaVersion: rawVersion,
      exportedAt: exportedAt,
      courses: courses,
      topics: topics,
      cards: cards,
      questions: questions,
      studyLogs: studyLogs,
      streakSummary: streakSummary,
    );
  }

  static List<Map<String, dynamic>> _readTableRows(
    Map<String, dynamic> tables,
    String key,
  ) {
    if (!tables.containsKey(key)) {
      throw BackupException('Yedek dosyasında "$key" tablosu eksik.');
    }
    final raw = tables[key];
    if (raw is! List) {
      throw BackupException('"$key" tablosu geçerli bir liste değil.');
    }
    final result = <Map<String, dynamic>>[];
    for (var i = 0; i < raw.length; i++) {
      final item = raw[i];
      if (item is! Map<String, dynamic>) {
        throw BackupException(
          '"$key" tablosundaki ${i + 1}. kayıt geçersiz biçimde.',
        );
      }
      result.add(Map<String, dynamic>.from(item));
    }
    return result;
  }

  static int _requireInt(
    Map<String, dynamic> row,
    String field,
    String table,
    int index,
  ) {
    final value = row[field];
    if (value is int) return value;
    if (value is num) return value.toInt();
    throw BackupException(
      '"$table" tablosundaki ${index + 1}. kayıtta "$field" alanı eksik veya geçersiz.',
    );
  }

  static String _requireNonEmptyString(
    Map<String, dynamic> row,
    String field,
    String table,
    int index,
  ) {
    final value = row[field]?.toString().trim() ?? '';
    if (value.isEmpty) {
      throw BackupException(
        '"$table" tablosundaki ${index + 1}. kayıtta "$field" alanı boş olamaz.',
      );
    }
    return value;
  }
}

/// Exports all SQLite tables to JSON and restores validated JSON backups.
class BackupService {
  BackupService({
    DatabaseService? databaseService,
    SettingsService? settingsService,
  })  : _db = databaseService ?? DatabaseService.instance,
        _settings = settingsService ?? SettingsService();

  final DatabaseService _db;
  final SettingsService _settings;

  /// Creates an in-memory [BackupPayload] from the current local database & streak metadata.
  Future<BackupPayload> buildPayload() async {
    final tables = await _db.exportAllTables();
    final currentStreak = await _settings.getCurrentStreak();
    final longestStreak = await _settings.getLongestStreak();
    final lastCompletedDate = await _settings.getLastCompletedDate();
    final completedGoalDates = await _settings.getCompletedGoalDates();

    return BackupPayload(
      schemaVersion: BackupPayload.currentSchemaVersion,
      exportedAt: DateTime.now(),
      courses: tables['courses'] ?? const [],
      topics: tables['topics'] ?? const [],
      cards: tables['cards'] ?? const [],
      questions: tables['questions'] ?? const [],
      studyLogs: tables['study_logs'] ?? const [],
      streakSummary: {
        'current_streak': currentStreak,
        'longest_streak': longestStreak,
        'last_completed_date': lastCompletedDate,
        'completed_goal_dates': completedGoalDates,
      },
    );
  }

  /// Writes all local data to a timestamped `.json` file and opens the system share sheet.
  Future<BackupPayload> exportAndShareBackup() async {
    final payload = await buildPayload();
    final jsonText = payload.toPrettyJson();

    final now = payload.exportedAt;
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
    final fileName = 'akilli_notlar_yedek_$stamp.json';

    try {
      final tempDir = await getTemporaryDirectory();
      final file = File(p.join(tempDir.path, fileName));
      await file.writeAsString(jsonText, encoding: utf8);

      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/json')],
        subject: 'Akıllı Notlar Veritabanı Yedeği',
        text:
            'Akıllı Notlar yerel yedeği (${payload.courses.length} ders, ${payload.topics.length} konu, ${payload.cards.length} kart).',
      );
      return payload;
    } catch (e) {
      throw BackupException('Yedek dosyası paylaşılırken hata oluştu: $e');
    }
  }

  /// Opens the file picker for a `.json` backup file and validates its schema.
  /// Returns `null` if the user cancels the picker.
  Future<BackupPayload?> pickAndValidateBackup() async {
    final FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
        withData: true,
      );
    } catch (e) {
      throw BackupException('Dosya seçici açılamadı: $e');
    }

    if (result == null || result.files.isEmpty) {
      return null;
    }

    final file = result.files.first;
    String content;
    try {
      if (file.bytes != null) {
        content = utf8.decode(file.bytes!);
      } else if (file.path != null) {
        content = await File(file.path!).readAsString(encoding: utf8);
      } else {
        throw const BackupException('Seçilen dosya okunamadı.');
      }
    } on FormatException {
      throw const BackupException(
        'Dosya UTF-8 metin biçiminde okunamadı. Lütfen geçerli bir JSON yedeği seçin.',
      );
    } catch (e) {
      if (e is BackupException) rethrow;
      throw BackupException('Yedek dosyası okunurken hata oluştu: $e');
    }

    return BackupPayload.parseAndValidate(content);
  }

  /// Restores a validated [BackupPayload] into SQLite using either overwrite or merge mode.
  Future<void> restoreBackup(
    BackupPayload payload, {
    required BackupRestoreMode mode,
  }) async {
    try {
      await _db.importAllTables(
        courses: payload.courses,
        topics: payload.topics,
        cards: payload.cards,
        questions: payload.questions,
        studyLogs: payload.studyLogs,
        overwriteExisting: mode == BackupRestoreMode.overwrite,
      );

      final streak = payload.streakSummary;
      if (mode == BackupRestoreMode.overwrite && streak != null) {
        final current = (streak['current_streak'] as num?)?.toInt() ?? 0;
        final longest = (streak['longest_streak'] as num?)?.toInt() ?? 0;
        final lastDate = streak['last_completed_date']?.toString();
        final rawDates = streak['completed_goal_dates'];
        final dates = rawDates is List
            ? rawDates.map((e) => e.toString()).toList()
            : <String>[];

        await _settings.saveStreak(
          currentStreak: current,
          longestStreak: longest,
          lastCompletedDate:
              (lastDate == null || lastDate.isEmpty) ? null : lastDate,
        );
        await _settings.setCompletedGoalDates(dates);
      }
    } catch (e) {
      throw BackupException('Yedek geri yüklenirken hata oluştu: $e');
    }
  }
}
