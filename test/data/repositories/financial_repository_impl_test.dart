import 'dart:async';

import 'package:dio/dio.dart';
import 'package:extrato_financeiro/core/error/failure.dart';
import 'package:extrato_financeiro/core/network/network_info.dart';
import 'package:extrato_financeiro/core/result/result.dart';
import 'package:extrato_financeiro/data/datasources/local/secure_storage_datasource.dart';
import 'package:extrato_financeiro/data/datasources/remote/coin_gecko_remote_datasource.dart';
import 'package:extrato_financeiro/data/dtos/coin_market_dto.dart';
import 'package:extrato_financeiro/data/mappers/coin_gecko_transaction_mapper.dart';
import 'package:extrato_financeiro/data/repositories/financial_repository_impl.dart';
import 'package:extrato_financeiro/domain/entities/money.dart';
import 'package:extrato_financeiro/domain/entities/transaction_filter.dart';
import 'package:extrato_financeiro/domain/services/financial_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubRemoteDataSource implements CoinGeckoRemoteDataSource {
  int fetchCount = 0;
  Future<Result<List<CoinMarketDto>>> Function()? handler;

  @override
  Future<Result<List<CoinMarketDto>>> fetchMarkets({CancelToken? cancelToken}) {
    fetchCount++;
    return handler!();
  }
}

class _InMemorySecureStorage implements SecureStorageDataSource {
  CachedMarketPayload? payload;

  @override
  Future<Result<CachedMarketPayload?>> readCachedMarkets() async =>
      Success(payload);

  @override
  Future<Result<void>> writeCachedMarkets(CachedMarketPayload next) async {
    payload = next;
    return const Success(null);
  }
}

class _StubNetworkInfo implements NetworkInfo {
  bool connected = true;

  @override
  Future<bool> get isConnected async => connected;
}

List<CoinMarketDto> _sampleDtos(DateTime anchor) {
  return List<CoinMarketDto>.generate(
    20,
    (i) => CoinMarketDto(
      id: 'coin-$i',
      symbol: 'c$i',
      name: 'Coin $i',
      currentPrice: Money(10000 + i * 500),
      priceChange24hBasisPoints: i.isEven ? 150 : -150,
      marketCapRank: i + 1,
      lastUpdatedUtc: anchor,
    ),
  );
}

