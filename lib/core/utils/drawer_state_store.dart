import 'package:shared_preferences/shared_preferences.dart';

/// Remembers whether each collapsible drawer on My Tasks was left open, so it
/// opens the same way next launch. Failures (no storage, tests without a
/// mock) fall back to the default and are not worth reporting.
class DrawerStateStore {
  DrawerStateStore._();

  static const assignments = 'drawer_expanded_assignments';
  static const upcomingRecurring = 'drawer_expanded_upcoming_recurring';
  static const completed = 'drawer_expanded_completed';

  static Future<bool?> load(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(key);
    } catch (_) {
      return null;
    }
  }

  static Future<void> save(String key, bool expanded) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, expanded);
    } catch (_) {}
  }
}
