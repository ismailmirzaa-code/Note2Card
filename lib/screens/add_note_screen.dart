import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/course.dart';
import '../models/note_analysis_result.dart';
import '../providers/course_provider.dart';
import '../providers/settings_provider.dart';
import '../services/gemini_service.dart';
import '../theme/app_theme.dart';
import 'note_preview_screen.dart';
import 'settings_screen.dart';

/// Screen for pasting study notes and optionally attaching images or PDFs for Gemini analysis.
class AddNoteScreen extends StatefulWidget {
  const AddNoteScreen({
    super.key,
    this.initialCourse,
    this.onOpenSettings,
  });

  final Course? initialCourse;
  final VoidCallback? onOpenSettings;

  @override
  State<AddNoteScreen> createState() => _AddNoteScreenState();
}

class _AddNoteScreenState extends State<AddNoteScreen> {
  static const int _maxAttachmentBytes = 15 * 1024 * 1024; // 15 MB

  final _noteController = TextEditingController();
  final _imagePicker = ImagePicker();
  final _geminiService = GeminiService();

  int? _selectedCourseId;
  final List<NoteAttachment> _attachments = [];
  bool _isAnalyzing = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedCourseId = widget.initialCourse?.id;
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Course? _resolveSelectedCourse(List<CourseWithStats> items) {
    if (items.isEmpty) return null;
    if (_selectedCourseId != null) {
      for (final item in items) {
        if (item.course.id == _selectedCourseId) {
          return item.course;
        }
      }
    }
    return items.first.course;
  }

  void _navigateToSettings() {
    if (widget.onOpenSettings != null) {
      Navigator.of(context).pop(false);
      widget.onOpenSettings!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
    );
  }

