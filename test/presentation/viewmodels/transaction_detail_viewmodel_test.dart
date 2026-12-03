import 'dart:async';

import 'package:extrato_financeiro/core/error/failure.dart';
import 'package:extrato_financeiro/core/result/result.dart';
import 'package:extrato_financeiro/domain/entities/money.dart';
import 'package:extrato_financeiro/domain/entities/transaction.dart';
import 'package:extrato_financeiro/domain/repositories/financial_repository.dart';
import 'package:extrato_financeiro/domain/usecases/get_transaction_detail_usecase.dart';
import 'package:extrato_financeiro/presentation/viewmodels/transaction_detail_viewmodel.dart';
import 'package:extrato_financeiro/presentation/viewmodels/view_status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockFinancialRepository extends Mock implements FinancialRepository {}

void main() {
  group('TransactionDetailViewModel', () {
    late _MockFinancialRepository repo;
    late TransactionDetailViewModel vm;

    setUp(() {
      repo = _MockFinancialRepository();
      vm = TransactionDetailViewModel(GetTransactionDetailUseCase(repo));
    });

    tearDown(() => vm.dispose());

    test('load succeeds when repository returns transaction', () async {
      final tx = Transaction(
        id: 'TXN-BTC-0001',
        description: 'Aplicação Bitcoin (BTC)',
        amount: const Money(50000),
        type: TransactionType.debit,
        status: TransactionStatus.completed,
        occurredAtUtc: DateTime.utc(2026, 12, 2, 12),
        metadata: const TransactionMetadata(
          assetId: 'bitcoin',
          assetSymbol: 'BTC',
          assetName: 'Bitcoin',
          category: 'Ativos Digitais',
          counterparty: 'Custódia BTC',
          channel: 'PIX',
          referencePrice: Money(33124100),
          change24hBasisPoints: -237,
          marketCapRank: 1,
          source: 'Mock',
        ),
      );

      when(
        () => repo.getTransactionById('TXN-BTC-0001'),
      ).thenAnswer((_) async => Success(tx));

      await vm.load('TXN-BTC-0001');
      expect(vm.state.status, ViewStatus.loaded);
      expect(vm.state.transaction, tx);
    });

    test('load returns ValidationFailure when id is empty', () async {
      await vm.load('   ');
      expect(vm.state.status, ViewStatus.error);
      expect(vm.state.failure, isA<ValidationFailure>());
    });

    test(
      'disposing while load is in flight does not throw on completion',
      () async {
        final completer = Completer<Result<Transaction>>();
        when(
          () => repo.getTransactionById('TXN-SLOW'),
        ).thenAnswer((_) => completer.future);

        final localVm = TransactionDetailViewModel(
          GetTransactionDetailUseCase(repo),
        );
        final future = localVm.load('TXN-SLOW');
        localVm.dispose();

        completer.complete(const Error(NotFoundFailure()));
        await expectLater(future, completes);
      },
    );
  });
}
