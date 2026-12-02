import 'package:extrato_financeiro/presentation/viewmodels/theme_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_fakes.dart';

void main() {
  group('ThemeViewModel', () {
    test(
      'loads persisted theme mode and toggles between light and dark',
      () async {
        final prefs = FakePreferencesRepository()..themeModeName = 'light';
        final vm = ThemeViewModel(prefs);

        await vm.load();
        expect(vm.themeMode, ThemeMode.light);

        await vm.toggleTheme();
        expect(vm.themeMode, ThemeMode.dark);
        expect(prefs.themeModeName, 'dark');

        await vm.toggleTheme();
        expect(vm.themeMode, ThemeMode.light);
        expect(prefs.themeModeName, 'light');
      },
    );
  });
}
