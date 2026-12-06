import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/course.dart';
import '../models/note_analysis_result.dart';

/// Domain exception with user-friendly Turkish messages for Gemini REST API calls.
class GeminiApiException implements Exception {
  const GeminiApiException(
    this.message, {
    this.statusCode,
    this.isMissingApiKey = false,
  });

  final String message;
  final int? statusCode;
  final bool isMissingApiKey;

  @override
  String toString() => message;
}

/// Calls Google Gemini REST API directly via `http` without external AI SDKs.
class GeminiService {
  GeminiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';
  static const Duration _timeout = Duration(seconds: 90);

  /// Builds a dynamic system prompt tailored to the course mode and target language.
  static String buildSystemPrompt(Course course) {
    if (course.isLanguageMode) {
      final languageName = course.languageDisplayName;
      final languageCode = course.languageCode ?? 'de-DE';
      final germanRules = course.isGerman
          ? '''
- Almanca özel karakterleri (ä, ö, ü, ß) ve el yazısı/OCR yazım hatalarını (ör. "ae/oe/ue/ss" veya yanlış okunan harfler) mutlaka doğru Almanca yazımına göre düzelt.
- İsimler (Nomen) için `article` alanına yalnızca küçük harfle "der", "die" veya "das" yaz; `front` alanına artikeli tekrar ekleme (ör. article: "der", front: "Tisch"). İsim olmayan kelimelerde (fiil, sıfat, kalıp) `article` değerini null bırak.
- İsimlerde `plural_or_form` alanına çoğul halini (ör. "die Tische"), fiillerde önemli çekim/Perfekt formunu (ör. "gehen – ging – ist gegangen") yaz.
- Sorular arasında uygun yerlerde artikel, kelime anlamı, fiil çekimi ve boşluk doldurma soruları oluştur.'''
          : '''
- $languageName ($languageCode) ve Türkçe metinlerdeki yazım/OCR hatalarını (ve varsa Almanca özel karakterler dahil özel diakritikleri: ä, ö, ü, ß vb.) otomatik düzelt.
- Hedef dilde isimlerin artikeli varsa `article` alanına yaz, yoksa null bırak.
- `plural_or_form` alanına çoğul, düzensiz fiil çekimi veya önemli gramer formunu yaz (yoksa null).''';

      return '''
Sen uzman bir dil öğretmeni ve aralıklı tekrar (SRS) içerik tasarımcısısın.
Kullanıcının "$languageName ($languageCode)" dersi ("${course.name}") için verdiği el yazısı/metin notlarını, fotoğrafları veya PDF içeriklerini analiz edip yapılandırılmış çalışma materyali üreteceksin.

KURALLAR:
1. Girdideki tüm OCR, el yazısı ve yazım hatalarını (özellikle Almanca ä, ö, ü, ß karakterleri ve noktalama) otomatik düzelt.
$germanRules
2. `topic_title`: Kısa, açıklayıcı Türkçe konu başlığı (hedef dil terimi gerekiyorsa parantez içinde verilebilir).
3. `summary`: Konunun ana kurallarını ve püf noktalarını özetleyen maddeli, akıcı Türkçe özet (her madde "• " ile başlasın ve satır sonu `\\n` ile ayrılsın).
4. `cards`: Notlardaki tüm önemli kelime, ifade ve gramer kalıplarını çıkar.
   - `front`: Hedef dildeki kelime/ifade.
   - `back`: Net ve doğal Türkçe anlamı.
   - `article`: İsim artikeli veya null.
   - `plural_or_form`: Çoğul hali veya fiil çekimi ya da null.
   - `example_sentence`: Hedef dilde kısa, doğal örnek cümle (veya null).
   - `extra_note`: Kısa Türkçe gramer/kullanım ipucu (veya null).
5. `questions`: Notları pekiştiren kaliteli sorular üret (en az 4-8 soru, not kısaysa içeriğe uygun sayıda).
   - `type`: Yalnızca `"mcq"` veya `"fill_blank"`.
   - `"mcq"` sorularında `options` tam 4 birbirinden farklı seçenekten oluşan bir dizi olmalı ve `correct_answer` seçeneklerden biriyle birebir aynı olmalı.
   - `"fill_blank"` sorularında `options` mutlaka `null` olmalı ve `correct_answer` beklenen kısa cevap olmalı.
   - `explanation`: Cevabın neden doğru olduğunu açıklayan kısa Türkçe açıklama.
6. Yalnızca geçerli JSON döndür; ek açıklama veya markdown kod bloğu ekleme.

KESİN JSON ŞEMASI:
{
  "topic_title": "string",
  "summary": "• Madde 1\\n• Madde 2",
  "cards": [
    {
      "front": "string",
      "back": "string",
      "article": "string veya null",
      "plural_or_form": "string veya null",
      "example_sentence": "string veya null",
      "extra_note": "string veya null"
    }
  ],
  "questions": [
    {
      "type": "mcq | fill_blank",
      "prompt": "string",
      "options": ["string", "string", "string", "string"] veya null,
      "correct_answer": "string",
      "explanation": "string"
    }
  ]
}
''';
    }

    // General Course Mode
    return '''
Sen uzman bir eğitim tasarımcısı ve aralıklı tekrar (SRS) içerik üreticisisin.
Kullanıcının "${course.name}" (Genel Ders Modu) için verdiği çalışma notlarını, fotoğrafları veya PDF belgelerini analiz edip kavramsal öğrenme kartları ve pekiştirme soruları oluşturacaksın.

KURALLAR:
1. Girdideki el yazısı, OCR ve yazım hatalarını (varsa özel karakterler ä, ö, ü, ß dahil) otomatik düzelt.
2. Dil modu olmadığı için artikel veya telaffuz üretme: tüm kartlarda `article` ve `plural_or_form` alanları `null` olmalı.
3. `topic_title`: Konuyu net tanımlayan kısa Türkçe başlık.
4. `summary`: Konunun ana fikirlerini içeren maddeli, anlaşılır Türkçe özet (her madde "• " ile başlasın ve `\\n` ile ayrılsın).
5. `cards`: Notlardaki temel kavramları, tanımları, formülleri veya neden-sonuç ilişkilerini kartlara dönüştür.
   - `front`: Kavram, terim veya kısa soru.
   - `back`: Net, öz ve doğru açıklama/tanım.
   - `article`: null
   - `plural_or_form`: null
   - `example_sentence`: Varsa kısa bir somut örnek, yoksa null.
   - `extra_note`: Hatırlatıcı kısa ipucu veya ek bilgi, yoksa null.
6. `questions`: Kavramayı ölçen sorular üret (içeriğin uzunluğuna göre 4-8 soru).
   - `type`: Yalnızca `"mcq"` veya `"fill_blank"`.
   - `"mcq"` sorularında `options` tam 4 seçenekli liste olmalı ve `correct_answer` seçeneklerden biriyle birebir aynı olmalı.
   - `"fill_blank"` sorularında `options` mutlaka `null` olmalı.
   - `explanation`: Kısa ve öğretici Türkçe açıklama.
7. Yalnızca geçerli JSON döndür; ek metin veya markdown kod bloğu ekleme.

KESİN JSON ŞEMASI:
{
  "topic_title": "string",
  "summary": "• Madde 1\\n• Madde 2",
  "cards": [
    {
      "front": "string",
      "back": "string",
      "article": null,
      "plural_or_form": null,
      "example_sentence": "string veya null",
      "extra_note": "string veya null"
    }
  ],
  "questions": [
    {
      "type": "mcq | fill_blank",
      "prompt": "string",
      "options": ["string", "string", "string", "string"] veya null,
      "correct_answer": "string",
      "explanation": "string"
    }
  ]
}
''';
  }

