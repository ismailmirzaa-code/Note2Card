import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists application settings and streak counters in SharedPreferences.
class SettingsService {
  static const String _keyApiKey = 'gemini_api_key';
  static const String _keyModelName = 'gemini_model_name';
  static const String _keyDailyGoal = 'daily_question_goal';
  static const String _keyThemeMode = 'theme_mode';
  static const String _keyCurrentStreak = 'current_streak';
  static const String _keyLongestStreak = 'longest_streak';
  static const String _keyLastCompletedDate = 'last_goal_completed_date';
  static const String _keyCompletedGoalDates = 'goal_completed_dates';

  static const String defaultModelName = 'gemini-4-hydrogen';
  static const int defaultDailyGoal = 15;

  Future<String> getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyApiKey) ?? '';
  }

  Future<void> setApiKey(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyApiKey, value.trim());
  }

  Future<String> getModelName() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_keyModelName);
    if (stored == null || stored.trim().isEmpty) {
      return defaultModelName;
    }
    return stored.trim();
  }

  Future<void> setModelName(String value) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = value.trim();
    await prefs.setString(
      _keyModelName,
      trimmed.isEmpty ? defaultModelName : trimmed,
    );
  }

  Future<int> getDailyGoal() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyDailyGoal) ?? defaultDailyGoal;
  }

  Future<void> setDailyGoal(int goal) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyDailyGoal, goal.clamp(5, 100));
  }

  Future<ThemeMode> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_keyThemeMode);
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await prefs.setString(_keyThemeMode, value);
  }

  Future<int> getCurrentStreak() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyCurrentStreak) ?? 0;
  }

  Future<int> getLongestStreak() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyLongestStreak) ?? 0;
  }

  Future<String?> getLastCompletedDate() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyLastCompletedDate);
  }

  /// Date keys (`YYYY-MM-DD`) on which the daily goal was completed.
  Future<List<String>> getCompletedGoalDates() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_keyCompletedGoalDates) ?? const [];
  }

  Future<void> setCompletedGoalDates(List<String> dates) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyCompletedGoalDates, dates);
  }

  Future<void> saveStreak({
    required int currentStreak,
    required int longestStreak,
    required String? lastCompletedDate,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyCurrentStreak, currentStreak);
    await prefs.setInt(_keyLongestStreak, longestStreak);
    if (lastCompletedDate == null) {
      await prefs.remove(_keyLastCompletedDate);
    } else {
      await prefs.setString(_keyLastCompletedDate, lastCompletedDate);
    }
  }
}
