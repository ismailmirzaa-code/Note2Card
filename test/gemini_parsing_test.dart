import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:study_notes_srs/models/course.dart';
import 'package:study_notes_srs/models/note_analysis_result.dart';
import 'package:study_notes_srs/models/question.dart';
import 'package:study_notes_srs/services/gemini_service.dart';

void main() {
  group('NoteAnalysisResult JSON parsing', () {
    test('parses German language mode JSON with articles and questions', () {
      const rawJson = '''
```json
{
  "topic_title": "Ev Eşyaları ve Artikeller",
  "summary": [
    "Almancada her ismin bir artikeli vardır.",
    "Çoğul hallerde artikel her zaman die olur."
  ],
  "cards": [
    {
      "front": "Tisch",
      "back": "Masa",
      "article": "der",
      "plural_or_form": "die Tische",
      "example_sentence": "Der Tisch ist groß.",
      "extra_note": "Maskulin isim."
    },
    {
      "front": "gehen",
      "back": "gitmek",
      "article": null,
      "plural_or_form": "gehen – ging – ist gegangen",
      "example_sentence": "Ich bin nach Hause gegangen.",
      "extra_note": "Hareket fiili olduğu için sein ile Perfekt yapılır."
    }
  ],
  "questions": [
    {
      "type": "mcq",
      "prompt": "“Tisch” kelimesinin doğru artikeli hangisidir?",
      "options": ["der", "die", "das", "den"],
      "correct_answer": "der",
      "explanation": "Tisch maskulin olduğu için der alır."
    },
    {
      "type": "fill_blank",
      "prompt": "Ich bin nach Hause ______. (gehen - Perfekt)",
      "options": null,
      "correct_answer": "gegangen",
      "explanation": "gehen fiilinin Partizip II hali gegangen'dir."
    }
  ]
}
```
''';

      final parsed = NoteAnalysisResult.fromRawJson(rawJson);
      expect(parsed.topicTitle, 'Ev Eşyaları ve Artikeller');
      expect(parsed.summary, contains('• Almancada her ismin'));
      expect(parsed.cards.length, 2);
      expect(parsed.cards.first.article, 'der');
      expect(parsed.cards.last.article, isNull);
      expect(parsed.questions.length, 2);
      expect(parsed.questions.first.type, QuestionType.mcq);
      expect(parsed.questions.first.options?.length, 4);
      expect(parsed.questions.last.type, QuestionType.fillBlank);
      expect(parsed.questions.last.options, isNull);

      final studyCard = parsed.cards.first.toStudyCard(courseId: 1, topicId: 5);
      expect(studyCard.front, 'Tisch');
      expect(studyCard.article, 'der');
      expect(studyCard.courseId, 1);
      expect(studyCard.topicId, 5);
    });

    test('degrades invalid MCQ without options to fill_blank', () {
      final rawJson = jsonEncode({
        'topic_title': 'Hücre Bölünmesi',
        'summary': '• Mitoz iki özdeş hücre oluşturur.',
        'cards': [
          {
            'front': 'Mitoz',
            'back': 'Vücut hücrelerinde görülen bölünme türü.',
            'article': null,
            'plural_or_form': null,
            'example_sentence': null,
            'extra_note': null,
          },
        ],
        'questions': [
          {
            'type': 'mcq',
            'prompt': 'Kromozom sayısının sabit kaldığı bölünme nedir?',
            'options': null,
            'correct_answer': 'Mitoz',
            'explanation': 'Mitozda kromozom sayısı değişmez.',
          },
        ],
      });

      final parsed = NoteAnalysisResult.fromRawJson(rawJson);
      expect(parsed.questions.single.type, QuestionType.fillBlank);
    });
  });

  group('GeminiService prompt & attachment helpers', () {
    test('builds distinct prompts for German Language Mode and General Mode', () {
      final germanCourse = Course(
        id: 1,
        name: 'Almanca A2',
        mode: CourseMode.language,
        languageCode: 'de-DE',
        createdAt: DateTime(2026, 12, 3),
      );
      final generalCourse = Course(
        id: 2,
        name: 'Biyoloji',
        mode: CourseMode.general,
        createdAt: DateTime(2026, 12, 3),
      );

      final germanPrompt = GeminiService.buildSystemPrompt(germanCourse);
      final generalPrompt = GeminiService.buildSystemPrompt(generalCourse);

      expect(germanPrompt, contains('ä, ö, ü, ß'));
      expect(germanPrompt, contains('"der", "die" veya "das"'));
      expect(generalPrompt, contains('Genel Ders Modu'));
      expect(generalPrompt, contains('`article` ve `plural_or_form` alanları `null`'));
    });

    test('NoteAttachment encodes base64 and detects PDF/image types', () {
      final pdf = NoteAttachment(
        fileName: 'ders_notu.pdf',
        mimeType: 'application/pdf',
        bytes: Uint8List.fromList([37, 80, 68, 70]),
      );
      expect(pdf.isPdf, isTrue);
      expect(pdf.isImage, isFalse);
      expect(pdf.base64Data, base64Encode([37, 80, 68, 70]));
    });
  });
}
