import 'package:extrato_financeiro/app/app.dart';
import 'package:extrato_financeiro/app/theme/app_theme.dart';
import 'package:extrato_financeiro/domain/entities/money.dart';
import 'package:extrato_financeiro/domain/entities/transaction.dart';
import 'package:extrato_financeiro/presentation/shared/widgets/transaction_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../helpers/test_fakes.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  group('Accessibility & Theme Tests', () {
    testWidgets(
      'DashboardPage renders cleanly in dark mode and 2.0x text scale without overflow',
      (tester) async {
        final deps = buildTestDependencies();
        await deps.themeViewModel.toggleTheme();

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
            child: ExtratoFinanceiroApp(dependencies: deps),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('demo_data_notice')), findsOneWidget);
        expect(
          find.text('Dados de demonstração derivados da CoinGecko (BRL)'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'TransactionTile differentiates credit and debit with non-color cues and semantics',
      (tester) async {
        final now = DateTime.utc(2026, 12, 2, 12);
        const meta = TransactionMetadata(
          assetId: 'bitcoin',
          assetSymbol: 'BTC',
          assetName: 'Bitcoin',
          category: 'Ativos',
          counterparty: 'Mesa',
          channel: 'PIX',
          referencePrice: Money(33000000),
          change24hBasisPoints: 100,
          marketCapRank: 1,
          source: 'Mock',
        );

        final creditTx = Transaction(
          id: 'TXN-1',
          description: 'Resgate BTC',
          amount: const Money(15000),
          type: TransactionType.credit,
          status: TransactionStatus.completed,
          occurredAtUtc: now,
          metadata: meta,
        );
        final debitTx = Transaction(
          id: 'TXN-2',
          description: 'Aplicação BTC',
          amount: const Money(25000),
          type: TransactionType.debit,
          status: TransactionStatus.pending,
          occurredAtUtc: now,
          metadata: meta,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: ListView(
                children: <Widget>[
                  TransactionTile(transaction: creditTx, onTap: () {}),
                  TransactionTile(transaction: debitTx, onTap: () {}),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.south_west_rounded), findsOneWidget);
        expect(find.byIcon(Icons.north_east_rounded), findsOneWidget);
        expect(find.text('+ R\$\u00A0150,00'), findsOneWidget);
        expect(find.text('- R\$\u00A0250,00'), findsOneWidget);
        expect(find.text('Concluída'), findsOneWidget);
        expect(find.text('Pendente'), findsOneWidget);
        expect(
          find.bySemanticsLabel(RegExp('Entrada: Resgate BTC')),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(RegExp('Saída: Aplicação BTC')),
          findsOneWidget,
        );
      },
    );
  });
}
