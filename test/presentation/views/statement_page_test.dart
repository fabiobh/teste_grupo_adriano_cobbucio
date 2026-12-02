import 'package:extrato_financeiro/app/app.dart';
import 'package:extrato_financeiro/app/app_routes.dart';
import 'package:extrato_financeiro/core/error/failure.dart';
import 'package:extrato_financeiro/core/result/result.dart';
import 'package:extrato_financeiro/data/dtos/coin_market_dto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../helpers/test_fakes.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  group('StatementPage Widget Tests', () {
    testWidgets(
      'renders grouped transactions, supports search, and shows empty state',
      (tester) async {
        final deps = buildTestDependencies();

        await tester.pumpWidget(ExtratoFinanceiroApp(dependencies: deps));
        await tester.pumpAndSettle();

        final statementBtn = find.byKey(
          const Key('view_full_statement_button'),
        );
        await tester.scrollUntilVisible(
          statementBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(statementBtn);
        await tester.pumpAndSettle();

        expect(find.text('Extrato Financeiro'), findsOneWidget);
        expect(find.byKey(const Key('statement_list_view')), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('statement_search_field')),
          'zzzz-nonexistent',
        );
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        expect(find.text('Nenhuma transação encontrada'), findsOneWidget);

        await tester.tap(find.text('Limpar filtros'));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('statement_list_view')), findsOneWidget);
      },
    );

    testWidgets('renders error state when initial statement load fails', (
      tester,
    ) async {
      final deps = buildTestDependencies(
        remoteDataSource: FakeRemoteDataSource(
          customHandler: () async =>
              const Error<List<CoinMarketDto>>(ServerFailure(statusCode: 500)),
        ),
      );

      await tester.pumpWidget(ExtratoFinanceiroApp(dependencies: deps));
      await tester.pumpAndSettle();

      // Navigate directly via Navigator from error dashboard isn't possible, so push statement route:
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      // Ignore unawaited in test helper
      // ignore: unawaited_futures
      navigator.pushNamed(AppRoutes.statement);
      await tester.pumpAndSettle();

      expect(find.text('Não foi possível carregar'), findsOneWidget);
    });
  });
}
