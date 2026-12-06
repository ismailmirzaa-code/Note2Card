import 'package:flutter/material.dart';

import '../models/study_card.dart';
import '../services/settings_service.dart';

/// Manages persisted user settings (Gemini API key, model, daily goal, theme, streak).
class SettingsProvider extends ChangeNotifier {
  SettingsProvider({SettingsService? service})
      : _service = service ?? SettingsService();

  final SettingsService _service;

  bool _isLoaded = false;
  String _apiKey = '';
  String _modelName = SettingsService.defaultModelName;
  int _dailyGoal = SettingsService.defaultDailyGoal;
  ThemeMode _themeMode = ThemeMode.system;
  int _currentStreak = 0;
  int _longestStreak = 0;
  String? _lastCompletedDate;
  final Set<String> _completedGoalDates = <String>{};

  static const int _maxStoredGoalDates = 400;

  bool get isLoaded => _isLoaded;
  String get apiKey => _apiKey;
  bool get hasApiKey => _apiKey.trim().isNotEmpty;
  String get modelName => _modelName;
  int get dailyGoal => _dailyGoal;
  ThemeMode get themeMode => _themeMode;
  int get longestStreak => _longestStreak;
  String? get lastCompletedDate => _lastCompletedDate;
  Set<String> get completedGoalDates => Set.unmodifiable(_completedGoalDates);

  bool isGoalCompletedOn(String dateKey) =>
      _completedGoalDates.contains(dateKey);

  bool get isTodayGoalCompleted =>
      _completedGoalDates.contains(StudyCard.formatDateKey(DateTime.now()));

  /// Returns active streak count, resetting visually to 0 if more than 1 day was missed.
  int get currentStreak {
    if (_lastCompletedDate == null || _currentStreak == 0) return 0;
    final now = DateTime.now();
    final todayKey = StudyCard.formatDateKey(now);
    final yesterdayKey =
        StudyCard.formatDateKey(now.subtract(const Duration(days: 1)));
    if (_lastCompletedDate == todayKey || _lastCompletedDate == yesterdayKey) {
      return _currentStreak;
    }
    return 0;
  }

  Future<void> loadSettings() async {
    _apiKey = await _service.getApiKey();
    _modelName = await _service.getModelName();
    _dailyGoal = await _service.getDailyGoal();
    _themeMode = await _service.getThemeMode();
    _currentStreak = await _service.getCurrentStreak();
    _longestStreak = await _service.getLongestStreak();
    _lastCompletedDate = await _service.getLastCompletedDate();
    final storedDates = await _service.getCompletedGoalDates();
    _completedGoalDates
      ..clear()
      ..addAll(storedDates);
    if (_lastCompletedDate != null) {
      _completedGoalDates.add(_lastCompletedDate!);
    }
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> updateApiKey(String value) async {
    _apiKey = value.trim();
    await _service.setApiKey(_apiKey);
    notifyListeners();
  }

  Future<void> updateModelName(String value) async {
    final trimmed = value.trim();
    _modelName = trimmed.isEmpty ? SettingsService.defaultModelName : trimmed;
    await _service.setModelName(_modelName);
    notifyListeners();
  }

  Future<void> updateDailyGoal(int goal) async {
    _dailyGoal = goal.clamp(5, 100);
    await _service.setDailyGoal(_dailyGoal);
    notifyListeners();
  }

  Future<void> updateThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await _service.setThemeMode(mode);
    notifyListeners();
  }

  /// Marks today's goal as completed and updates current/longest streak if needed.
  ///
  /// Returns true only the first time it is called on a given day.
  Future<bool> markDailyGoalCompleted() async {
    final now = DateTime.now();
    final todayKey = StudyCard.formatDateKey(now);
    if (_lastCompletedDate == todayKey) return false;

    final yesterdayKey =
        StudyCard.formatDateKey(now.subtract(const Duration(days: 1)));

    if (_lastCompletedDate == yesterdayKey) {
      _currentStreak += 1;
    } else {
      _currentStreak = 1;
    }

    if (_currentStreak > _longestStreak) {
      _longestStreak = _currentStreak;
    }
    _lastCompletedDate = todayKey;

    _completedGoalDates.add(todayKey);
    final sortedDates = _completedGoalDates.toList()..sort();
    if (sortedDates.length > _maxStoredGoalDates) {
      sortedDates.removeRange(0, sortedDates.length - _maxStoredGoalDates);
    }
    _completedGoalDates
      ..clear()
      ..addAll(sortedDates);

    await _service.saveStreak(
      currentStreak: _currentStreak,
      longestStreak: _longestStreak,
      lastCompletedDate: _lastCompletedDate,
    );
    await _service.setCompletedGoalDates(sortedDates);
    notifyListeners();
    return true;
  }
}