  Future<void> _showMissingApiKeyDialog() async {
    final goSettings = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Gemini API Anahtarı Gerekli'),
        content: const Text(
          'Notlarını analiz edebilmek için önce Ayarlar ekranından Gemini API anahtarını eklemelisin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Ayarlar\'a Git'),
          ),
        ],
      ),
    );

    if (goSettings == true && mounted) {
      _navigateToSettings();
    }
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (!mounted) return;
    if (text == null || text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Panoda yapıştırılacak metin bulunamadı.')),
      );
      return;
    }

    final current = _noteController.text;
    if (current.trim().isEmpty) {
      _noteController.text = text;
    } else {
      _noteController.text = '$current\n\n$text';
    }
    _noteController.selection = TextSelection.fromPosition(
      TextPosition(offset: _noteController.text.length),
    );
    setState(() => _errorMessage = null);
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1920,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      if (!mounted) return;

      if (bytes.length > _maxAttachmentBytes) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Seçilen görsel 15 MB sınırını aşıyor.'),
          ),
        );
        return;
      }

      final mimeType = _inferImageMimeType(picked.name);
      setState(() {
        _attachments.add(
          NoteAttachment(
            fileName: picked.name,
            mimeType: mimeType,
            bytes: bytes,
          ),
        );
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Görsel seçilirken hata oluştu: $e')),
      );
    }
  }

  Future<void> _pickPdf() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      Uint8List? bytes = file.bytes;
      if (bytes == null && file.path != null) {
        bytes = await File(file.path!).readAsBytes();
      }
      if (bytes == null || !mounted) return;

      if (bytes.length > _maxAttachmentBytes) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Seçilen PDF dosyası 15 MB sınırını aşıyor.'),
          ),
        );
        return;
      }

      setState(() {
        _attachments.add(
          NoteAttachment(
            fileName: file.name,
            mimeType: 'application/pdf',
            bytes: bytes!,
          ),
        );
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF seçilirken hata oluştu: $e')),
      );
    }
  }

  String _inferImageMimeType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.heic') || lower.endsWith('.heif')) {
      return 'image/heic';
    }
    return 'image/jpeg';
  }

  Future<void> _analyzeNote(Course selectedCourse) async {
    final settings = context.read<SettingsProvider>();
    if (!settings.hasApiKey) {
      await _showMissingApiKeyDialog();
      return;
    }

    final noteText = _noteController.text.trim();
    if (noteText.isEmpty && _attachments.isEmpty) {
      setState(() {
        _errorMessage =
            'Lütfen analiz için not metni yapıştırın veya görsel/PDF ekleyin.';
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isAnalyzing = true;
      _errorMessage = null;
    });

    try {
      final result = await _geminiService.analyzeNote(
        apiKey: settings.apiKey,
        modelName: settings.modelName,
        course: selectedCourse,
        noteText: noteText,
        attachments: List<NoteAttachment>.unmodifiable(_attachments),
      );

      if (!mounted) return;
      setState(() => _isAnalyzing = false);

      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => NotePreviewScreen(
            course: selectedCourse,
            initialResult: result,
            rawNote: noteText.isEmpty ? null : noteText,
          ),
        ),
      );

      if (saved == true && mounted) {
        Navigator.of(context).pop(true);
      }
    } on GeminiApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isAnalyzing = false;
        _errorMessage = e.message;
      });
      if (e.isMissingApiKey) {
        await _showMissingApiKeyDialog();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isAnalyzing = false;
        _errorMessage = 'Beklenmeyen bir hata oluştu: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final settings = context.watch<SettingsProvider>();
    final courses = context.watch<CourseProvider>().courses;
    final selectedCourse = _resolveSelectedCourse(courses);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Yeni Not Ekle'),
      ),
      body: selectedCourse == null
          ? Padding(
              padding: const EdgeInsets.all(AppTheme.pagePadding),
              child: Center(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.school_outlined,
                          size: 42,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Henüz ders bulunmuyor',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Not ekleyebilmek için önce Dersler sekmesinden bir ders oluşturmalısın.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(AppTheme.pagePadding),
              children: [
                if (!settings.hasApiKey) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.warningColor.withAlpha(28),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.key_outlined,
                              color: AppTheme.warningColor,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'API Anahtarı Eksik',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Analiz başlatmadan önce Gemini API anahtarını Ayarlar\'a ekle.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: _navigateToSettings,
                            child: const Text('Ayarlar'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Course selection
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ders Seçimi',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<int>(
                          value: selectedCourse.id,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.menu_book_outlined),
                          ),
                          items: courses.map((item) {
                            final c = item.course;
                            final suffix = c.isLanguageMode
                                ? '${c.mode.displayLabel} · ${c.languageDisplayName}'
                                : c.mode.displayLabel;
                            return DropdownMenuItem<int>(
                              value: c.id,
                              child: Text(
                                '${c.name} ($suffix)',
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: _isAnalyzing
                              ? null
                              : (value) {
                                  setState(() => _selectedCourseId = value);
                                },
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(
                              selectedCourse.isLanguageMode
                                  ? Icons.translate_rounded
                                  : Icons.auto_stories_rounded,
                              size: 16,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                selectedCourse.isLanguageMode
                                    ? 'Dil Modu (${selectedCourse.languageDisplayName}): Artikel, çoğul/fiil çekimi, örnek cümle ve yazım düzeltme aktif.'
                                    : 'Genel Ders Modu: Kavram-tanım kartları, konu özeti ve anlama soruları üretilir.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Main text paste area
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Çalışma Notun',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_noteController.text.isNotEmpty)
                                  TextButton(
                                    onPressed: _isAnalyzing
                                        ? null
                                        : () {
                                            _noteController.clear();
                                            setState(() {});
                                          },
                                    child: const Text('Temizle'),
                                  ),
                                TextButton.icon(
                                  onPressed: _isAnalyzing
                                      ? null
                                      : _pasteFromClipboard,
                                  icon: const Icon(
                                    Icons.content_paste_rounded,
                                    size: 17,
                                  ),
                                  label: const Text('Yapıştır'),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _noteController,
                          enabled: !_isAnalyzing,
                          maxLines: 10,
                          minLines: 6,
                          textCapitalization: TextCapitalization.sentences,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            hintText:
                                'Samsung Notes veya el yazısından dönüştürülen notlarını buraya yapıştır...\n\nYazım hataları ve Almanca özel karakterler (ä, ö, ü, ß) analiz sırasında otomatik düzeltilir.',
                            alignLabelWithHint: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Optional image / PDF attachments
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Fotoğraf veya PDF Ekle (İsteğe bağlı)',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Defter fotoğrafı, ekran görüntüsü veya PDF ders notu ekleyebilirsin.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _isAnalyzing
                                    ? null
                                    : () => _pickImage(ImageSource.gallery),
                                icon: const Icon(
                                  Icons.photo_library_outlined,
                                  size: 18,
                                ),
                                label: const Text('Galeri'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _isAnalyzing
                                    ? null
                                    : () => _pickImage(ImageSource.camera),
                                icon: const Icon(
                                  Icons.photo_camera_outlined,
                                  size: 18,
                                ),
                                label: const Text('Kamera'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _isAnalyzing ? null : _pickPdf,
                                icon: const Icon(
                                  Icons.picture_as_pdf_outlined,
                                  size: 18,
                                ),
                                label: const Text('PDF'),
                              ),
                            ),
                          ],
                        ),
                        if (_attachments.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          ...List.generate(_attachments.length, (index) {
                            final file = _attachments[index];
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: colorScheme.outlineVariant,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      file.isPdf
                                          ? Icons.picture_as_pdf_rounded
                                          : Icons.image_outlined,
                                      size: 20,
                                      color: colorScheme.primary,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            file.fileName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Text(
                                            file.formattedSize,
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Eki kaldır',
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                      ),
                                      onPressed: _isAnalyzing
                                          ? null
                                          : () {
                                              setState(() {
                                                _attachments.removeAt(index);
                                              });
                                            },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ],
                    ),
                  ),
                ),

                if (_errorMessage != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colorScheme.error.withAlpha(22),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: colorScheme.error.withAlpha(90),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          color: colorScheme.error,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurface,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                FilledButton.icon(
                  onPressed: _isAnalyzing
                      ? null
                      : () => _analyzeNote(selectedCourse),
                  icon: _isAnalyzing
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: colorScheme.onPrimary,
                          ),
                        )
                      : const Icon(Icons.auto_awesome_rounded),
                  label: Text(
                    _isAnalyzing
                        ? 'Gemini notlarını analiz ediyor...'
                        : 'Yapay Zeka ile Analiz Et',
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    'Model: ${settings.modelName}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
    );
  }
}
