import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_notes_srs/models/course.dart';
import 'package:study_notes_srs/models/question.dart';
import 'package:study_notes_srs/models/study_card.dart';
import 'package:study_notes_srs/models/study_log.dart';
import 'package:study_notes_srs/services/answer_checker.dart';
import 'package:study_notes_srs/services/srs_service.dart';
import 'package:study_notes_srs/services/study_session_builder.dart';
import 'package:study_notes_srs/services/weak_tracker.dart';
import 'package:study_notes_srs/widgets/special_char_bar.dart';

StudyCard _card({
  required int id,
  int courseId = 1,
  int topicId = 1,
  required String front,
  required String back,
  String? article,
  double easeFactor = 2.5,
  int intervalDays = 0,
  int repetitions = 0,
  bool isWeak = false,
  int weakStreak = 0,
}) {
  return StudyCard(
    id: id,
    topicId: topicId,
    courseId: courseId,
    front: front,
    back: back,
    article: article,
    easeFactor: easeFactor,
    intervalDays: intervalDays,
    repetitions: repetitions,
    nextReviewDate: '2026-12-03',
    isWeak: isWeak,
    weakStreak: weakStreak,
    createdAt: DateTime(2026, 12, 3),
  );
}

void main() {
  group('SrsService (SM-2)', () {
    const srs = SrsService();
    final today = DateTime(2026, 12, 3);

    test('Easy (5) progresses intervals 1 -> 6 -> round(6 * EF)', () {
      var card = _card(id: 1, front: 'Tisch', back: 'Masa', article: 'der');

      card = srs.applyReview(card, SrsService.qualityEasy, now: today);
      expect(card.repetitions, 1);
      expect(card.intervalDays, 1);
      expect(card.nextReviewDate, '2026-12-04');
      expect(card.easeFactor, greaterThan(2.5));

      card = srs.applyReview(card, SrsService.qualityEasy, now: today);
      expect(card.repetitions, 2);
      expect(card.intervalDays, 6);
      expect(card.nextReviewDate, '2026-12-09');

      final prevEase = card.easeFactor;
      card = srs.applyReview(card, SrsService.qualityEasy, now: today);
      expect(card.repetitions, 3);
      expect(card.intervalDays, (6 * prevEase).round());
    });

    test('Hard (1) resets repetitions, schedules tomorrow, and increments wrongCount', () {
      final learned = _card(
        id: 2,
        front: 'Buch',
        back: 'Kitap',
        article: 'das',
        repetitions: 3,
        intervalDays: 15,
        easeFactor: 2.5,
      );

      final updated = srs.applyReview(learned, SrsService.qualityHard, now: today);
      expect(updated.repetitions, 0);
      expect(updated.intervalDays, 1);
      expect(updated.nextReviewDate, '2026-12-04');
      expect(updated.wrongCount, 1);
      expect(updated.easeFactor, lessThan(2.5));
      expect(updated.easeFactor, greaterThanOrEqualTo(SrsService.minEaseFactor));
    });

    test('Medium (3) keeps learning progression and respects minEaseFactor floor', () {
      final lowEase = _card(
        id: 3,
        front: 'Tür',
        back: 'Kapı',
        article: 'die',
        easeFactor: 1.3,
      );

      final updated = srs.applyReview(lowEase, SrsService.qualityMedium, now: today);
      expect(updated.repetitions, 1);
      expect(updated.intervalDays, 1);
      expect(updated.easeFactor, SrsService.minEaseFactor);
    });
  });

  group('AnswerChecker', () {
    test('tolerates case, whitespace, Turkish I/i, and alternatives', () {
      expect(AnswerChecker.isCorrect('  masa  ', 'Masa'), isTrue);
      expect(AnswerChecker.isCorrect('istanbul', 'İstanbul'), isTrue);
      expect(AnswerChecker.isCorrect('laufen', 'gehen | laufen'), isTrue);
      expect(
        AnswerChecker.isCorrect('der Tisch', 'Tisch', alternatives: const ['der Tisch']),
        isTrue,
      );
    });

    test('keeps German umlauts and ß strict', () {
      expect(AnswerChecker.isCorrect('straße', 'Straße'), isTrue);
      expect(AnswerChecker.isCorrect('strasse', 'Straße'), isFalse);
      expect(AnswerChecker.isCorrect('Tuer', 'Tür'), isFalse);
    });
  });

  group('WeakTracker (Hata Defteri)', () {
    test('marks card weak on wrong answer and clears after 2 consecutive correct in weak mode', () {
      var card = _card(id: 10, front: 'Haus', back: 'Ev', article: 'das');

      // Wrong answer adds to weak list
      var outcome = WeakTracker.applyToCard(card, isCorrect: false, inWeakMode: false);
      card = outcome.item;
      expect(card.isWeak, isTrue);
      expect(card.weakStreak, 0);
      expect(outcome.removed, isFalse);

      // Correct outside weak mode does not clear weak status
      outcome = WeakTracker.applyToCard(card, isCorrect: true, inWeakMode: false);
      expect(outcome.item.isWeak, isTrue);
      expect(outcome.item.weakStreak, 0);

      // 1st correct in weak mode -> streak 1
      outcome = WeakTracker.applyToCard(card, isCorrect: true, inWeakMode: true);
      card = outcome.item;
      expect(card.isWeak, isTrue);
      expect(card.weakStreak, 1);
      expect(outcome.removed, isFalse);

      // 2nd consecutive correct in weak mode -> cleared!
      outcome = WeakTracker.applyToCard(card, isCorrect: true, inWeakMode: true);
      card = outcome.item;
      expect(card.isWeak, isFalse);
      expect(card.weakStreak, 0);
      expect(outcome.removed, isTrue);
    });

    test('resets weak streak on wrong answer for Question', () {
      final q = Question(
        id: 20,
        topicId: 1,
        courseId: 1,
        type: QuestionType.mcq,
        prompt: 'Soru?',
        options: const ['A', 'B', 'C', 'D'],
        correctAnswer: 'A',
        isWeak: true,
        weakStreak: 1,
        createdAt: DateTime(2026, 12, 3),
      );

      final outcome = WeakTracker.applyToQuestion(q, isCorrect: false, inWeakMode: true);
      expect(outcome.item.isWeak, isTrue);
      expect(outcome.item.weakStreak, 0);
      expect(outcome.item.wrongCount, 1);
    });
  });

  group('StudySessionBuilder', () {
    final germanCourse = Course(
      id: 1,
      name: 'Almanca A1',
      mode: CourseMode.language,
      languageCode: 'de-DE',
      createdAt: DateTime(2026, 12, 3),
    );
    final pool = [
      _card(id: 1, topicId: 1, front: 'Tisch', back: 'Masa', article: 'der'),
      _card(id: 2, topicId: 1, front: 'Lampe', back: 'Lamba', article: 'die'),
      _card(id: 3, topicId: 2, front: 'Buch', back: 'Kitap', article: 'das'),
      _card(id: 4, topicId: 2, front: 'Stuhl', back: 'Sandalye', article: 'der'),
    ];
    final questions = [
      Question(
        id: 100,
        topicId: 1,
        courseId: 1,
        type: QuestionType.mcq,
        prompt: '“Tisch” ne demek?',
        options: const ['Masa', 'Kapı', 'Kitap', 'Lamba'],
        correctAnswer: 'Masa',
        createdAt: DateTime(2026, 12, 3),
      ),
    ];

    test('generates 4-option MCQ from card pool and German article choice item', () {
      final builder = StudySessionBuilder(random: Random(42));

      final mcq = builder.meaningMcqItem(pool.first, germanCourse, pool, reverse: false);
      expect(mcq, isNotNull);
      expect(mcq!.type, StudyItemType.mcq);
      expect(mcq.options.length, 4);
      expect(mcq.options, contains('Masa'));

      final article = builder.articleItem(pool.first);
      expect(article, isNotNull);
      expect(article!.type, StudyItemType.article);
      expect(article.options, ['der', 'die', 'das']);
      expect(article.correctAnswer, 'der');

      final verbCard = _card(id: 5, front: 'gehen', back: 'gitmek');
      expect(builder.articleItem(verbCard), isNull);
    });

    test('builds Daily Review, Topic Focus, and Mixed Exam queues', () {
      final builder = StudySessionBuilder(random: Random(7));

      final daily = builder.buildDailyReview(
        dueCards: pool,
        relatedQuestions: questions,
        courses: {1: germanCourse},
        poolByCourse: {1: pool},
      );
      expect(daily.where((i) => i.type == StudyItemType.flashcard).length, 4);
      expect(daily.length, greaterThan(4));

      final exam = builder.buildMixedExam(
        course: germanCourse,
        cards: pool,
        questions: questions,
        count: 10,
      );
      expect(exam.where((i) => i.type == StudyItemType.flashcard), isEmpty);
      expect(exam.length, lessThanOrEqualTo(10));
      expect(exam.length, 5);
    });
  });

  group('SpecialCharBar', () {
    test('returns German umlauts and inserts at cursor position', () {
      expect(SpecialCharBar.charsForLanguage('de-DE'), ['ä', 'ö', 'ü', 'ß']);

      final controller = TextEditingController(text: 'Strase');
      controller.selection = const TextSelection.collapsed(offset: 4);
      SpecialCharBar.insertText(controller, 'ß');
      expect(controller.text, 'Straßse');
      expect(controller.selection.baseOffset, 5);
      controller.dispose();
    });
  });
}
