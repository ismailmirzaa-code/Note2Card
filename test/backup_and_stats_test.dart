import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:study_notes_srs/models/stats_models.dart';
import 'package:study_notes_srs/services/backup_service.dart';

Map<String, dynamic> _validBackupMap() {
  return {
    'app': BackupPayload.appIdentifier,
    'schema_version': BackupPayload.currentSchemaVersion,
    'exported_at': '2026-12-04T03:00:00.000',
    'tables': {
      'courses': [
        {
          'id': 1,
          'name': 'Almanca A2',
          'mode': 'language',
          'language_code': 'de-DE',
          'description': 'Günlük notlar',
          'created_at': '2026-12-01T10:00:00.000',
        },
      ],
      'topics': [
        {
          'id': 10,
          'course_id': 1,
          'title': 'Ev Eşyaları',
          'summary': '• der Tisch, die Lampe',
          'raw_note': null,
          'created_at': '2026-12-01T10:05:00.000',
        },
      ],
      'cards': [
        {
          'id': 100,
          'topic_id': 10,
          'course_id': 1,
          'front': 'Tisch',
          'back': 'Masa',
          'article': 'der',
          'plural_or_form': 'die Tische',
          'example_sentence': 'Der Tisch ist groß.',
          'extra_note': null,
          'ease_factor': 2.5,
          'interval_days': 6,
          'repetitions': 2,
          'next_review_date': '2026-12-10',
          'wrong_count': 0,
          'weak_streak': 0,
          'is_weak': 0,
          'created_at': '2026-12-01T10:05:00.000',
        },
      ],
      'questions': [
        {
          'id': 200,
          'topic_id': 10,
          'course_id': 1,
          'type': 'mcq',
          'prompt': '“Tisch” kelimesinin artikeli nedir?',
          'options_json': '["der","die","das","den"]',
          'correct_answer': 'der',
          'explanation': 'Tisch maskulin bir isimdir.',
          'wrong_count': 0,
          'weak_streak': 0,
          'is_weak': 0,
          'created_at': '2026-12-01T10:05:00.000',
        },
      ],
      'study_logs': [
        {
          'id': 300,
          'course_id': 1,
          'topic_id': 10,
          'card_id': 100,
          'question_id': null,
          'item_type': 'flashcard',
          'is_correct': 1,
          'studied_at': '2026-12-03T18:30:00.000',
          'study_date': '2026-12-03',
        },
      ],
    },
    'streak_summary': {
      'current_streak': 4,
      'longest_streak': 7,
      'last_completed_date': '2026-12-03',
      'completed_goal_dates': ['2026-12-01', '2026-12-02', '2026-12-03'],
    },
  };
}

void main() {
  group('BackupPayload serialization and schema validation', () {
    test('round-trips a valid 5-table JSON backup', () {
      final raw = jsonEncode(_validBackupMap());
      final payload = BackupPayload.parseAndValidate(raw);

      expect(payload.schemaVersion, 1);
      expect(payload.courses.length, 1);
      expect(payload.topics.length, 1);
      expect(payload.cards.length, 1);
      expect(payload.questions.length, 1);
      expect(payload.studyLogs.length, 1);
      expect(payload.totalRecords, 5);
      expect(payload.streakSummary?['current_streak'], 4);

      final reEncoded = payload.toPrettyJson();
      final reparsed = BackupPayload.parseAndValidate(reEncoded);
      expect(reparsed.cards.single['front'], 'Tisch');
      expect(reparsed.questions.single['correct_answer'], 'der');
    });

    test('rejects invalid JSON, unsupported versions, and missing tables', () {
      expect(
        () => BackupPayload.parseAndValidate(''),
        throwsA(isA<BackupException>()),
      );
      expect(
        () => BackupPayload.parseAndValidate('{not-valid-json'),
        throwsA(isA<BackupException>()),
      );

      final futureVersion = _validBackupMap()..['schema_version'] = 99;
      expect(
        () => BackupPayload.parseAndValidate(jsonEncode(futureVersion)),
        throwsA(isA<BackupException>()),
      );

      final missingTable = _validBackupMap();
      (missingTable['tables'] as Map<String, dynamic>).remove('study_logs');
      expect(
        () => BackupPayload.parseAndValidate(jsonEncode(missingTable)),
        throwsA(isA<BackupException>()),
      );
    });

    test('rejects broken foreign key references', () {
      final brokenFk = _validBackupMap();
      final topics =
          (brokenFk['tables'] as Map<String, dynamic>)['topics'] as List;
      (topics.first as Map<String, dynamic>)['course_id'] = 999;

      expect(
        () => BackupPayload.parseAndValidate(jsonEncode(brokenFk)),
        throwsA(isA<BackupException>()),
      );
    });
  });

  group('Stats models', () {
    test('MasteryDistribution computes ratios safely including empty state', () {
      expect(MasteryDistribution.empty.totalCount, 0);
      expect(MasteryDistribution.empty.masteredRatio, 0);

      const dist = MasteryDistribution(
        newCount: 5,
        learningCount: 3,
        masteredCount: 2,
      );
      expect(dist.totalCount, 10);
      expect(dist.newRatio, closeTo(0.5, 0.0001));
      expect(dist.learningRatio, closeTo(0.3, 0.0001));
      expect(dist.masteredRatio, closeTo(0.2, 0.0001));
    });

    test('TopicPerformance sorts weakest topics first', () {
      const strong = TopicPerformance(
        topicId: 1,
        courseId: 1,
        topicTitle: 'Güçlü Konu',
        courseName: 'Almanca',
        totalAttempts: 10,
        correctAttempts: 9,
        cardCount: 12,
      );
      const weak = TopicPerformance(
        topicId: 2,
        courseId: 1,
        topicTitle: 'Zayıf Konu',
        courseName: 'Almanca',
        totalAttempts: 8,
        correctAttempts: 3,
        cardCount: 10,
      );
      const medium = TopicPerformance(
        topicId: 3,
        courseId: 1,
        topicTitle: 'Orta Konu',
        courseName: 'Almanca',
        totalAttempts: 5,
        correctAttempts: 3,
        cardCount: 6,
      );

      final sorted = [strong, medium, weak]
        ..sort(TopicPerformance.compareWeakestFirst);

      expect(sorted.map((t) => t.topicTitle).toList(), [
        'Zayıf Konu',
        'Orta Konu',
        'Güçlü Konu',
      ]);
      expect(weak.accuracyPercent, closeTo(37.5, 0.01));
    });
  });
}
