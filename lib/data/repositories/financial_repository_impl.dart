import 'dart:async';

import 'package:dio/dio.dart';

import '../../core/error/failure.dart';
import '../../core/network/network_info.dart';
import '../../core/result/result.dart';
import '../../domain/entities/financial_snapshot.dart';
import '../../domain/entities/money.dart';
import '../../domain/entities/paginated_transactions.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/transaction_filter.dart';
import '../../domain/repositories/financial_repository.dart';
import '../../domain/services/financial_calculator.dart';
import '../datasources/local/secure_storage_datasource.dart';
import '../datasources/remote/coin_gecko_remote_datasource.dart';
import '../mappers/coin_gecko_transaction_mapper.dart';

/// Single source of truth for financial data, handling in-flight deduplication,
/// request cancellation, TTL caching, and offline/429 fallback.
class FinancialRepositoryImpl implements FinancialRepository {
  FinancialRepositoryImpl({
    required CoinGeckoRemoteDataSource remote,
    required SecureStorageDataSource local,
    required NetworkInfo connectivity,
    required CoinGeckoTransactionMapper transactionMapper,
    required FinancialCalculator financialCalculator,
    Money initialBalance = const Money(5000000),
    Duration ttl = const Duration(minutes: 5),
    DateTime Function()? nowUtc,
  }) : _remoteDataSource = remote,
       _localDataSource = local,
       _networkInfo = connectivity,
       _mapper = transactionMapper,
       _calculator = financialCalculator,
       _openingBalance = initialBalance,
       _cacheTtl = ttl,
       _nowUtc = nowUtc ?? _defaultNowUtc;

  final CoinGeckoRemoteDataSource _remoteDataSource;
  final SecureStorageDataSource _localDataSource;
  final NetworkInfo _networkInfo;
  final CoinGeckoTransactionMapper _mapper;
  final FinancialCalculator _calculator;
  final Money _openingBalance;
  final Duration _cacheTtl;
  final DateTime Function() _nowUtc;

  static DateTime _defaultNowUtc() => DateTime.now().toUtc();

  FinancialSnapshot? _currentSnapshot;
  Future<Result<FinancialSnapshot>>? _inFlightFetch;
  CancelToken? _activeCancelToken;
  int _fetchSeq = 0;
  final StreamController<FinancialSnapshot> _snapshotController =
      StreamController<FinancialSnapshot>.broadcast();

  @override
  Stream<FinancialSnapshot> watchSnapshot() => _snapshotController.stream;

  @override
  void cancelPendingRequests() {
    if (_activeCancelToken != null && !(_activeCancelToken!.isCancelled)) {
      _activeCancelToken!.cancel('Superseded by newer request');
    }
    _activeCancelToken = null;
  }

