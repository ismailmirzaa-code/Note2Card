import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/course_provider.dart';
import '../providers/settings_provider.dart';
import '../services/backup_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';

/// Settings screen backed by SharedPreferences: Gemini API key, model, daily goal, theme, and JSON backup controls.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _apiKeyController;
  late final TextEditingController _modelController;
  final BackupService _backupService = BackupService();
  bool _obscureApiKey = true;
  bool _controllersInitialized = false;
  bool _isExporting = false;
  bool _isImporting = false;

  @override
  void initState() {
    super.initState();
    _apiKeyController = TextEditingController();
    _modelController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final settings = context.read<SettingsProvider>();
    if (!_controllersInitialized && settings.isLoaded) {
      _apiKeyController.text = settings.apiKey;
      _modelController.text = settings.modelName;
      _controllersInitialized = true;
    }
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  Future<void> _saveAiSettings() async {
    final settings = context.read<SettingsProvider>();
    await settings.updateApiKey(_apiKeyController.text);
    await settings.updateModelName(_modelController.text);
    _modelController.text = settings.modelName;

    if (!mounted) return;
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Yapay zeka ayarları kaydedildi.')),
    );
  }

  Future<void> _exportBackup() async {
    if (_isExporting || _isImporting) return;
    setState(() => _isExporting = true);

    try {
      final payload = await _backupService.exportAndShareBackup();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Yedek hazırlandı (${payload.courses.length} ders, ${payload.topics.length} konu, ${payload.cards.length} kart).',
          ),
        ),
      );
    } on BackupException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Yedekleme sırasında beklenmeyen hata: $e')),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _importBackup() async {
    if (_isExporting || _isImporting) return;
    setState(() => _isImporting = true);

    try {
      final payload = await _backupService.pickAndValidateBackup();
      if (!mounted) return;
      if (payload == null) {
        setState(() => _isImporting = false);
        return;
      }

      setState(() => _isImporting = false);
      final selectedMode = await _showRestoreModeDialog(payload);
      if (selectedMode == null || !mounted) return;

      setState(() => _isImporting = true);
      await _backupService.restoreBackup(payload, mode: selectedMode);

      if (!mounted) return;
      final courseProvider = context.read<CourseProvider>();
      final settingsProvider = context.read<SettingsProvider>();
      await Future.wait([
        courseProvider.loadAll(),
        settingsProvider.loadSettings(),
      ]);

      if (!mounted) return;
      final modeLabel = selectedMode == BackupRestoreMode.overwrite
          ? 'üzerine yazılarak'
          : 'mevcut verilerle birleştirilerek';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.successColor,
          content: Text(
            'Yedek $modeLabel geri yüklendi (${payload.courses.length} ders, ${payload.cards.length} kart).',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    } on BackupException catch (e) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Geçersiz Yedek Dosyası'),
          content: Text(e.message),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Tamam'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Geri yükleme sırasında hata oluştu: $e')),
      );
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  Future<BackupRestoreMode?> _showRestoreModeDialog(BackupPayload payload) {
    final exportedDate =
        '${payload.exportedAt.day.toString().padLeft(2, '0')}.${payload.exportedAt.month.toString().padLeft(2, '0')}.${payload.exportedAt.year}';

    return showDialog<BackupRestoreMode>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return AlertDialog(
          title: const Text('Yedekten Geri Yükle'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Yedek dosyası doğrulandı ($exportedDate):',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '• ${payload.courses.length} ders\n'
                '• ${payload.topics.length} konu\n'
                '• ${payload.cards.length} kart\n'
                '• ${payload.questions.length} soru\n'
                '• ${payload.studyLogs.length} çalışma kaydı',
                style: theme.textTheme.bodySmall?.copyWith(height: 1.5),
              ),
              const SizedBox(height: 12),
              Text(
                'Bu verileri nasıl aktarmak istersin?',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Vazgeç'),
            ),
            OutlinedButton(
              onPressed: () =>
                  Navigator.of(context).pop(BackupRestoreMode.merge),
              child: const Text('Birleştir'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(context).pop(BackupRestoreMode.overwrite),
              style: FilledButton.styleFrom(
                backgroundColor: theme.colorScheme.error,
                foregroundColor: theme.colorScheme.onError,
              ),
              child: const Text('Üzerine Yaz'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final settings = context.watch<SettingsProvider>();

    if (!_controllersInitialized && settings.isLoaded) {
      _apiKeyController.text = settings.apiKey;
      _modelController.text = settings.modelName;
      _controllersInitialized = true;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ayarlar'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        children: [
          // AI Configuration
          _SectionTitle(title: 'Yapay Zeka (Gemini API)'),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'API Bağlantı Bilgileri',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: (settings.hasApiKey
                                  ? AppTheme.successColor
                                  : AppTheme.warningColor)
                              .withAlpha(24),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          settings.hasApiKey ? 'Kayıtlı' : 'Anahtar Eksik',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: settings.hasApiKey
                                ? AppTheme.successColor
                                : AppTheme.warningColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _apiKeyController,
                    obscureText: _obscureApiKey,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(
                      labelText: 'Gemini API Anahtarı',
                      hintText: 'AIza...',
                      prefixIcon: const Icon(Icons.key_outlined),
                      suffixIcon: IconButton(
                        tooltip: _obscureApiKey ? 'Göster' : 'Gizle',
                        icon: Icon(
                          _obscureApiKey
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () {
                          setState(() => _obscureApiKey = !_obscureApiKey);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _modelController,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(
                      labelText: 'Model Adı',
                      hintText: SettingsService.defaultModelName,
                      helperText:
                          'Varsayılan: ${SettingsService.defaultModelName}',
                      prefixIcon: const Icon(Icons.smart_toy_outlined),
                      suffixIcon: IconButton(
                        tooltip: 'Varsayılana sıfırla',
                        icon: const Icon(Icons.restart_alt_rounded),
                        onPressed: () {
                          _modelController.text =
                              SettingsService.defaultModelName;
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _saveAiSettings,
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: const Text('API Ayarlarını Kaydet'),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Daily Goal
          _SectionTitle(title: 'Çalışma Hedefi'),
          const SizedBox(height: 8),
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
                        'Günlük Soru Hedefi',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${settings.dailyGoal} soru',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Slider(
                    value: settings.dailyGoal.toDouble(),
                    min: 5,
                    max: 60,
                    divisions: 11,
                    label: '${settings.dailyGoal} soru',
                    onChanged: (value) {
                      settings.updateDailyGoal(value.round());
                    },
                  ),
                  Wrap(
                    spacing: 8,
                    children: [10, 15, 20, 30].map((preset) {
                      final isSelected = settings.dailyGoal == preset;
                      return ChoiceChip(
                        label: Text('$preset soru'),
                        selected: isSelected,
                        onSelected: (_) => settings.updateDailyGoal(preset),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Appearance / Theme
          _SectionTitle(title: 'Görünüm'),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Uygulama Teması',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.system,
                          label: Text('Sistem'),
                          icon: Icon(Icons.brightness_auto_outlined, size: 18),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.light,
                          label: Text('Açık'),
                          icon: Icon(Icons.light_mode_outlined, size: 18),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.dark,
                          label: Text('Koyu'),
                          icon: Icon(Icons.dark_mode_outlined, size: 18),
                        ),
                      ],
                      selected: {settings.themeMode},
                      onSelectionChanged: (selection) {
                        if (selection.isNotEmpty) {
                          settings.updateThemeMode(selection.first);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Backup & Restore
          _SectionTitle(title: 'Veri ve Yedekleme'),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Tüm derslerin, kartların ve çalışma geçmişin yalnızca cihazında yerel SQLite veritabanında saklanır.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed:
                        (_isExporting || _isImporting) ? null : _exportBackup,
                    icon: _isExporting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.upload_file_outlined, size: 19),
                    label: Text(
                      _isExporting
                          ? 'Yedek hazırlanıyor...'
                          : 'Verileri Yedekle (JSON Dışa Aktar)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed:
                        (_isExporting || _isImporting) ? null : _importBackup,
                    icon: _isImporting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download_outlined, size: 19),
                    label: Text(
                      _isImporting
                          ? 'Yedek işleniyor...'
                          : 'Yedekten Geri Yükle (JSON İçe Aktar)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