  /// Sends user notes and optional base64 attachments to Gemini REST API and parses JSON output.
  Future<NoteAnalysisResult> analyzeNote({
    required String apiKey,
    required String modelName,
    required Course course,
    required String noteText,
    List<NoteAttachment> attachments = const [],
  }) async {
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty) {
      throw const GeminiApiException(
        'Gemini API anahtarı bulunamadı. Lütfen Ayarlar sekmesinden API anahtarınızı ekleyin.',
        isMissingApiKey: true,
      );
    }

    final trimmedNote = noteText.trim();
    if (trimmedNote.isEmpty && attachments.isEmpty) {
      throw const GeminiApiException(
        'Lütfen analiz için not metni yapıştırın veya en az bir fotoğraf/PDF ekleyin.',
      );
    }

    final sanitizedModel =
        modelName.trim().isEmpty ? 'gemini-4-hydrogen' : modelName.trim();
    final uri = Uri.parse(
      '$_baseUrl/${Uri.encodeComponent(sanitizedModel)}:generateContent',
    );

    final userParts = <Map<String, dynamic>>[];

    if (trimmedNote.isNotEmpty) {
      userParts.add({
        'text':
            'Aşağıdaki çalışma notunu analiz et ve istenen JSON formatında kartlar ile sorular üret:\n\n$trimmedNote',
      });
    } else {
      userParts.add({
        'text':
            'Eklenen görsel/PDF içeriğini oku, yazım hatalarını düzelt ve istenen JSON formatında konu özeti, kartlar ve sorular üret.',
      });
    }

    for (final attachment in attachments) {
      userParts.add({
        'inline_data': {
          'mime_type': attachment.mimeType,
          'data': attachment.base64Data,
        },
      });
    }

