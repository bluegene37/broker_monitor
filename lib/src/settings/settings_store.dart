import 'package:shared_preferences/shared_preferences.dart';

import '../models/settings.dart';

/// Loads and saves [Settings] with shared_preferences.
class SettingsStore {
  static const _prefix = 'broker_monitor.';

  Future<Settings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final map = <String, Object?>{};
    for (final key in const Settings().toMap().keys) {
      map[key] = prefs.get('$_prefix$key');
    }
    return Settings.fromMap(map);
  }

  Future<void> save(Settings settings) async {
    final prefs = await SharedPreferences.getInstance();
    for (final entry in settings.toMap().entries) {
      final key = '$_prefix${entry.key}';
      final value = entry.value;
      switch (value) {
        case final String s:
          await prefs.setString(key, s);
        case final int i:
          await prefs.setInt(key, i);
        case final bool b:
          await prefs.setBool(key, b);
      }
    }
  }
}
