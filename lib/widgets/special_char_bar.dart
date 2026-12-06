import 'package:flutter/material.dart';

/// One-tap special character bar shown directly above the keyboard in Language Mode.
///
/// German (and default): ä, ö, ü, ß (+ shift for Ä, Ö, Ü).
class SpecialCharBar extends StatefulWidget {
  const SpecialCharBar({
    super.key,
    required this.controller,
    this.focusNode,
    this.languageCode,
    this.enabled = true,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? languageCode;
  final bool enabled;

  static List<String> charsForLanguage(String? languageCode) {
    final lang = (languageCode ?? 'de').toLowerCase().split('-').first;
    switch (lang) {
      case 'fr':
        return const ['é', 'è', 'ê', 'à', 'ç', 'ô', 'û', 'ï', 'œ'];
      case 'es':
        return const ['á', 'é', 'í', 'ó', 'ú', 'ñ', 'ü', '¿', '¡'];
      case 'it':
        return const ['à', 'è', 'é', 'ì', 'ò', 'ù'];
      default:
        return const ['ä', 'ö', 'ü', 'ß'];
    }
  }

  /// Inserts [char] at the current cursor (replacing any selection).
  static void insertText(TextEditingController controller, String char) {
    final text = controller.text;
    final selection = controller.selection;
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    final newText = text.replaceRange(start, end, char);
    controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: start + char.length),
    );
  }

  @override
  State<SpecialCharBar> createState() => _SpecialCharBarState();
}

class _SpecialCharBarState extends State<SpecialCharBar> {
  bool _upperCase = false;

  String _display(String char) {
    if (!_upperCase || char == 'ß') return char;
    return char.toUpperCase();
  }

  void _insert(String char) {
    SpecialCharBar.insertText(widget.controller, _display(char));
    final focusNode = widget.focusNode;
    if (focusNode != null && !focusNode.hasFocus) {
      focusNode.requestFocus();
    }
    if (_upperCase) setState(() => _upperCase = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final chars = SpecialCharBar.charsForLanguage(widget.languageCode);

    // TextFieldTapRegion keeps the text field focused (keyboard open) while tapping keys.
    return TextFieldTapRegion(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainer,
          border: Border(
            top: BorderSide(color: colorScheme.outlineVariant),
          ),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _KeyButton(
                label: '⇧',
                highlighted: _upperCase,
                tooltip: 'Büyük harf',
                onTap: widget.enabled
                    ? () => setState(() => _upperCase = !_upperCase)
                    : null,
              ),
              const SizedBox(width: 6),
              for (final char in chars) ...[
                _KeyButton(
                  label: _display(char),
                  onTap: widget.enabled ? () => _insert(char) : null,
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({
    required this.label,
    required this.onTap,
    this.highlighted = false,
    this.tooltip,
  });

  final String label;
  final VoidCallback? onTap;
  final bool highlighted;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final button = Material(
      color: highlighted
          ? colorScheme.primary.withAlpha(36)
          : colorScheme.surface,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          constraints: const BoxConstraints(minWidth: 46, minHeight: 42),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: highlighted
                  ? colorScheme.primary
                  : colorScheme.outlineVariant,
            ),
          ),
          child: Text(
            label,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: onTap == null
                  ? colorScheme.onSurfaceVariant
                  : colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );

    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}
