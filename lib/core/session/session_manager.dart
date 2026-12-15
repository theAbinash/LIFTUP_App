import 'package:shared_preferences/shared_preferences.dart';

class SessionManager {
  static const _keyUserId = "logged_in_user_id";
  static const _keyOnboardingDone = "has_completed_onboarding";
  static const _keyComebackDismissedAt = "comeback_prompt_dismissed_at";

  static Future<void> saveUserId(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyUserId, userId);
  }

  static Future<int?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyUserId);
  }

  static Future<bool> hasCompletedOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyOnboardingDone) ?? false;
  }

  static Future<void> setOnboardingCompleted(bool completed) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboardingDone, completed);
  }

  static Future<DateTime?> getComebackDismissedAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyComebackDismissedAt);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  static Future<void> setComebackDismissedAt(DateTime timestamp) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyComebackDismissedAt,
      timestamp.toIso8601String(),
    );
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUserId);
  }
}
