import '../../core/result/result.dart';
import '../entities/financial_snapshot.dart';
import '../entities/financial_summary.dart';
import '../entities/transaction_filter.dart';
import '../repositories/financial_repository.dart';
import '../services/financial_calculator.dart';

class DashboardSnapshotResult {
  const DashboardSnapshotResult({
    required this.summary,
    required this.snapshot,
  });

  final FinancialSummary summary;
  final FinancialSnapshot snapshot;
}

class GetDashboardSummaryUseCase {
  const GetDashboardSummaryUseCase({
    required FinancialRepository financialRepository,
    required FinancialCalculator financialCalculator,
  }) : _repository = financialRepository,
       _calculator = financialCalculator;

  final FinancialRepository _repository;
  final FinancialCalculator _calculator;

  Future<Result<DashboardSnapshotResult>> call({
    required PeriodPreset period,
    DateRangeLocal? customRange,
    bool forceRefresh = false,
  }) async {
    final result = await _repository.getSnapshot(forceRefresh: forceRefresh);
    return result.fold(
      onSuccess: (snapshot) => Success(
        DashboardSnapshotResult(
          summary: computeFromSnapshot(
            snapshot: snapshot,
            period: period,
            customRange: customRange,
          ),
          snapshot: snapshot,
        ),
      ),
      onError: Error.new,
    );
  }

  FinancialSummary computeFromSnapshot({
    required FinancialSnapshot snapshot,
    required PeriodPreset period,
    DateRangeLocal? customRange,
  }) {
    return _calculator.buildDashboardSummary(
      snapshot: snapshot,
      period: period,
      customRange: customRange,
    );
  }
}
