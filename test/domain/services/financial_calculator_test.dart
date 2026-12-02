import 'package:extrato_financeiro/domain/entities/financial_snapshot.dart';
import 'package:extrato_financeiro/domain/entities/money.dart';
import 'package:extrato_financeiro/domain/entities/transaction.dart';
import 'package:extrato_financeiro/domain/entities/transaction_filter.dart';
import 'package:extrato_financeiro/domain/services/financial_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

Transaction _tx({
  required String id,
  required int cents,
  required TransactionType type,
  required TransactionStatus status,
  required DateTime occurredAtUtc,
  String description = 'Movimentação',
}) {
  return Transaction(
    id: id,
    description: description,
    amount: Money(cents),
    type: type,
    status: status,
    occurredAtUtc: occurredAtUtc,
    metadata: const TransactionMetadata(
      assetId: 'bitcoin',
      assetSymbol: 'BTC',
      assetName: 'Bitcoin',
      category: 'Ativos Digitais',
      counterparty: 'Mesa BTC',
      channel: 'PIX',
      referencePrice: Money(30000000),
      change24hBasisPoints: 100,
      marketCapRank: 1,
      source: 'Test',
    ),
  );
}

void main() {
  group('FinancialCalculator', () {
    // Fixed UTC-3 timezone simulation and fixed clock 2026-12-02T15:00:00Z (12:00 local)
    DateTime toMinus3(DateTime utc) =>
        utc.toUtc().subtract(const Duration(hours: 3));
    DateTime fixedNow() => DateTime.utc(2026, 12, 2, 15, 0);

    final calculator = FinancialCalculator(toLocal: toMinus3, nowUtc: fixedNow);

    test(
      'calculateAvailableBalance only includes completed transactions and handles zero',
      () {
        final balance = calculator.calculateAvailableBalance(
          openingBalance: const Money(100000),
          transactions: <Transaction>[
            _tx(
              id: '1',
              cents: 50000,
              type: TransactionType.credit,
              status: TransactionStatus.completed,
              occurredAtUtc: fixedNow(),
            ),
            _tx(
              id: '2',
              cents: 20000,
              type: TransactionType.debit,
              status: TransactionStatus.completed,
              occurredAtUtc: fixedNow(),
            ),
            _tx(
              id: '3',
              cents: 99999,
              type: TransactionType.debit,
              status: TransactionStatus.pending,
              occurredAtUtc: fixedNow(),
            ),
            _tx(
              id: '4',
              cents: 88888,
              type: TransactionType.credit,
              status: TransactionStatus.failed,
              occurredAtUtc: fixedNow(),
            ),
            _tx(
              id: '5',
              cents: 77777,
              type: TransactionType.debit,
              status: TransactionStatus.reversed,
              occurredAtUtc: fixedNow(),
            ),
            _tx(
              id: '6',
              cents: 0,
              type: TransactionType.credit,
              status: TransactionStatus.completed,
              occurredAtUtc: fixedNow(),
            ),
          ],
        );

        expect(balance, const Money(130000));
      },
    );

    test('handles UTC midnight rollover into previous local calendar day', () {
      // 2026-12-02 01:30 UTC is 2026-12-01 22:30 in UTC-3!
      final rolloverTx = _tx(
        id: 'rollover',
        cents: 5000,
        type: TransactionType.credit,
        status: TransactionStatus.completed,
        occurredAtUtc: DateTime.utc(2026, 12, 2, 1, 30),
      );
      // 2026-12-02 04:00 UTC is 2026-12-02 01:00 in UTC-3!
      final todayTx = _tx(
        id: 'today',
        cents: 3000,
        type: TransactionType.debit,
        status: TransactionStatus.completed,
        occurredAtUtc: DateTime.utc(2026, 12, 2, 4, 0),
      );

      final grouped = calculator.groupByLocalDate(<Transaction>[
        todayTx,
        rolloverTx,
      ]);
      expect(grouped.keys.toList(), <DateTime>[
        DateTime(2026, 12, 2),
        DateTime(2026, 12, 1),
      ]);

      final filteredOnlyDec1 = calculator.filterTransactions(
        transactions: <Transaction>[todayTx, rolloverTx],
        filter: TransactionFilter(
          period: PeriodPreset.custom,
          customRange: DateRangeLocal(
            startLocal: DateTime(2026, 12, 1),
            endLocal: DateTime(2026, 12, 1),
          ),
        ),
      );
      expect(filteredOnlyDec1.map((t) => t.id), <String>['rollover']);
    });

    test(
      'filters by combined type, status, period, and sanitized search query',
      () {
        final txs = <Transaction>[
          _tx(
            id: '1',
            cents: 1000,
            type: TransactionType.credit,
            status: TransactionStatus.completed,
            occurredAtUtc: DateTime.utc(2026, 12, 1, 12),
            description: 'Resgate Bitcoin',
          ),
          _tx(
            id: '2',
            cents: 2000,
            type: TransactionType.debit,
            status: TransactionStatus.completed,
            occurredAtUtc: DateTime.utc(2026, 12, 1, 12),
            description: 'Aplicação Bitcoin',
          ),
          _tx(
            id: '3',
            cents: 3000,
            type: TransactionType.credit,
            status: TransactionStatus.pending,
            occurredAtUtc: DateTime.utc(2026, 12, 1, 12),
            description: 'Resgate Bitcoin Pendente',
          ),
        ];

        final filtered = calculator.filterTransactions(
          transactions: txs,
          filter: const TransactionFilter(
            type: TransactionType.credit,
            status: TransactionStatus.completed,
            period: PeriodPreset.last7Days,
            searchQuery: 'bitcoin',
          ),
        );

        expect(filtered.map((t) => t.id), <String>['1']);
      },
    );

    test(
      'handles large volume (10,000 transactions) accurately without overflow',
      () {
        final txs = List<Transaction>.generate(
          10000,
          (i) => _tx(
            id: 'tx-$i',
            cents: 100000, // R$ 1.000,00 each
            type: i.isEven ? TransactionType.credit : TransactionType.debit,
            status: TransactionStatus.completed,
            occurredAtUtc: fixedNow().subtract(Duration(minutes: i)),
          ),
        );

        final balance = calculator.calculateAvailableBalance(
          openingBalance: const Money(500000),
          transactions: txs,
        );
        expect(balance, const Money(500000));
      },
    );

    test(
      'buildDashboardSummary computes totals, evolution buckets, and recent list',
      () {
        final snapshot = FinancialSnapshot(
          openingBalance: const Money(100000),
          transactions: <Transaction>[
            _tx(
              id: '1',
              cents: 25000,
              type: TransactionType.credit,
              status: TransactionStatus.completed,
              occurredAtUtc: DateTime.utc(2026, 12, 2, 10),
            ),
            _tx(
              id: '2',
              cents: 10000,
              type: TransactionType.debit,
              status: TransactionStatus.completed,
              occurredAtUtc: DateTime.utc(2026, 12, 1, 10),
            ),
            _tx(
              id: '3',
              cents: 50000,
              type: TransactionType.credit,
              status: TransactionStatus.completed,
              occurredAtUtc: DateTime.utc(2026, 10, 1, 10), // Outside 7d window
            ),
            _tx(
              id: '4',
              cents: 5000,
              type: TransactionType.debit,
              status: TransactionStatus.pending,
              occurredAtUtc: DateTime.utc(2026, 12, 2, 11),
            ),
          ],
          syncedAtUtc: fixedNow(),
        );

        final summary7d = calculator.buildDashboardSummary(
          snapshot: snapshot,
          period: PeriodPreset.last7Days,
        );

        // Available balance includes all completed transactions (single source of truth).
        expect(summary7d.availableBalance, const Money(165000));
        expect(summary7d.periodCredits, const Money(25000));
        expect(summary7d.periodDebits, const Money(10000));
        expect(summary7d.periodNet, const Money(15000));
        expect(summary7d.pendingCount, 1);
        expect(summary7d.evolution.length, 7);
        expect(summary7d.recentTransactions.length, 4);
      },
    );
  });
}
