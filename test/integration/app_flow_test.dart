import 'package:extrato_financeiro/app/app.dart';
import 'package:extrato_financeiro/presentation/shared/widgets/transaction_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../helpers/test_fakes.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  testWidgets(
    'Full app flow: Dashboard -> Hide balance -> Statement filter -> Detail copy -> Back preserves filter',
    (tester) async {
      String? copiedId;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              final args = call.arguments as Map<dynamic, dynamic>;
              copiedId = args['text'] as String?;
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      final deps = buildTestDependencies();
      await tester.pumpWidget(ExtratoFinanceiroApp(dependencies: deps));
      await tester.pumpAndSettle();

      // 1. Dashboard loads and toggles balance visibility
      expect(find.text('Saldo disponível'), findsOneWidget);
      await tester.tap(
        find.byKey(const Key('toggle_balance_visibility_button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('R\$\u00A0••••••'), findsOneWidget);

      // 2. Switch period on Dashboard
      await tester.tap(find.byKey(const Key('period_chip_last7Days')));
      await tester.pumpAndSettle();

      // 3. Navigate to Statement via named route
      final statementBtn = find.byKey(const Key('view_full_statement_button'));
      await tester.scrollUntilVisible(
        statementBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(statementBtn);
      await tester.pumpAndSettle();
      expect(find.text('Extrato Financeiro'), findsOneWidget);

      // 4. Filter by search query
      await tester.enterText(
        find.byKey(const Key('statement_search_field')),
        'Bitcoin',
      );
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(find.byType(TransactionTile), findsAtLeastNWidgets(1));

      // 5. Open Transaction Detail
      await tester.tap(find.byType(TransactionTile).first);
      await tester.pumpAndSettle();
      expect(find.text('Detalhes da Transação'), findsOneWidget);

      // 6. Copy transaction ID
      await tester.tap(find.byKey(const Key('copy_transaction_id_button')));
      await tester.pumpAndSettle();
      expect(copiedId, isNotNull);
      expect(copiedId, startsWith('TXN-'));

      // 7. Navigate back to Statement and verify search filter is preserved
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Extrato Financeiro'), findsOneWidget);
      expect(find.text('Bitcoin'), findsWidgets);
    },
  );
}
