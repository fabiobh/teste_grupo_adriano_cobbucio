import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/error/failure.dart';
import '../../domain/entities/financial_snapshot.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/transaction_filter.dart';
import '../../domain/repositories/financial_repository.dart';
import '../../domain/services/financial_calculator.dart';
import '../../domain/usecases/get_statement_page_usecase.dart';
import 'view_status.dart';

/// Flattened list item for performant `ListView.builder` rendering with date headers.
@immutable
sealed class StatementListItem {
  const StatementListItem();
}

final class StatementDateHeaderItem extends StatementListItem {
  const StatementDateHeaderItem(this.localDate);

  final DateTime localDate;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StatementDateHeaderItem && other.localDate == localDate;

  @override
  int get hashCode => localDate.hashCode;
}

final class StatementTransactionItem extends StatementListItem {
  const StatementTransactionItem(this.transaction);

  final Transaction transaction;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StatementTransactionItem && other.transaction == transaction;

  @override
  int get hashCode => transaction.hashCode;
}

@immutable
class StatementState {
  StatementState({
    this.status = ViewStatus.initial,
    List<Transaction> transactions = const <Transaction>[],
    List<StatementListItem> groupedItems = const <StatementListItem>[],
    this.filter = const TransactionFilter(),
    this.page = 1,
    this.totalCount = 0,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.isRefreshing = false,
    this.isFromCache = false,
    this.syncedAtUtc,
    this.staleReason,
    this.failure,
    this.savedScrollOffset = 0,
  }) : transactions = List<Transaction>.unmodifiable(transactions),
       groupedItems = List<StatementListItem>.unmodifiable(groupedItems);

  final ViewStatus status;
  final List<Transaction> transactions;
  final List<StatementListItem> groupedItems;
  final TransactionFilter filter;
  final int page;
  final int totalCount;
  final bool hasMore;
  final bool isLoadingMore;
  final bool isRefreshing;
  final bool isFromCache;
  final DateTime? syncedAtUtc;
  final Failure? staleReason;
  final Failure? failure;
  final double savedScrollOffset;

  StatementState copyWith({
    ViewStatus? status,
    List<Transaction>? transactions,
    List<StatementListItem>? groupedItems,
    TransactionFilter? filter,
    int? page,
    int? totalCount,
    bool? hasMore,
    bool? isLoadingMore,
    bool? isRefreshing,
    bool? isFromCache,
    DateTime? Function()? syncedAtUtc,
    Failure? Function()? staleReason,
    Failure? Function()? failure,
    double? savedScrollOffset,
  }) {
    return StatementState(
      status: status ?? this.status,
      transactions: transactions ?? this.transactions,
      groupedItems: groupedItems ?? this.groupedItems,
      filter: filter ?? this.filter,
      page: page ?? this.page,
      totalCount: totalCount ?? this.totalCount,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isFromCache: isFromCache ?? this.isFromCache,
      syncedAtUtc: syncedAtUtc != null ? syncedAtUtc() : this.syncedAtUtc,
      staleReason: staleReason != null ? staleReason() : this.staleReason,
      failure: failure != null ? failure() : this.failure,
      savedScrollOffset: savedScrollOffset ?? this.savedScrollOffset,
    );
  }
}

class StatementViewModel extends ChangeNotifier {
  StatementViewModel({
    required GetStatementPageUseCase statementUseCase,
    required FinancialCalculator financialCalculator,
    required FinancialRepository repository,
    this.pageSize = 15,
    this.debounceDuration = const Duration(milliseconds: 350),
  }) : _getStatementPage = statementUseCase,
       _calculator = financialCalculator,
       _financialRepository = repository {
    _snapshotSub = _financialRepository.watchSnapshot().listen(
      _onSnapshotUpdated,
    );
  }

  final GetStatementPageUseCase _getStatementPage;
  final FinancialCalculator _calculator;
  final FinancialRepository _financialRepository;
  final int pageSize;
  final Duration debounceDuration;

  StreamSubscription<FinancialSnapshot>? _snapshotSub;
  Timer? _searchDebounce;
  int _requestSeq = 0;

  StatementState _state = StatementState();
  StatementState get state => _state;

  Future<void> loadInitial() async {
    if (_state.status == ViewStatus.loaded ||
        _state.status == ViewStatus.empty) {
      return;
    }
    await _loadPage(page: 1, resetList: true, forceRefresh: false);
  }

  Future<void> refresh() async {
    _state = _state.copyWith(isRefreshing: true, failure: () => null);
    notifyListeners();
    await _loadPage(page: 1, resetList: true, forceRefresh: true);
  }

  Future<void> loadNextPage() async {
    if (_state.isLoadingMore ||
        !_state.hasMore ||
        _state.status == ViewStatus.loading) {
      return;
    }
    _state = _state.copyWith(isLoadingMore: true);
    notifyListeners();
    await _loadPage(
      page: _state.page + 1,
      resetList: false,
      forceRefresh: false,
    );
  }

