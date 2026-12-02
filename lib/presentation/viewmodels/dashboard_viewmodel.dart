import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/error/failure.dart';
import '../../domain/entities/financial_snapshot.dart';
import '../../domain/entities/financial_summary.dart';
import '../../domain/entities/transaction_filter.dart';
import '../../domain/repositories/financial_repository.dart';
import '../../domain/usecases/get_dashboard_summary_usecase.dart';
import '../../domain/usecases/toggle_balance_visibility_usecase.dart';
import 'view_status.dart';

@immutable
class DashboardState {
  const DashboardState({
    this.status = ViewStatus.initial,
    this.summary,
    this.selectedPeriod = PeriodPreset.last30Days,
    this.isBalanceHidden = false,
    this.isRefreshing = false,
    this.isFromCache = false,
    this.syncedAtUtc,
    this.staleReason,
    this.failure,
  });

  final ViewStatus status;
  final FinancialSummary? summary;
  final PeriodPreset selectedPeriod;
  final bool isBalanceHidden;
  final bool isRefreshing;
  final bool isFromCache;
  final DateTime? syncedAtUtc;
  final Failure? staleReason;
  final Failure? failure;

  DashboardState copyWith({
    ViewStatus? status,
    FinancialSummary? Function()? summary,
    PeriodPreset? selectedPeriod,
    bool? isBalanceHidden,
    bool? isRefreshing,
    bool? isFromCache,
    DateTime? Function()? syncedAtUtc,
    Failure? Function()? staleReason,
    Failure? Function()? failure,
  }) {
    return DashboardState(
      status: status ?? this.status,
      summary: summary != null ? summary() : this.summary,
      selectedPeriod: selectedPeriod ?? this.selectedPeriod,
      isBalanceHidden: isBalanceHidden ?? this.isBalanceHidden,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isFromCache: isFromCache ?? this.isFromCache,
      syncedAtUtc: syncedAtUtc != null ? syncedAtUtc() : this.syncedAtUtc,
      staleReason: staleReason != null ? staleReason() : this.staleReason,
      failure: failure != null ? failure() : this.failure,
    );
  }
}

class DashboardViewModel extends ChangeNotifier {
  DashboardViewModel({
    required GetDashboardSummaryUseCase summaryUseCase,
    required ToggleBalanceVisibilityUseCase visibilityUseCase,
    required FinancialRepository repository,
  }) : _getDashboardSummary = summaryUseCase,
       _toggleBalanceVisibility = visibilityUseCase,
       _financialRepository = repository {
    _snapshotSub = _financialRepository.watchSnapshot().listen(
      _onSnapshotUpdated,
    );
  }

  final GetDashboardSummaryUseCase _getDashboardSummary;
  final ToggleBalanceVisibilityUseCase _toggleBalanceVisibility;
  final FinancialRepository _financialRepository;

  StreamSubscription<FinancialSnapshot>? _snapshotSub;
  FinancialSnapshot? _lastSnapshot;
  DashboardState _state = const DashboardState();
  DashboardState get state => _state;

  Future<void> load() async {
    final hidden = await _toggleBalanceVisibility.isHidden();
    _state = _state.copyWith(
      status: _state.summary == null ? ViewStatus.loading : _state.status,
      isBalanceHidden: hidden,
      failure: () => null,
    );
    notifyListeners();

    await _fetchSummary(forceRefresh: false);
  }

  Future<void> refresh() async {
    _state = _state.copyWith(isRefreshing: true, failure: () => null);
    notifyListeners();
    await _fetchSummary(forceRefresh: true);
  }

  void selectPeriod(PeriodPreset period) {
    if (period == _state.selectedPeriod || period == PeriodPreset.custom) {
      return;
    }
    _state = _state.copyWith(selectedPeriod: period);
    final snapshot = _lastSnapshot;
    if (snapshot != null) {
      final summary = _getDashboardSummary.computeFromSnapshot(
        snapshot: snapshot,
        period: period,
      );
      _state = _state.copyWith(summary: () => summary);
    }
    notifyListeners();
  }

  Future<void> toggleBalanceVisibility() async {
    final nextHidden = !_state.isBalanceHidden;
    _state = _state.copyWith(isBalanceHidden: nextHidden);
    notifyListeners();
    await _toggleBalanceVisibility.setHidden(nextHidden);
  }

  Future<void> _fetchSummary({required bool forceRefresh}) async {
    final result = await _getDashboardSummary(
      period: _state.selectedPeriod,
      forceRefresh: forceRefresh,
    );

    result.fold(
      onSuccess: (data) {
        _lastSnapshot = data.snapshot;
        _state = _state.copyWith(
          status: ViewStatus.loaded,
          summary: () => data.summary,
          isRefreshing: false,
          isFromCache: data.snapshot.isFromCache,
          syncedAtUtc: () => data.snapshot.syncedAtUtc,
          staleReason: () => data.snapshot.staleReason,
          failure: () => null,
        );
      },
      onError: (failure) {
        if (failure is CancelledFailure) {
          _state = _state.copyWith(isRefreshing: false);
          return;
        }
        if (_state.summary != null) {
          _state = _state.copyWith(
            isRefreshing: false,
            isFromCache: true,
            staleReason: () => failure,
          );
        } else {
          _state = _state.copyWith(
            status: failure is NetworkFailure
                ? ViewStatus.offline
                : ViewStatus.error,
            isRefreshing: false,
            failure: () => failure,
          );
        }
      },
    );
    notifyListeners();
  }

  void _onSnapshotUpdated(FinancialSnapshot snapshot) {
    _lastSnapshot = snapshot;
    final summary = _getDashboardSummary.computeFromSnapshot(
      snapshot: snapshot,
      period: _state.selectedPeriod,
    );
    _state = _state.copyWith(
      status: ViewStatus.loaded,
      summary: () => summary,
      isFromCache: snapshot.isFromCache,
      syncedAtUtc: () => snapshot.syncedAtUtc,
      staleReason: () => snapshot.staleReason,
      failure: () => null,
    );
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_snapshotSub?.cancel());
    super.dispose();
  }
}
