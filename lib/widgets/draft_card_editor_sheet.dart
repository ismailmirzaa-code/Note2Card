import 'package:flutter/material.dart';

import '../models/course.dart';
import '../models/note_analysis_result.dart';
import '../theme/app_theme.dart';

/// Modal bottom sheet to add or edit a [DraftCard] during note preview.
class DraftCardEditorSheet extends StatefulWidget {
  const DraftCardEditorSheet({
    super.key,
    required this.course,
    this.initialCard,
  });

  final Course course;
  final DraftCard? initialCard;

  static Future<DraftCard?> show(
    BuildContext context, {
    required Course course,
    DraftCard? initialCard,
  }) {
    return showModalBottomSheet<DraftCard>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => DraftCardEditorSheet(
        course: course,
        initialCard: initialCard,
      ),
    );
  }

  @override
  State<DraftCardEditorSheet> createState() => _DraftCardEditorSheetState();
}

class _DraftCardEditorSheetState extends State<DraftCardEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _frontController;
  late final TextEditingController _backController;
  late final TextEditingController _articleController;
  late final TextEditingController _pluralController;
  late final TextEditingController _exampleController;
  late final TextEditingController _noteController;

  bool get _isEditing => widget.initialCard != null;
  bool get _isLanguageMode => widget.course.isLanguageMode;
  bool get _isGerman => widget.course.isGerman;

  @override
  void initState() {
    super.initState();
    final card = widget.initialCard;
    _frontController = TextEditingController(text: card?.front ?? '');
    _backController = TextEditingController(text: card?.back ?? '');
    _articleController = TextEditingController(text: card?.article ?? '');
    _pluralController = TextEditingController(text: card?.pluralOrForm ?? '');
    _exampleController =
        TextEditingController(text: card?.exampleSentence ?? '');
    _noteController = TextEditingController(text: card?.extraNote ?? '');
  }

  @override
  void dispose() {
    _frontController.dispose();
    _backController.dispose();
    _articleController.dispose();
    _pluralController.dispose();
    _exampleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String? _optionalText(TextEditingController controller) {
    final trimmed = controller.text.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final updated = DraftCard(
      front: _frontController.text.trim(),
      back: _backController.text.trim(),
      article: _isLanguageMode ? _optionalText(_articleController) : null,
      pluralOrForm: _isLanguageMode ? _optionalText(_pluralController) : null,
      exampleSentence: _optionalText(_exampleController),
      extraNote: _optionalText(_noteController),
    );
    Navigator.of(context).pop(updated);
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
                _isEditing ? 'Kartı Düzenle' : 'Yeni Kart Ekle',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              if (_isLanguageMode) ...[
                if (_isGerman) ...[
                  Text(
                    'Artikel (İsimler için)',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      _ArticleChoiceChip(
                        label: 'Yok',
                        color: theme.colorScheme.onSurfaceVariant,
                        selected: _articleController.text.trim().isEmpty,
                        onSelected: () {
                          setState(() => _articleController.clear());
                        },
                      ),
                      for (final art in const ['der', 'die', 'das'])
                        _ArticleChoiceChip(
                          label: art,
                          color: AppTheme.articleColor(art) ??
                              theme.colorScheme.primary,
                          selected: _articleController.text
                                  .trim()
                                  .toLowerCase() ==
                              art,
                          onSelected: () {
                            setState(() => _articleController.text = art);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ] else ...[
                  TextFormField(
                    controller: _articleController,
                    decoration: const InputDecoration(
                      labelText: 'Artikel (İsteğe bağlı)',
                      hintText: 'Örn: le, la, el',
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
              TextFormField(
                controller: _frontController,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText:
                      _isLanguageMode ? 'Ön Yüz (Kelime / İfade)' : 'Kavram / Terim',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Bu alan boş bırakılamaz.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _backController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: _isLanguageMode ? 2 : 3,
                decoration: InputDecoration(
                  labelText:
                      _isLanguageMode ? 'Arka Yüz (Türkçe Anlam)' : 'Tanım / Açıklama',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Bu alan boş bırakılamaz.';
                  }
                  return null;
                },
              ),
              if (_isLanguageMode) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _pluralController,
                  decoration: const InputDecoration(
                    labelText: 'Çoğul / Fiil Çekimi (İsteğe bağlı)',
                    hintText: 'Örn: die Tische veya gehen – ging – ist gegangen',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _exampleController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: _isLanguageMode
                      ? 'Örnek Cümle (İsteğe bağlı)'
                      : 'Örnek (İsteğe bağlı)',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Ek Not / İpucu (İsteğe bağlı)',
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _save,
                child: Text(_isEditing ? 'Kartı Güncelle' : 'Kartı Ekle'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArticleChoiceChip extends StatelessWidget {
  const _ArticleChoiceChip({
    required this.label,
    required this.color,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: selected ? color : null,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      selected: selected,
      selectedColor: color.withAlpha(32),
      side: BorderSide(
        color: selected ? color : Theme.of(context).colorScheme.outlineVariant,
      ),
      onSelected: (_) => onSelected(),
    );
  }
}
