import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import '../presentation/viewmodels/dashboard_viewmodel.dart';
import '../presentation/viewmodels/statement_viewmodel.dart';
import '../presentation/viewmodels/theme_viewmodel.dart';
import 'app_routes.dart';
import 'di/service_locator.dart';
import 'theme/app_theme.dart';

class ExtratoFinanceiroApp extends StatelessWidget {
  const ExtratoFinanceiroApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeViewModel>.value(
          value: dependencies.themeViewModel,
        ),
        ChangeNotifierProvider<DashboardViewModel>.value(
          value: dependencies.dashboardViewModel,
        ),
        ChangeNotifierProvider<StatementViewModel>.value(
          value: dependencies.statementViewModel,
        ),
      ],
      child: Consumer<ThemeViewModel>(
        builder: (context, themeVm, _) {
          return MaterialApp(
            title: 'Extrato Financeiro',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeVm.themeMode,
            locale: const Locale('pt', 'BR'),
            supportedLocales: const <Locale>[Locale('pt', 'BR')],
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            initialRoute: AppRoutes.dashboard,
            onGenerateRoute: (settings) =>
                AppRoutes.onGenerateRoute(settings, dependencies),
          );
        },
      ),
    );
  }
}
