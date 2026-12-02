import 'dart:async';

import 'package:extrato_financeiro/core/error/failure.dart';
import 'package:extrato_financeiro/core/result/result.dart';
import 'package:extrato_financeiro/domain/entities/financial_snapshot.dart';
import 'package:extrato_financeiro/domain/entities/money.dart';
import 'package:extrato_financeiro/domain/entities/transaction.dart';
import 'package:extrato_financeiro/domain/entities/transaction_filter.dart';
import 'package:extrato_financeiro/domain/repositories/financial_repository.dart';
import 'package:extrato_financeiro/domain/repositories/preferences_repository.dart';
import 'package:extrato_financeiro/domain/services/financial_calculator.dart';
import 'package:extrato_financeiro/domain/usecases/get_dashboard_summary_usecase.dart';
import 'package:extrato_financeiro/domain/usecases/toggle_balance_visibility_usecase.dart';
import 'package:extrato_financeiro/presentation/viewmodels/dashboard_viewmodel.dart';
import 'package:extrato_financeiro/presentation/viewmodels/view_status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockFinancialRepository extends Mock implements FinancialRepository {}

class _FakePreferencesRepository implements PreferencesRepository {
  bool hidden = false;
  String? themeName;

  @override
  Future<String?> getThemeModeName() async => themeName;

  @override
  Future<bool> isBalanceHidden() async => hidden;

  @override
  Future<void> setBalanceHidden(bool value) async {
    hidden = value;
  }

  @override
  Future<void> setThemeModeName(String modeName) async {
    themeName = modeName;
  }
}

void main() {
  group('DashboardViewModel', () {
    late _MockFinancialRepository repo;
    late _FakePreferencesRepository prefs;
    late StreamController<FinancialSnapshot> streamController;
    late DashboardViewModel vm;

    final fixedNow = DateTime.utc(2026, 12, 2, 15, 0);
    final sampleSnapshot = FinancialSnapshot(
      openingBalance: const Money(500000),
      transactions: <Transaction>[
        Transaction(
          id: 'TXN-1',
          description: 'Resgate BTC',
          amount: const Money(100000),
          type: TransactionType.credit,
          status: TransactionStatus.completed,
          occurredAtUtc: fixedNow,
          metadata: const TransactionMetadata(
            assetId: 'bitcoin',
            assetSymbol: 'BTC',
            assetName: 'Bitcoin',
            category: 'Ativos',
            counterparty: 'Mesa',
            channel: 'PIX',
            referencePrice: Money(30000000),
            change24hBasisPoints: 100,
            marketCapRank: 1,
            source: 'Mock',
          ),
        ),
      ],
      syncedAtUtc: fixedNow,
    );

    setUp(() {
      repo = _MockFinancialRepository();
      prefs = _FakePreferencesRepository();
      streamController = StreamController<FinancialSnapshot>.broadcast();
      when(
        () => repo.watchSnapshot(),
      ).thenAnswer((_) => streamController.stream);

      final calculator = FinancialCalculator(nowUtc: () => fixedNow);
      vm = DashboardViewModel(
        summaryUseCase: GetDashboardSummaryUseCase(
          financialRepository: repo,
          financialCalculator: calculator,
        ),
        visibilityUseCase: ToggleBalanceVisibilityUseCase(prefs),
        repository: repo,
      );
    });

    tearDown(() async {
      vm.dispose();
      await streamController.close();
    });

    test('load populates summary and persisted balance visibility', () async {
      prefs.hidden = true;
      when(
        () => repo.getSnapshot(forceRefresh: false),
      ).thenAnswer((_) async => Success(sampleSnapshot));

      await vm.load();

      expect(vm.state.status, ViewStatus.loaded);
      expect(vm.state.isBalanceHidden, isTrue);
      expect(vm.state.summary?.availableBalance, const Money(600000));
    });

    test(
      'toggleBalanceVisibility updates state and persists preference',
      () async {
        when(
          () => repo.getSnapshot(forceRefresh: false),
        ).thenAnswer((_) async => Success(sampleSnapshot));
        await vm.load();

        await vm.toggleBalanceVisibility();
        expect(vm.state.isBalanceHidden, isTrue);
        expect(prefs.hidden, isTrue);
      },
    );

    test('selectPeriod recomputes locally without extra API call', () async {
      when(
        () => repo.getSnapshot(forceRefresh: false),
      ).thenAnswer((_) async => Success(sampleSnapshot));
      await vm.load();

      vm.selectPeriod(PeriodPreset.last7Days);
      expect(vm.state.selectedPeriod, PeriodPreset.last7Days);
      verify(() => repo.getSnapshot(forceRefresh: false)).called(1);
    });

    test(
      'load emits offline status on NetworkFailure without prior data',
      () async {
        when(
          () => repo.getSnapshot(forceRefresh: false),
        ).thenAnswer((_) async => const Error(NetworkFailure()));

        await vm.load();

        expect(vm.state.status, ViewStatus.offline);
        expect(vm.state.failure, isA<NetworkFailure>());
      },
    );
  });
}
