import 'package:extrato_financeiro/core/error/failure.dart';
import 'package:extrato_financeiro/domain/entities/financial_snapshot.dart';
import 'package:extrato_financeiro/domain/entities/financial_summary.dart';
import 'package:extrato_financeiro/domain/entities/money.dart';
import 'package:extrato_financeiro/domain/entities/paginated_transactions.dart';
import 'package:extrato_financeiro/domain/entities/transaction.dart';
import 'package:extrato_financeiro/domain/entities/transaction_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Domain Entities Equality & CopyWith', () {
    final now = DateTime.utc(2026, 12, 2, 12);
    const meta1 = TransactionMetadata(
      assetId: 'bitcoin',
      assetSymbol: 'BTC',
      assetName: 'Bitcoin',
      category: 'Ativos',
      counterparty: 'Mesa',
      channel: 'PIX',
      referencePrice: Money(33000000),
      change24hBasisPoints: 100,
      marketCapRank: 1,
      source: 'CoinGecko',
    );
    const meta2 = TransactionMetadata(
      assetId: 'bitcoin',
      assetSymbol: 'BTC',
      assetName: 'Bitcoin',
      category: 'Ativos',
      counterparty: 'Mesa',
      channel: 'PIX',
      referencePrice: Money(33000000),
      change24hBasisPoints: 100,
      marketCapRank: 1,
      source: 'CoinGecko',
    );

    final tx1 = Transaction(
      id: 'TXN-1',
      description: 'Resgate BTC',
      amount: const Money(5000),
      type: TransactionType.credit,
      status: TransactionStatus.completed,
      occurredAtUtc: now,
      metadata: meta1,
    );
    final tx2 = Transaction(
      id: 'TXN-1',
      description: 'Resgate BTC',
      amount: const Money(5000),
      type: TransactionType.credit,
      status: TransactionStatus.completed,
      occurredAtUtc: now,
      metadata: meta2,
    );

    test(
      'Transaction and TransactionMetadata support value equality and hashCode',
      () {
        expect(meta1, meta2);
        expect(meta1.hashCode, meta2.hashCode);
        expect(tx1, tx2);
        expect(tx1.hashCode, tx2.hashCode);
        expect(TransactionType.credit.label, 'Entrada');
        expect(TransactionType.debit.label, 'Saída');
        expect(TransactionStatus.reversed.label, 'Estornada');
      },
    );

    test(
      'TransactionFilter handles copyWith, activeFilterCount, and sanitizeSearchQuery',
      () {
        const def = TransactionFilter();
        expect(def.isDefault, isTrue);
        expect(def.activeFilterCount, 0);

        final range = DateRangeLocal(
          startLocal: DateTime(2026, 12, 1),
          endLocal: DateTime(2026, 12, 2),
        );
        final rangeCopy = DateRangeLocal(
          startLocal: DateTime(2026, 12, 1),
          endLocal: DateTime(2026, 12, 2),
        );
        expect(range, rangeCopy);
        expect(range.hashCode, rangeCopy.hashCode);

        final modified = def.copyWith(
          type: () => TransactionType.debit,
          status: () => TransactionStatus.pending,
          period: PeriodPreset.custom,
          customRange: () => range,
          searchQuery: '  btc\n\t  ',
        );
        expect(modified.isDefault, isFalse);
        expect(modified.activeFilterCount, 4);
        expect(modified.searchQuery, 'btc');

        final longQuery = 'a' * 150;
        expect(TransactionFilter.sanitizeSearchQuery(longQuery).length, 100);
        expect(modified == modified.copyWith(), isTrue);
        expect(modified.hashCode, modified.copyWith().hashCode);
        expect(PeriodPreset.last90Days.label, '90 dias');
      },
    );

    test(
      'FinancialSnapshot, FinancialSummary, EvolutionPoint, and PaginatedTransactions equality',
      () {
        final snap1 = FinancialSnapshot(
          openingBalance: const Money(10000),
          transactions: <Transaction>[tx1],
          syncedAtUtc: now,
        );
        final snap2 = snap1.copyWith(
          isFromCache: true,
          staleReason: () => const NetworkFailure(),
        );
        expect(snap1 == snap1.copyWith(), isTrue);
        expect(snap1.hashCode, snap1.copyWith().hashCode);
        expect(snap2.isFromCache, isTrue);
        expect(snap2.staleReason, isA<NetworkFailure>());

        final pt1 = EvolutionPoint(
          label: '02/12',
          bucketDateLocal: DateTime(2026, 12, 2),
          credits: const Money(5000),
          debits: Money.zero,
        );
        final pt2 = EvolutionPoint(
          label: '02/12',
          bucketDateLocal: DateTime(2026, 12, 2),
          credits: const Money(5000),
          debits: Money.zero,
        );
        expect(pt1, pt2);
        expect(pt1.hashCode, pt2.hashCode);

        final sum1 = FinancialSummary(
          availableBalance: const Money(15000),
          periodCredits: const Money(5000),
          periodDebits: Money.zero,
          periodNet: const Money(5000),
          pendingCount: 0,
          evolution: <EvolutionPoint>[pt1],
          recentTransactions: <Transaction>[tx1],
        );
        final sum2 = FinancialSummary(
          availableBalance: const Money(15000),
          periodCredits: const Money(5000),
          periodDebits: Money.zero,
          periodNet: const Money(5000),
          pendingCount: 0,
          evolution: <EvolutionPoint>[pt2],
          recentTransactions: <Transaction>[tx2],
        );
        expect(sum1, sum2);
        expect(sum1.hashCode, sum2.hashCode);

        final page1 = PaginatedTransactions(
          items: <Transaction>[tx1],
          page: 1,
          pageSize: 15,
          totalCount: 1,
          hasMore: false,
          syncedAtUtc: now,
        );
        final page2 = PaginatedTransactions(
          items: <Transaction>[tx2],
          page: 1,
          pageSize: 15,
          totalCount: 1,
          hasMore: false,
          syncedAtUtc: now,
        );
        expect(page1, page2);
        expect(page1.hashCode, page2.hashCode);
      },
    );
  });
}
