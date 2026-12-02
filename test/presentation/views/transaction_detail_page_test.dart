import 'package:extrato_financeiro/app/theme/app_theme.dart';
import 'package:extrato_financeiro/presentation/views/transaction_detail/transaction_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../helpers/test_fakes.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  group('TransactionDetailPage Widget Tests', () {
    testWidgets('displays transaction metadata and copies ID to clipboard', (
      tester,
    ) async {
      String? clipboardText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              final args = call.arguments as Map<dynamic, dynamic>;
              clipboardText = args['text'] as String?;
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      final deps = buildTestDependencies();
      final detailVm = deps.createTransactionDetailViewModel();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: TransactionDetailPage(
            transactionId: 'TXN-BTC-0001',
            viewModel: detailVm,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('TXN-BTC-0001'), findsOneWidget);
      expect(find.text('Bitcoin (BTC)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('copy_transaction_id_button')));
      await tester.pumpAndSettle();

      expect(clipboardText, 'TXN-BTC-0001');
      expect(find.text('Identificador copiado'), findsOneWidget);
    });

    testWidgets('displays error state when transaction is not found', (
      tester,
    ) async {
      final deps = buildTestDependencies();
      final detailVm = deps.createTransactionDetailViewModel();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: TransactionDetailPage(
            transactionId: 'TXN-UNKNOWN',
            viewModel: detailVm,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Transação não encontrada.'), findsOneWidget);
    });
  });
}