  void saveScrollOffset(double offset) {
    _state = _state.copyWith(savedScrollOffset: offset < 0 ? 0 : offset);
  }

  Future<void> setTypeFilter(TransactionType? type) async {
    final nextFilter = _state.filter.copyWith(type: () => type);
    await _applyFilter(nextFilter);
  }

  Future<void> setStatusFilter(TransactionStatus? status) async {
    final nextFilter = _state.filter.copyWith(status: () => status);
    await _applyFilter(nextFilter);
  }

  Future<void> setPeriodPreset(PeriodPreset period) async {
    final nextFilter = _state.filter.copyWith(
      period: period,
      customRange: period == PeriodPreset.custom ? null : () => null,
    );
    await _applyFilter(nextFilter);
  }

  Future<void> setCustomDateRange(DateRangeLocal range) async {
    final nextFilter = _state.filter.copyWith(
      period: PeriodPreset.custom,
      customRange: () => range,
    );
    await _applyFilter(nextFilter);
  }

  void onSearchChanged(String rawQuery) {
    final sanitized = TransactionFilter.sanitizeSearchQuery(rawQuery);
    if (sanitized == _state.filter.searchQuery) {
      return;
    }
    // Invalidate any in-flight search immediately so stale results cannot land during debounce.
    ++_requestSeq;
    _state = _state.copyWith(
      filter: _state.filter.copyWith(searchQuery: sanitized),
      savedScrollOffset: 0,
    );
    notifyListeners();

    _searchDebounce?.cancel();
    _searchDebounce = Timer(debounceDuration, () {
      unawaited(_loadPage(page: 1, resetList: true, forceRefresh: false));
    });
  }

  Future<void> clearFilters() async {
    _searchDebounce?.cancel();
    await _applyFilter(const TransactionFilter());
  }

  Future<void> _applyFilter(TransactionFilter nextFilter) async {
    if (nextFilter == _state.filter) {
      return;
    }
    _state = _state.copyWith(filter: nextFilter, savedScrollOffset: 0);
    notifyListeners();
    await _loadPage(page: 1, resetList: true, forceRefresh: false);
  }

  Future<void> _loadPage({
    required int page,
    required bool resetList,
    required bool forceRefresh,
  }) async {
    final seq = ++_requestSeq;
    final filter = _state.filter;
    if (resetList && !_state.isRefreshing && _state.transactions.isEmpty) {
      _state = _state.copyWith(status: ViewStatus.loading, failure: () => null);
      notifyListeners();
    }

    final result = await _getStatementPage(
      filter: filter,
      page: page,
      pageSize: pageSize,
      forceRefresh: forceRefresh,
    );

    if (seq != _requestSeq) {
      return;
    }

    result.fold(
      onSuccess: (paginated) {
        final merged = resetList
            ? paginated.items
            : <Transaction>[..._state.transactions, ...paginated.items];
        final grouped = _buildGroupedItems(merged);
        _state = _state.copyWith(
          status: merged.isEmpty ? ViewStatus.empty : ViewStatus.loaded,
          transactions: merged,
          groupedItems: grouped,
          page: paginated.page,
          totalCount: paginated.totalCount,
          hasMore: paginated.hasMore,
          isLoadingMore: false,
          isRefreshing: false,
          isFromCache: paginated.isFromCache,
          syncedAtUtc: () => paginated.syncedAtUtc,
          staleReason: () => paginated.staleReason,
          failure: () => null,
        );
      },
      onError: (failure) {
        if (failure is CancelledFailure) {
          _state = _state.copyWith(isLoadingMore: false, isRefreshing: false);
          return;
        }
        _state = _state.copyWith(
          status: _state.transactions.isEmpty
              ? (failure is NetworkFailure
                    ? ViewStatus.offline
                    : ViewStatus.error)
              : _state.status,
          isLoadingMore: false,
          isRefreshing: false,
          failure: () => failure,
        );
      },
    );
    notifyListeners();
  }

  List<StatementListItem> _buildGroupedItems(List<Transaction> transactions) {
    final grouped = _calculator.groupByLocalDate(transactions);
    final items = <StatementListItem>[];
    for (final entry in grouped.entries) {
      items.add(StatementDateHeaderItem(entry.key));
      for (final tx in entry.value) {
        items.add(StatementTransactionItem(tx));
      }
    }
    return items;
  }

  void _onSnapshotUpdated(FinancialSnapshot _) {
    // Re-slice current filter when the single source of truth updates externally.
    if (_state.status != ViewStatus.initial) {
      unawaited(_loadPage(page: 1, resetList: true, forceRefresh: false));
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    unawaited(_snapshotSub?.cancel());
    super.dispose();
  }
}
