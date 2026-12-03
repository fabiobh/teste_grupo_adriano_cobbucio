import 'dart:async';

import 'package:extrato_financeiro/core/error/failure.dart';
import 'package:extrato_financeiro/core/result/result.dart';
import 'package:extrato_financeiro/domain/entities/financial_snapshot.dart';
import 'package:extrato_financeiro/domain/entities/money.dart';
import 'package:extrato_financeiro/domain/entities/paginated_transactions.dart';
import 'package:extrato_financeiro/domain/entities/transaction.dart';
import 'package:extrato_financeiro/domain/entities/transaction_filter.dart';
import 'package:extrato_financeiro/domain/repositories/financial_repository.dart';
import 'package:extrato_financeiro/domain/services/financial_calculator.dart';
import 'package:extrato_financeiro/domain/usecases/get_statement_page_usecase.dart';
import 'package:extrato_financeiro/presentation/viewmodels/statement_viewmodel.dart';
import 'package:extrato_financeiro/presentation/viewmodels/view_status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockFinancialRepository extends Mock implements FinancialRepository {}

Transaction _makeTx(String id, DateTime utc) => Transaction(
  id: id,
  description: 'Transação $id',
  amount: const Money(5000),
  type: TransactionType.credit,
  status: TransactionStatus.completed,
  occurredAtUtc: utc,
  metadata: const TransactionMetadata(
    assetId: 'btc',
    assetSymbol: 'BTC',
    assetName: 'Bitcoin',
    category: 'Ativos',
    counterparty: 'Mesa',
    channel: 'PIX',
    referencePrice: Money(30000000),
    change24hBasisPoints: 10,
    marketCapRank: 1,
    source: 'Test',
  ),
);

void main() {
  setUpAll(() {
    registerFallbackValue(const TransactionFilter());
  });

  group('StatementViewModel', () {
    late _MockFinancialRepository repo;
    late StreamController<FinancialSnapshot> streamController;
    late StatementViewModel vm;

    final fixedNow = DateTime.utc(2026, 12, 2, 12, 0);

    setUp(() {
      repo = _MockFinancialRepository();
      streamController = StreamController<FinancialSnapshot>.broadcast();
      when(
        () => repo.watchSnapshot(),
      ).thenAnswer((_) => streamController.stream);

      vm = StatementViewModel(
        statementUseCase: GetStatementPageUseCase(repo),
        financialCalculator: FinancialCalculator(nowUtc: () => fixedNow),
        repository: repo,
        pageSize: 2,
        debounceDuration: const Duration(milliseconds: 20),
      );
    });

    tearDown(() async {
      vm.dispose();
      await streamController.close();
    });

    test('loadInitial groups items by date and loadNextPage appends', () async {
      when(
        () => repo.getStatementPage(
          filter: any(named: 'filter'),
          page: 1,
          pageSize: 2,
          forceRefresh: false,
        ),
      ).thenAnswer(
        (_) async => Success(
          PaginatedTransactions(
            items: <Transaction>[
              _makeTx('1', fixedNow),
              _makeTx('2', fixedNow),
            ],
            page: 1,
            pageSize: 2,
            totalCount: 3,
            hasMore: true,
            syncedAtUtc: fixedNow,
          ),
        ),
      );
      when(
        () => repo.getStatementPage(
          filter: any(named: 'filter'),
          page: 2,
          pageSize: 2,
          forceRefresh: false,
        ),
      ).thenAnswer(
        (_) async => Success(
          PaginatedTransactions(
            items: <Transaction>[_makeTx('3', fixedNow)],
            page: 2,
            pageSize: 2,
            totalCount: 3,
            hasMore: false,
            syncedAtUtc: fixedNow,
          ),
        ),
      );

      await vm.loadInitial();
      expect(vm.state.status, ViewStatus.loaded);
      expect(vm.state.transactions.length, 2);
      expect(vm.state.hasMore, isTrue);

      await vm.loadNextPage();
      expect(vm.state.transactions.length, 3);
      expect(vm.state.hasMore, isFalse);
      // 1 date header + 3 transaction rows
      expect(vm.state.groupedItems.length, 4);
    });

    test(
      'onSearchChanged debounces rapid typing into a single query',
      () async {
        when(
          () => repo.getStatementPage(
            filter: any(named: 'filter'),
            page: 1,
            pageSize: 2,
            forceRefresh: false,
          ),
        ).thenAnswer(
          (_) async => Success(
            PaginatedTransactions(
              items: const <Transaction>[],
              page: 1,
              pageSize: 2,
              totalCount: 0,
              hasMore: false,
              syncedAtUtc: fixedNow,
            ),
          ),
        );

        vm.onSearchChanged('b');
        vm.onSearchChanged('bi');
        vm.onSearchChanged('bit');

        await Future<void>.delayed(const Duration(milliseconds: 60));

        expect(vm.state.status, ViewStatus.empty);
        expect(vm.state.filter.searchQuery, 'bit');
        verify(
          () => repo.getStatementPage(
            filter: const TransactionFilter(searchQuery: 'bit'),
            page: 1,
            pageSize: 2,
            forceRefresh: false,
          ),
        ).called(1);
      },
    );

    test(
      'saveScrollOffset preserves offset and error sets error status',
      () async {
        vm.saveScrollOffset(320.5);
        expect(vm.state.savedScrollOffset, 320.5);

        when(
          () => repo.getStatementPage(
            filter: any(named: 'filter'),
            page: 1,
            pageSize: 2,
            forceRefresh: false,
          ),
        ).thenAnswer((_) async => const Error(ServerFailure(statusCode: 500)));

        await vm.loadInitial();
        expect(vm.state.status, ViewStatus.error);
      },
    );

    test(
      'in-flight search completing during debounce window is discarded',
      () async {
        final slowCompleter = Completer<Result<PaginatedTransactions>>();
        when(
          () => repo.getStatementPage(
            filter: const TransactionFilter(searchQuery: 'pix'),
            page: 1,
            pageSize: 2,
            forceRefresh: false,
          ),
        ).thenAnswer((_) => slowCompleter.future);

        when(
          () => repo.getStatementPage(
            filter: const TransactionFilter(searchQuery: 'ted'),
            page: 1,
            pageSize: 2,
            forceRefresh: false,
          ),
        ).thenAnswer(
          (_) async => Success(
            PaginatedTransactions(
              items: <Transaction>[_makeTx('ted-1', fixedNow)],
              page: 1,
              pageSize: 2,
              totalCount: 1,
              hasMore: false,
              syncedAtUtc: fixedNow,
            ),
          ),
        );

        // Start "pix" search and wait for debounce to fire it.
        vm.onSearchChanged('pix');
        await Future<void>.delayed(const Duration(milliseconds: 30));

        // While "pix" is still in flight, user changes query to "ted".
        vm.onSearchChanged('ted');

        // "pix" completes during the debounce window and must be ignored.
        slowCompleter.complete(
          Success(
            PaginatedTransactions(
              items: <Transaction>[_makeTx('pix-1', fixedNow)],
              page: 1,
              pageSize: 2,
              totalCount: 1,
              hasMore: false,
              syncedAtUtc: fixedNow,
            ),
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(vm.state.transactions, isEmpty);

        // Wait for "ted" debounce to execute and populate.
        await Future<void>.delayed(const Duration(milliseconds: 40));
        expect(vm.state.transactions.map((t) => t.id), <String>['ted-1']);
      },
    );
  });
}