  @override
  Future<Result<FinancialSnapshot>> getSnapshot({
    bool forceRefresh = false,
  }) async {
    final cachedInMemory = _currentSnapshot;
    if (!forceRefresh &&
        cachedInMemory != null &&
        !cachedInMemory.isFromCache) {
      final age = _nowUtc().difference(cachedInMemory.syncedAtUtc);
      if (age <= _cacheTtl) {
        return Success(cachedInMemory);
      }
    }

    // Deduplicate concurrent fetches unless forceRefresh explicitly cancels obsolete work.
    if (!forceRefresh && _inFlightFetch != null) {
      return _inFlightFetch!;
    }

    if (forceRefresh) {
      cancelPendingRequests();
    }

    final seq = ++_fetchSeq;
    final future = _fetchAndCacheSnapshot(seq);
    _inFlightFetch = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlightFetch, future)) {
        _inFlightFetch = null;
      }
    }
  }

  Future<Result<FinancialSnapshot>> _fetchAndCacheSnapshot(int seq) async {
    final connected = await _networkInfo.isConnected;
    if (seq != _fetchSeq) {
      return const Error(CancelledFailure());
    }
    if (!connected) {
      return _fallbackToCache(const NetworkFailure(), seq);
    }

    final cancelToken = CancelToken();
    _activeCancelToken = cancelToken;

    final remoteResult = await _remoteDataSource.fetchMarkets(
      cancelToken: cancelToken,
    );
    if (identical(_activeCancelToken, cancelToken)) {
      _activeCancelToken = null;
    }
    if (seq != _fetchSeq) {
      return const Error(CancelledFailure());
    }

    return remoteResult.fold(
      onSuccess: (dtos) async {
        final now = _nowUtc();
        final transactions = _mapper.mapList(dtos);
        final snapshot = FinancialSnapshot(
          openingBalance: _openingBalance,
          transactions: transactions,
          syncedAtUtc: now,
          isFromCache: false,
        );

        if (seq != _fetchSeq) {
          return const Error(CancelledFailure());
        }

        await _localDataSource.writeCachedMarkets(
          CachedMarketPayload(markets: dtos, syncedAtUtc: now),
        );

        if (seq != _fetchSeq) {
          return const Error(CancelledFailure());
        }

        _currentSnapshot = snapshot;
        if (!_snapshotController.isClosed) {
          _snapshotController.add(snapshot);
        }
        return Success(snapshot);
      },
      onError: (failure) async {
        if (failure is CancelledFailure || seq != _fetchSeq) {
          return const Error(CancelledFailure());
        }
        return _fallbackToCache(failure, seq);
      },
    );
  }

  Future<Result<FinancialSnapshot>> _fallbackToCache(
    Failure cause,
    int seq,
  ) async {
    if (seq != _fetchSeq) {
      return const Error(CancelledFailure());
    }
    if (_currentSnapshot != null) {
      final stale = _currentSnapshot!.copyWith(
        isFromCache: true,
        staleReason: () => cause,
      );
      _currentSnapshot = stale;
      if (!_snapshotController.isClosed) {
        _snapshotController.add(stale);
      }
      return Success(stale);
    }

    final localResult = await _localDataSource.readCachedMarkets();
    return localResult.fold(
      onSuccess: (payload) {
        if (payload == null) {
          return Error(cause);
        }
        final transactions = _mapper.mapList(payload.markets);
        final snapshot = FinancialSnapshot(
          openingBalance: _openingBalance,
          transactions: transactions,
          syncedAtUtc: payload.syncedAtUtc,
          isFromCache: true,
          staleReason: cause,
        );
        _currentSnapshot = snapshot;
        if (!_snapshotController.isClosed) {
          _snapshotController.add(snapshot);
        }
        return Success(snapshot);
      },
      onError: (_) => Error(cause),
    );
  }

  @override
  Future<Result<PaginatedTransactions>> getStatementPage({
    required TransactionFilter filter,
    required int page,
    int pageSize = 15,
    bool forceRefresh = false,
  }) async {
    final safePage = page < 1 ? 1 : page;
    final safePageSize = pageSize < 1 ? 15 : pageSize;

    final snapshotResult = await getSnapshot(forceRefresh: forceRefresh);
    return snapshotResult.fold(
      onSuccess: (snapshot) {
        final filtered = _calculator.filterTransactions(
          transactions: snapshot.transactions,
          filter: filter,
        );

        final startIndex = (safePage - 1) * safePageSize;
        final List<Transaction> pageItems;
        if (startIndex >= filtered.length) {
          pageItems = const <Transaction>[];
        } else {
          final endIndex = (startIndex + safePageSize).clamp(
            0,
            filtered.length,
          );
          pageItems = filtered.sublist(startIndex, endIndex);
        }

        final hasMore = startIndex + pageItems.length < filtered.length;
        return Success(
          PaginatedTransactions(
            items: pageItems,
            page: safePage,
            pageSize: safePageSize,
            totalCount: filtered.length,
            hasMore: hasMore,
            syncedAtUtc: snapshot.syncedAtUtc,
            isFromCache: snapshot.isFromCache,
            staleReason: snapshot.staleReason,
          ),
        );
      },
      onError: Error.new,
    );
  }

  @override
  Future<Result<Transaction>> getTransactionById(String id) async {
    if (_currentSnapshot == null) {
      final snapshotResult = await getSnapshot();
      if (snapshotResult.isError) {
        return Error(snapshotResult.failureOrNull!);
      }
    }

    final snapshot = _currentSnapshot;
    if (snapshot == null) {
      return const Error(NotFoundFailure());
    }

    for (final tx in snapshot.transactions) {
      if (tx.id == id) {
        return Success(tx);
      }
    }
    return const Error(NotFoundFailure());
  }

  void dispose() {
    cancelPendingRequests();
    unawaited(_snapshotController.close());
  }
}
