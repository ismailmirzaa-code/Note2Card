import 'package:flutter/material.dart';

import '../models/note_analysis_result.dart';
import '../models/question.dart';

/// Modal bottom sheet to add or edit a [DraftQuestion] during note preview.
class DraftQuestionEditorSheet extends StatefulWidget {
  const DraftQuestionEditorSheet({
    super.key,
    this.initialQuestion,
  });

  final DraftQuestion? initialQuestion;

  static Future<DraftQuestion?> show(
    BuildContext context, {
    DraftQuestion? initialQuestion,
  }) {
    return showModalBottomSheet<DraftQuestion>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => DraftQuestionEditorSheet(
        initialQuestion: initialQuestion,
      ),
    );
  }

  @override
  State<DraftQuestionEditorSheet> createState() =>
      _DraftQuestionEditorSheetState();
}

class _DraftQuestionEditorSheetState extends State<DraftQuestionEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late QuestionType _type;
  late final TextEditingController _promptController;
  late final List<TextEditingController> _optionControllers;
  late final TextEditingController _answerController;
  late final TextEditingController _explanationController;

  bool get _isEditing => widget.initialQuestion != null;

  @override
  void initState() {
    super.initState();
    final q = widget.initialQuestion;
    _type = q?.type ?? QuestionType.mcq;
    _promptController = TextEditingController(text: q?.prompt ?? '');
    _answerController = TextEditingController(text: q?.correctAnswer ?? '');
    _explanationController = TextEditingController(text: q?.explanation ?? '');

    final existingOptions = q?.options ?? const <String>[];
    _optionControllers = List.generate(
      4,
      (index) => TextEditingController(
        text: index < existingOptions.length ? existingOptions[index] : '',
      ),
    );
  }

  @override
  void dispose() {
    _promptController.dispose();
    _answerController.dispose();
    _explanationController.dispose();
    for (final c in _optionControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final prompt = _promptController.text.trim();
    final answer = _answerController.text.trim();
    final explanation = _explanationController.text.trim();

    List<String>? options;
    if (_type == QuestionType.mcq) {
      options = _optionControllers
          .map((c) => c.text.trim())
          .where((text) => text.isNotEmpty)
          .toList();

      if (options.length < 2) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Çoktan seçmeli soru için en az 2 şık girmelisiniz.',
            ),
          ),
        );
        return;
      }

      final matchesOption = options.any(
        (opt) => opt.toLowerCase() == answer.toLowerCase(),
      );
      if (!matchesOption) {
        options.add(answer);
      }
    }

    Navigator.of(context).pop(
      DraftQuestion(
        type: _type,
        prompt: prompt,
        options: options,
        correctAnswer: answer,
        explanation: explanation.isEmpty ? null : explanation,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _isEditing ? 'Soruyu Düzenle' : 'Yeni Soru Ekle',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              SegmentedButton<QuestionType>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment<QuestionType>(
                    value: QuestionType.mcq,
                    label: Text('Çoktan Seçmeli'),
                    icon: Icon(Icons.list_alt_rounded, size: 18),
                  ),
                  ButtonSegment<QuestionType>(
                    value: QuestionType.fillBlank,
                    label: Text('Boşluk Doldurma'),
                    icon: Icon(Icons.edit_note_rounded, size: 18),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (selection) {
                  if (selection.isNotEmpty) {
                    setState(() => _type = selection.first);
                  }
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _promptController,
                maxLines: 3,
                minLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Soru Metni',
                  alignLabelWithHint: true,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Soru metni boş bırakılamaz.';
                  }
                  return null;
                },
              ),
              if (_type == QuestionType.mcq) ...[
                const SizedBox(height: 14),
                Text(
                  'Seçenekler',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                ...List.generate(4, (index) {
                  final letter = String.fromCharCode(65 + index);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TextFormField(
                      controller: _optionControllers[index],
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: '$letter Şıkkı',
                        suffixIcon: IconButton(
                          tooltip: 'Doğru cevap olarak seç',
                          icon: Icon(
                            _optionControllers[index].text.trim().isNotEmpty &&
                                    _optionControllers[index].text.trim() ==
                                        _answerController.text.trim()
                                ? Icons.check_circle_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 20,
                          ),
                          onPressed: () {
                            final text = _optionControllers[index].text.trim();
                            if (text.isNotEmpty) {
                              setState(() => _answerController.text = text);
                            }
                          },
                        ),
                      ),
                    ),
                  );
                }),
              ],
              const SizedBox(height: 8),
              TextFormField(
                controller: _answerController,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Doğru Cevap',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Doğru cevap boş bırakılamaz.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _explanationController,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Açıklama (İsteğe bağlı)',
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _save,
                child: Text(_isEditing ? 'Soruyu Güncelle' : 'Soruyu Ekle'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
