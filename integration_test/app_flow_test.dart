import 'package:extrato_financeiro/app/app.dart';
import 'package:extrato_financeiro/app/config/app_config.dart';
import 'package:extrato_financeiro/app/di/service_locator.dart';
import 'package:extrato_financeiro/presentation/shared/widgets/transaction_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('E2E smoke flow with mock data', (tester) async {
    await initializeDateFormatting('pt_BR');
    final deps = AppDependencies.create(
      config: const AppConfig(useMockData: true),
    );
    await deps.themeViewModel.load();

    await tester.pumpWidget(ExtratoFinanceiroApp(dependencies: deps));
    await tester.pumpAndSettle();

    expect(find.text('Saldo disponível'), findsOneWidget);

    final statementBtn = find.byKey(const Key('view_full_statement_button'));
    await tester.scrollUntilVisible(
      statementBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(statementBtn);
    await tester.pumpAndSettle();

    expect(find.text('Extrato Financeiro'), findsOneWidget);
    expect(find.byType(TransactionTile), findsAtLeastNWidgets(1));
  });
}
