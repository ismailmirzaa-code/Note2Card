import 'package:flutter/material.dart';

import '../models/course.dart';
import '../models/study_item.dart';
import '../theme/app_theme.dart';
import 'answer_feedback_panel.dart';
import 'special_char_bar.dart';

/// Typing question (AI fill-in-the-blank or translation) with tolerant checking.
///
/// In Language Mode a one-tap special character bar (ä, ö, ü, ß) sits directly
/// above the keyboard as the last element of the layout.
class FillBlankView extends StatefulWidget {
  const FillBlankView({
    super.key,
    required this.item,
    required this.course,
    required this.feedback,
    required this.onSubmit,
    required this.onGiveUp,
    required this.onContinue,
    this.isBusy = false,
  });

  final StudyItem item;
  final Course? course;
  final AnswerFeedback? feedback;
  final ValueChanged<String> onSubmit;
  final VoidCallback onGiveUp;
  final VoidCallback onContinue;
  final bool isBusy;

  @override
  State<FillBlankView> createState() => _FillBlankViewState();
}

class _FillBlankViewState extends State<FillBlankView> {
  final _textController = TextEditingController();
  final _focusNode = FocusNode();

  bool get _isLanguage => widget.course?.isLanguageMode ?? false;

  @override
  void initState() {
    super.initState();
    _textController.addListener(_onTextChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.feedback == null) _focusNode.requestFocus();
    });
  }

  @override
  void didUpdateWidget(covariant FillBlankView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.feedback == null && widget.feedback != null) {
      _focusNode.unfocus();
    }
  }

  @override
  void dispose() {
    _textController.removeListener(_onTextChanged);
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() => setState(() {});

  void _submit() {
    final text = _textController.text;
    if (text.trim().isEmpty || widget.isBusy || widget.feedback != null) {
      return;
    }
    widget.onSubmit(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final feedback = widget.feedback;
    final answered = feedback != null;

    Color? fieldBorderColor;
    if (feedback != null) {
      fieldBorderColor =
          feedback.isCorrect ? AppTheme.successColor : AppTheme.errorColor;
    }

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppTheme.pagePadding),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
            children: [
              InstructionChip(
                icon: Icons.keyboard_alt_outlined,
                label: widget.item.instruction ?? 'Cevabı yaz',
                isRepeat: widget.item.isRepeat,
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    widget.item.prompt,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _textController,
                focusNode: _focusNode,
                enabled: !answered && !widget.isBusy,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                textCapitalization: TextCapitalization.none,
                onSubmitted: (_) => _submit(),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  hintText: 'Cevabını buraya yaz...',
                  prefixIcon: const Icon(Icons.edit_outlined),
                  disabledBorder: fieldBorderColor == null
                      ? null
                      : OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: fieldBorderColor,
                            width: 1.6,
                          ),
                        ),
                ),
              ),
              if (feedback != null) ...[
                const SizedBox(height: 14),
                AnswerFeedbackPanel(feedback: feedback, showGivenAnswer: true),
              ],
            ],
          ),
        ),
        if (feedback != null)
          ContinueButtonBar(
            onContinue: widget.onContinue,
            isCorrect: feedback.isCorrect,
          )
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                TextButton(
                  onPressed: widget.isBusy ? null : widget.onGiveUp,
                  child: const Text('Bilmiyorum'),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: (_textController.text.trim().isEmpty ||
                            widget.isBusy)
                        ? null
                        : _submit,
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Kontrol Et'),
                  ),
                ),
              ],
            ),
          ),
          if (_isLanguage)
            SpecialCharBar(
              controller: _textController,
              focusNode: _focusNode,
              languageCode: widget.course?.languageCode,
              enabled: !widget.isBusy,
            )
          else
            const SizedBox(height: 6),
        ],
      ],
    );
  }
}
