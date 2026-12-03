import 'package:flutter/material.dart';

import '../presentation/views/dashboard/dashboard_page.dart';
import '../presentation/views/statement/statement_page.dart';
import '../presentation/views/transaction_detail/transaction_detail_page.dart';
import 'di/service_locator.dart';

abstract final class AppRoutes {
  static const String dashboard = '/';
  static const String statement = '/statement';
  static const String transactionDetail = '/transaction-detail';

  static Route<dynamic> onGenerateRoute(
    RouteSettings settings,
    AppDependencies dependencies,
  ) {
    switch (settings.name) {
      case dashboard:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const DashboardPage(),
        );
      case statement:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const StatementPage(),
        );
      case transactionDetail:
        final transactionId = settings.arguments is String
            ? settings.arguments! as String
            : '';
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => TransactionDetailPage(
            transactionId: transactionId,
            viewModel: dependencies.createTransactionDetailViewModel(),
            ownsViewModel: true,
          ),
        );
      default:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const DashboardPage(),
        );
    }
  }
}
