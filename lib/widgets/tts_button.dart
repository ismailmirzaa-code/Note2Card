import 'package:flutter/material.dart';

import '../models/course.dart';
import '../services/tts_service.dart';

/// Speaker button that pronounces [text] in [languageCode] and shows a Turkish warning on failure.
class TtsButton extends StatefulWidget {
  const TtsButton({
    super.key,
    required this.text,
    required this.languageCode,
    this.size = 22,
    this.tooltip = 'Sesli dinle',
  });

  final String text;
  final String? languageCode;
  final double size;
  final String tooltip;

  @override
  State<TtsButton> createState() => _TtsButtonState();
}

class _TtsButtonState extends State<TtsButton> {
  bool _isSpeaking = false;

  Future<void> _speak() async {
    if (_isSpeaking) return;
    setState(() => _isSpeaking = true);

    final status =
        await TtsService.instance.speak(widget.text, widget.languageCode);

    if (!mounted) return;
    setState(() => _isSpeaking = false);

    final languageName = SupportedLanguage.nameForCode(widget.languageCode);
    String? message;
    switch (status) {
      case TtsStatus.success:
      case TtsStatus.emptyText:
        message = null;
      case TtsStatus.languageUnavailable:
        message =
            'Cihazında $languageName seslendirme paketi yüklü değil. Telefon ayarlarındaki "Metin okuma (TTS)" bölümünden dil paketini indirebilirsin.';
      case TtsStatus.error:
        message = 'Seslendirme şu anda kullanılamıyor.';
    }

    if (message != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: widget.tooltip,
      onPressed: _speak,
      style: IconButton.styleFrom(
        backgroundColor: colorScheme.primary.withAlpha(20),
      ),
      icon: Icon(
        _isSpeaking ? Icons.graphic_eq_rounded : Icons.volume_up_rounded,
        size: widget.size,
        color: colorScheme.primary,
      ),
    );
  }
}
