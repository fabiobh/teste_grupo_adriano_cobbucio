import 'package:flutter/material.dart';

import '../../domain/repositories/preferences_repository.dart';

class ThemeViewModel extends ChangeNotifier {
  ThemeViewModel(this._preferencesRepository);

  final PreferencesRepository _preferencesRepository;

  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  Future<void> load() async {
    final saved = await _preferencesRepository.getThemeModeName();
    _themeMode = switch (saved) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _themeMode = switch (_themeMode) {
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.light,
      ThemeMode.system => ThemeMode.dark,
    };
    notifyListeners();
    await _preferencesRepository.setThemeModeName(_themeMode.name);
  }
}
