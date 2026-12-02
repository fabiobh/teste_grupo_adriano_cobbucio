import 'package:extrato_financeiro/core/formatting/brl_formatter.dart';
import 'package:extrato_financeiro/domain/entities/money.dart';
import 'package:extrato_financeiro/domain/entities/transaction_enums.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  group('BrlFormatter', () {
    test(
      'formats zero, positive, negative, and very large BRL values accurately',
      () {
        expect(BrlFormatter.formatCurrency(Money.zero), 'R\$\u00A00,00');
        expect(
          BrlFormatter.formatCurrency(const Money(123456)),
          'R\$\u00A01.234,56',
        );
        expect(
          BrlFormatter.formatCurrency(const Money(-9950)),
          '- R\$\u00A099,50',
        );
        expect(
          BrlFormatter.formatCurrency(
            const Money(123456),
            showPositiveSign: true,
          ),
          '+ R\$\u00A01.234,56',
        );
        // 900 trillion cents (9 trillion reais) without double precision drift:
        expect(
          BrlFormatter.formatCurrency(const Money(900000000000009)),
          'R\$\u00A09.000.000.000.000,09',
        );
      },
    );

    test('formats signed transaction amount based on type', () {
      expect(
        BrlFormatter.formatSignedTransactionAmount(
          const Money(5000),
          TransactionType.credit,
        ),
        '+ R\$\u00A050,00',
      );
      expect(
        BrlFormatter.formatSignedTransactionAmount(
          const Money(5000),
          TransactionType.debit,
        ),
        '- R\$\u00A050,00',
      );
    });

    test('formats UTC dates in injected local timezone and day headers', () {
      final utc = DateTime.utc(2026, 12, 2, 1, 30);
      // Simulate UTC-3: 2026-12-01 22:30
      DateTime toMinus3(DateTime d) => d.subtract(const Duration(hours: 3));

      expect(
        BrlFormatter.formatDateLocal(utc, toLocal: toMinus3),
        '01/12/2026',
      );
      expect(
        BrlFormatter.formatDateTimeLocal(utc, toLocal: toMinus3),
        '01/12/2026 às 22:30',
      );
      expect(BrlFormatter.formatUtcTimestamp(utc), '02/12/2026 01:30:00 UTC');

      final refNow = DateTime(2026, 12, 2, 15, 0);
      expect(
        BrlFormatter.formatDayHeader(
          DateTime(2026, 12, 2),
          referenceNowLocal: refNow,
        ),
        'Hoje',
      );
      expect(
        BrlFormatter.formatDayHeader(
          DateTime(2026, 12, 1),
          referenceNowLocal: refNow,
        ),
        'Ontem',
      );
      expect(
        BrlFormatter.formatDayHeader(
          DateTime(2026, 11, 20),
          referenceNowLocal: refNow,
        ),
        '20 de novembro de 2026',
      );
    });

    test('formats basis points percentage in pt-BR', () {
      expect(BrlFormatter.formatBasisPointsPercent(250), '+2,50%');
      expect(BrlFormatter.formatBasisPointsPercent(-237), '-2,37%');
      expect(BrlFormatter.formatBasisPointsPercent(0), '0,00%');
    });
  });
}
