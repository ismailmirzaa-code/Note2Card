import 'package:flutter_test/flutter_test.dart';
import 'package:study_notes_srs/models/course.dart';
import 'package:study_notes_srs/models/question.dart';
import 'package:study_notes_srs/models/study_card.dart';
import 'package:study_notes_srs/models/study_log.dart';
import 'package:study_notes_srs/models/topic.dart';
import 'package:study_notes_srs/theme/app_theme.dart';

void main() {
  group('Model serialization', () {
    test('Course round-trips to and from Map', () {
      final now = DateTime(2026, 12, 3, 10, 30);
      final course = Course(
        id: 1,
        name: 'Almanca A2',
        mode: CourseMode.language,
        languageCode: 'de-DE',
        description: 'Günlük notlar',
        createdAt: now,
      );

      final restored = Course.fromMap(course.toMap());
      expect(restored.id, 1);
      expect(restored.name, 'Almanca A2');
      expect(restored.mode, CourseMode.language);
      expect(restored.isLanguageMode, isTrue);
      expect(restored.isGerman, isTrue);
      expect(restored.languageCode, 'de-DE');
      expect(restored.description, 'Günlük notlar');
    });

    test('StudyCard mastery level and Map round-trip', () {
      final card = StudyCard(
        id: 7,
        topicId: 2,
        courseId: 1,
        front: 'Tisch',
        back: 'Masa',
        article: 'der',
        pluralOrForm: 'die Tische',
        exampleSentence: 'Der Tisch ist groß.',
        nextReviewDate: '2026-12-03',
        createdAt: DateTime(2026, 12, 3),
      );

      expect(card.masteryLevel, CardMasteryLevel.newCard);
      expect(AppTheme.articleColor(card.article), AppTheme.articleDer);
      expect(AppTheme.articleColor('die'), AppTheme.articleDie);
      expect(AppTheme.articleColor('das'), AppTheme.articleDas);

      final restored = StudyCard.fromMap(card.toMap());
      expect(restored.front, 'Tisch');
      expect(restored.article, 'der');
      expect(restored.easeFactor, 2.5);
    });

    test('Question options JSON round-trip', () {
      final question = Question(
        id: 3,
        topicId: 2,
        courseId: 1,
        type: QuestionType.mcq,
        prompt: 'Hangisi doğru artikel?',
        options: const ['der', 'die', 'das', 'den'],
        correctAnswer: 'der',
        explanation: 'Tisch maskulin bir isimdir.',
        createdAt: DateTime(2026, 12, 3),
      );

      final restored = Question.fromMap(question.toMap());
      expect(restored.type, QuestionType.mcq);
      expect(restored.options, ['der', 'die', 'das', 'den']);
      expect(restored.correctAnswer, 'der');
    });

    test('Topic and StudyLog round-trip', () {
      final topic = Topic(
        id: 4,
        courseId: 1,
        title: 'Ev Eşyaları',
        summary: '- Artikel kuralları',
        createdAt: DateTime(2026, 12, 3),
      );
      final log = StudyLog(
        id: 9,
        courseId: 1,
        topicId: 4,
        cardId: 7,
        itemType: StudyItemType.article,
        isCorrect: true,
        studiedAt: DateTime(2026, 12, 3, 12, 0),
        studyDate: '2026-12-03',
      );

      expect(Topic.fromMap(topic.toMap()).title, 'Ev Eşyaları');
      final restoredLog = StudyLog.fromMap(log.toMap());
      expect(restoredLog.itemType, StudyItemType.article);
      expect(restoredLog.isCorrect, isTrue);
    });
  });
}
