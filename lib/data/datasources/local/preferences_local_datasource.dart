import 'package:shared_preferences/shared_preferences.dart';

abstract interface class PreferencesLocalDataSource {
  Future<bool> isBalanceHidden();
  Future<void> setBalanceHidden(bool hidden);

  Future<String?> getThemeModeName();
  Future<void> setThemeModeName(String modeName);
}

class SharedPreferencesLocalDataSource implements PreferencesLocalDataSource {
  SharedPreferencesLocalDataSource(this._prefsFuture);

  static const String _balanceHiddenKey = 'pref_balance_hidden_v1';
  static const String _themeModeKey = 'pref_theme_mode_v1';

  final Future<SharedPreferences> _prefsFuture;

  @override
  Future<bool> isBalanceHidden() async {
    final prefs = await _prefsFuture;
    return prefs.getBool(_balanceHiddenKey) ?? false;
  }

  @override
  Future<void> setBalanceHidden(bool hidden) async {
    final prefs = await _prefsFuture;
    await prefs.setBool(_balanceHiddenKey, hidden);
  }

  @override
  Future<String?> getThemeModeName() async {
    final prefs = await _prefsFuture;
    return prefs.getString(_themeModeKey);
  }

  @override
  Future<void> setThemeModeName(String modeName) async {
    final prefs = await _prefsFuture;
    await prefs.setString(_themeModeKey, modeName);
  }
}
