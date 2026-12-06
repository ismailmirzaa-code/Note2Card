import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

enum TtsStatus {
  success,
  emptyText,
  languageUnavailable,
  error,
}

/// Wraps `flutter_tts` with safe error handling so a missing voice pack never crashes the app.
class TtsService {
  TtsService._();

  static final TtsService instance = TtsService._();

  FlutterTts? _tts;
  String? _currentLanguage;
  final Map<String, bool> _availabilityCache = {};

  Future<FlutterTts> _ensureEngine() async {
    final existing = _tts;
    if (existing != null) return existing;

    final tts = FlutterTts();
    try {
      await tts.setSpeechRate(0.45);
      await tts.setVolume(1.0);
      await tts.setPitch(1.0);
    } catch (_) {
      // Some platforms do not support every setter; keep defaults.
    }
    _tts = tts;
    return tts;
  }

  /// Returns false only when the engine explicitly reports the language as unavailable.
  Future<bool> isLanguageSupported(String languageCode) async {
    final cached = _availabilityCache[languageCode];
    if (cached != null) return cached;

    bool available = true;
    try {
      final tts = await _ensureEngine();
      final result = await tts.isLanguageAvailable(languageCode);
      if (result is bool) {
        available = result;
      } else if (result is int) {
        available = result == 1;
      }
    } on MissingPluginException {
      available = true;
    } catch (_) {
      // Unknown: be optimistic and let setLanguage decide.
      available = true;
    }

    _availabilityCache[languageCode] = available;
    return available;
  }

  /// Speaks [text] using the voice for [languageCode] (e.g. `de-DE`, `en-US`).
  Future<TtsStatus> speak(String text, String? languageCode) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return TtsStatus.emptyText;
    final code = (languageCode == null || languageCode.trim().isEmpty)
        ? 'de-DE'
        : languageCode.trim();

    try {
      final tts = await _ensureEngine();

      if (!await isLanguageSupported(code)) {
        return TtsStatus.languageUnavailable;
      }

      if (_currentLanguage != code) {
        final result = await tts.setLanguage(code);
        if (result is int && result != 1) {
          _availabilityCache[code] = false;
          return TtsStatus.languageUnavailable;
        }
        _currentLanguage = code;
      }

      await tts.stop();
      final speakResult = await tts.speak(trimmed);
      if (speakResult is int && speakResult != 1) {
        return TtsStatus.error;
      }
      return TtsStatus.success;
    } on PlatformException {
      return TtsStatus.error;
    } on MissingPluginException {
      return TtsStatus.error;
    } catch (_) {
      return TtsStatus.error;
    }
  }

  Future<void> stop() async {
    try {
      await _tts?.stop();
    } catch (_) {
      // Ignore stop errors.
    }
  }
}
