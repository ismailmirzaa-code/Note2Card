import 'package:flutter/material.dart';

import '../models/course.dart';

class CourseFormResult {
  const CourseFormResult({
    required this.name,
    required this.mode,
    this.languageCode,
    this.description,
  });

  final String name;
  final CourseMode mode;
  final String? languageCode;
  final String? description;
}

/// Bottom sheet form for creating a new course or editing an existing one.
class CourseFormSheet extends StatefulWidget {
  const CourseFormSheet({
    super.key,
    this.initialCourse,
  });

  final Course? initialCourse;

  static Future<CourseFormResult?> show(
    BuildContext context, {
    Course? initialCourse,
  }) {
    return showModalBottomSheet<CourseFormResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => CourseFormSheet(initialCourse: initialCourse),
    );
  }

  @override
  State<CourseFormSheet> createState() => _CourseFormSheetState();
}

class _CourseFormSheetState extends State<CourseFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late CourseMode _selectedMode;
  late String _selectedLanguageCode;

  bool get _isEditing => widget.initialCourse != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialCourse;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _descriptionController =
        TextEditingController(text: initial?.description ?? '');
    _selectedMode = initial?.mode ?? CourseMode.language;
    _selectedLanguageCode = initial?.languageCode ?? 'de-DE';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final result = CourseFormResult(
      name: _nameController.text.trim(),
      mode: _selectedMode,
      languageCode:
          _selectedMode == CourseMode.language ? _selectedLanguageCode : null,
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
    );
    Navigator.of(context).pop(result);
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
                _isEditing ? 'Dersi Düzenle' : 'Yeni Ders Oluştur',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Ders Adı',
                  hintText: 'Örn: Almanca A2, Biyoloji, Tarih',
                  prefixIcon: Icon(Icons.menu_book_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Lütfen bir ders adı girin.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Text(
                'Ders Modu',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _ModeOptionCard(
                      icon: Icons.translate_rounded,
                      title: 'Dil Modu',
                      subtitle: 'Artikel, telaffuz ve örnek cümle',
                      selected: _selectedMode == CourseMode.language,
                      onTap: () {
                        setState(() => _selectedMode = CourseMode.language);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ModeOptionCard(
                      icon: Icons.auto_stories_rounded,
                      title: 'Genel Ders',
                      subtitle: 'Kavram-tanım ve konu özeti',
                      selected: _selectedMode == CourseMode.general,
                      onTap: () {
                        setState(() => _selectedMode = CourseMode.general);
                      },
                    ),
                  ),
                ],
              ),
              if (_selectedMode == CourseMode.language) ...[
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _selectedLanguageCode,
                  decoration: const InputDecoration(
                    labelText: 'Hedef Dil',
                    prefixIcon: Icon(Icons.language_rounded),
                  ),
                  items: SupportedLanguage.defaults
                      .map(
                        (lang) => DropdownMenuItem<String>(
                          value: lang.code,
                          child: Text('${lang.name} (${lang.code})'),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedLanguageCode = value);
                    }
                  },
                ),
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Kısa Açıklama (İsteğe bağlı)',
                  hintText: 'Örn: Günlük konuşma kalıpları ve gramer notları',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _submit,
                child: Text(_isEditing ? 'Değişiklikleri Kaydet' : 'Dersi Oluştur'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeOptionCard extends StatelessWidget {
  const _ModeOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? colorScheme.primary.withAlpha(24)
              : colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? colorScheme.primary : colorScheme.outlineVariant,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              size: 22,
              color: selected
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: selected ? colorScheme.primary : colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