void main() {
  group('FinancialRepositoryImpl', () {
    final fixedNow = DateTime.utc(2026, 12, 2, 15, 0);

    test('deduplicates concurrent in-flight getSnapshot calls', () async {
      final remote = _StubRemoteDataSource();
      final completer = Completer<Result<List<CoinMarketDto>>>();
      remote.handler = () => completer.future;

      final repo = FinancialRepositoryImpl(
        remote: remote,
        local: _InMemorySecureStorage(),
        connectivity: _StubNetworkInfo(),
        transactionMapper: const CoinGeckoTransactionMapper(),
        financialCalculator: FinancialCalculator(nowUtc: () => fixedNow),
        nowUtc: () => fixedNow,
      );

      final f1 = repo.getSnapshot();
      final f2 = repo.getSnapshot();
      await Future<void>.delayed(Duration.zero);
      expect(remote.fetchCount, 1);

      completer.complete(Success(_sampleDtos(fixedNow)));
      final results = await Future.wait(<Future<Object?>>[f1, f2]);
      expect(remote.fetchCount, 1);
      expect((results[0]! as Result<Object?>).isSuccess, isTrue);
      expect((results[1]! as Result<Object?>).isSuccess, isTrue);
      repo.dispose();
    });

    test(
      'falls back to secure cache when offline and marks snapshot as stale',
      () async {
        final remote = _StubRemoteDataSource();
        final local = _InMemorySecureStorage();
        final network = _StubNetworkInfo()..connected = false;

        local.payload = CachedMarketPayload(
          markets: _sampleDtos(fixedNow),
          syncedAtUtc: fixedNow.subtract(const Duration(minutes: 30)),
        );

        final repo = FinancialRepositoryImpl(
          remote: remote,
          local: local,
          connectivity: network,
          transactionMapper: const CoinGeckoTransactionMapper(),
          financialCalculator: FinancialCalculator(nowUtc: () => fixedNow),
          nowUtc: () => fixedNow,
        );

        final result = await repo.getSnapshot();
        expect(result.isSuccess, isTrue);
        final snapshot = result.valueOrNull!;
        expect(snapshot.isFromCache, isTrue);
        expect(snapshot.staleReason, isA<NetworkFailure>());
        expect(remote.fetchCount, 0);
        repo.dispose();
      },
    );

    test('falls back to cache on HTTP 429 rate limit error', () async {
      final remote = _StubRemoteDataSource()
        ..handler = () async => const Error(RateLimitFailure());
      final local = _InMemorySecureStorage()
        ..payload = CachedMarketPayload(
          markets: _sampleDtos(fixedNow),
          syncedAtUtc: fixedNow.subtract(const Duration(minutes: 10)),
        );

      final repo = FinancialRepositoryImpl(
        remote: remote,
        local: local,
        connectivity: _StubNetworkInfo(),
        transactionMapper: const CoinGeckoTransactionMapper(),
        financialCalculator: FinancialCalculator(nowUtc: () => fixedNow),
        nowUtc: () => fixedNow,
      );

      final result = await repo.getSnapshot();
      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull!.isFromCache, isTrue);
      expect(result.valueOrNull!.staleReason, isA<RateLimitFailure>());
      repo.dispose();
    });

    test(
      'getStatementPage paginates consistently and getTransactionById finds items',
      () async {
        final remote = _StubRemoteDataSource()
          ..handler = () async => Success(_sampleDtos(fixedNow));

        final repo = FinancialRepositoryImpl(
          remote: remote,
          local: _InMemorySecureStorage(),
          connectivity: _StubNetworkInfo(),
          transactionMapper: const CoinGeckoTransactionMapper(),
          financialCalculator: FinancialCalculator(nowUtc: () => fixedNow),
          nowUtc: () => fixedNow,
        );

        final page1 = await repo.getStatementPage(
          filter: const TransactionFilter(period: PeriodPreset.all),
          page: 1,
          pageSize: 8,
        );
        final page2 = await repo.getStatementPage(
          filter: const TransactionFilter(period: PeriodPreset.all),
          page: 2,
          pageSize: 8,
        );

        expect(page1.valueOrNull!.items.length, 8);
        expect(page1.valueOrNull!.hasMore, isTrue);
        expect(page2.valueOrNull!.items.length, 8);
        expect(page2.valueOrNull!.totalCount, 20);

        final found = await repo.getTransactionById(
          page1.valueOrNull!.items.first.id,
        );
        expect(found.isSuccess, isTrue);

        final missing = await repo.getTransactionById('DOES-NOT-EXIST');
        expect(missing.failureOrNull, isA<NotFoundFailure>());
        repo.dispose();
      },
    );

    test(
      'stale cancelled fetch completing after forceRefresh does not overwrite newer snapshot',
      () async {
        final firstCompleter = Completer<Result<List<CoinMarketDto>>>();
        final secondCompleter = Completer<Result<List<CoinMarketDto>>>();
        var call = 0;

        final remote = _StubRemoteDataSource()
          ..handler = () {
            call++;
            return call == 1 ? firstCompleter.future : secondCompleter.future;
          };
        final local = _InMemorySecureStorage();

        final repo = FinancialRepositoryImpl(
          remote: remote,
          local: local,
          connectivity: _StubNetworkInfo(),
          transactionMapper: const CoinGeckoTransactionMapper(),
          financialCalculator: FinancialCalculator(nowUtc: () => fixedNow),
          nowUtc: () => fixedNow,
        );

        final firstFuture = repo.getSnapshot();
        await Future<void>.delayed(Duration.zero);

        final secondFuture = repo.getSnapshot(forceRefresh: true);
        await Future<void>.delayed(Duration.zero);

        final newerDtos = <CoinMarketDto>[
          CoinMarketDto(
            id: 'newer',
            symbol: 'new',
            name: 'Newer',
            currentPrice: const Money(99900),
            priceChange24hBasisPoints: 200,
            marketCapRank: 1,
            lastUpdatedUtc: fixedNow,
          ),
        ];
        secondCompleter.complete(Success(newerDtos));
        final secondResult = await secondFuture;
        expect(secondResult.isSuccess, isTrue);

        // First fetch ignores cancellation and finishes late with old data.
        firstCompleter.complete(Success(_sampleDtos(fixedNow)));
        final firstResult = await firstFuture;
        expect(firstResult.failureOrNull, isA<CancelledFailure>());

        // Cache and in-memory snapshot still hold only the newer data.
        expect(local.payload?.markets.single.id, 'newer');
        final current = await repo.getSnapshot();
        expect(
          current.valueOrNull?.transactions.single.metadata.assetId,
          'newer',
        );
        repo.dispose();
      },
    );
  });
}