    final payload = <String, dynamic>{
      'system_instruction': {
        'parts': [
          {'text': buildSystemPrompt(course)},
        ],
      },
      'contents': [
        {
          'role': 'user',
          'parts': userParts,
        },
      ],
      'generationConfig': {
        'responseMimeType': 'application/json',
        'temperature': 0.3,
      },
    };

    http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json; charset=utf-8',
              'x-goog-api-key': trimmedKey,
            },
            body: jsonEncode(payload),
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw const GeminiApiException(
        'Gemini yanıtı zaman aşımına uğradı. Daha kısa bir not veya daha küçük bir dosya ile tekrar deneyin.',
      );
    } on SocketException {
      throw const GeminiApiException(
        'İnternet bağlantısı kurulamadı. Bağlantınızı kontrol edip tekrar deneyin.',
      );
    } on http.ClientException catch (e) {
      throw GeminiApiException(
        'Ağ isteği sırasında hata oluştu: ${e.message}',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _buildHttpException(response, sanitizedModel);
    }

    return _parseApiResponse(response.body);
  }

  GeminiApiException _buildHttpException(
    http.Response response,
    String modelName,
  ) {
    final status = response.statusCode;
    String? apiErrorMessage;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final errorObj = decoded['error'];
        if (errorObj is Map<String, dynamic>) {
          apiErrorMessage = errorObj['message']?.toString();
        }
      }
    } catch (_) {
      // Ignore unparseable error payloads.
    }

    if (status == 401 || status == 403) {
      return GeminiApiException(
        'Gemini API anahtarı geçersiz veya yetkisiz ($status). Lütfen Ayarlar ekranından anahtarınızı kontrol edin.',
        statusCode: status,
      );
    }
    if (status == 404) {
      return GeminiApiException(
        'Belirtilen model ("$modelName") bulunamadı (404). Ayarlar ekranından model adını kontrol edin.',
        statusCode: status,
      );
    }
    if (status == 429) {
      return GeminiApiException(
        'Gemini API kullanım limiti aşıldı (429). Kısa bir süre bekleyip tekrar deneyin.',
        statusCode: status,
      );
    }
    if (status == 400) {
      final detail = (apiErrorMessage != null && apiErrorMessage.isNotEmpty)
          ? ' ($apiErrorMessage)'
          : '';
      return GeminiApiException(
        'İstek geçersiz (400). Eklenen dosya boyutu veya model ayarını kontrol edin$detail.',
        statusCode: status,
      );
    }
    if (status >= 500) {
      return GeminiApiException(
        'Gemini sunucusu şu anda yanıt veremiyor ($status). Lütfen biraz sonra tekrar deneyin.',
        statusCode: status,
      );
    }

    return GeminiApiException(
      'Beklenmeyen API hatası ($status)${apiErrorMessage != null ? ': $apiErrorMessage' : '.'}',
      statusCode: status,
    );
  }

  NoteAnalysisResult _parseApiResponse(String responseBody) {
    final dynamic decoded;
    try {
      decoded = jsonDecode(responseBody);
    } on FormatException {
      throw const GeminiApiException(
        'Sunucudan gelen yanıt çözümlenemedi. Lütfen tekrar deneyin.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const GeminiApiException('Beklenmeyen API yanıt biçimi alındı.');
    }

    final candidates = decoded['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      final promptFeedback = decoded['promptFeedback'];
      final blockReason = promptFeedback is Map<String, dynamic>
          ? promptFeedback['blockReason']?.toString()
          : null;
      if (blockReason != null && blockReason.isNotEmpty) {
        throw GeminiApiException(
          'İçerik güvenlik politikası nedeniyle işlenemedi ($blockReason).',
        );
      }
      throw const GeminiApiException(
        'Yapay zeka boş bir yanıt döndürdü. Notu biraz düzenleyip tekrar deneyin.',
      );
    }

    final firstCandidate = candidates.first;
    if (firstCandidate is! Map<String, dynamic>) {
      throw const GeminiApiException('Yapay zeka yanıt adayı okunamadı.');
    }

    final content = firstCandidate['content'];
    final parts = content is Map<String, dynamic> ? content['parts'] : null;
    if (parts is! List || parts.isEmpty) {
      throw const GeminiApiException(
        'Yapay zeka yanıtında metin içeriği bulunamadı.',
      );
    }

    final buffer = StringBuffer();
    for (final part in parts) {
      if (part is Map<String, dynamic> && part['text'] is String) {
        buffer.write(part['text'] as String);
      }
    }

    final rawJsonText = buffer.toString().trim();
    if (rawJsonText.isEmpty) {
      throw const GeminiApiException(
        'Yapay zeka boş metin döndürdü. Lütfen tekrar deneyin.',
      );
    }

    try {
      return NoteAnalysisResult.fromRawJson(rawJsonText);
    } on FormatException catch (e) {
      throw GeminiApiException(
        'Yapay zeka çıktısı beklenen JSON şemasına uymuyor: ${e.message}',
      );
    }
  }
}
