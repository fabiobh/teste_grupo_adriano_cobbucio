import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'app/di/service_locator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');

  final dependencies = AppDependencies.create();
  await dependencies.themeViewModel.load();

  runApp(ExtratoFinanceiroApp(dependencies: dependencies));
}
