import 'dart:async';

import 'package:extrato_financeiro/app/app.dart';
import 'package:extrato_financeiro/core/error/failure.dart';
import 'package:extrato_financeiro/core/result/result.dart';
import 'package:extrato_financeiro/data/datasources/local/secure_storage_datasource.dart';
import 'package:extrato_financeiro/data/dtos/coin_market_dto.dart';
import 'package:extrato_financeiro/domain/entities/money.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../helpers/test_fakes.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  group('DashboardPage Widget Tests', () {
    testWidgets(
      'shows loading indicator then renders balance and hides/shows on toggle',
      (tester) async {
        final completer = Completer<Result<List<CoinMarketDto>>>();
        final deps = buildTestDependencies(
          remoteDataSource: FakeRemoteDataSource(
            customHandler: () => completer.future,
          ),
        );

        await tester.pumpWidget(ExtratoFinanceiroApp(dependencies: deps));
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        completer.complete(
          Success(<CoinMarketDto>[
            CoinMarketDto(
              id: 'bitcoin',
              symbol: 'btc',
              name: 'Bitcoin',
              currentPrice: const Money(33124100),
              priceChange24hBasisPoints: 120,
              marketCapRank: 1,
              lastUpdatedUtc: DateTime.now().toUtc(),
            ),
          ]),
        );
        await tester.pumpAndSettle();

        expect(find.text('Saldo disponível'), findsOneWidget);
        expect(find.byKey(const Key('balance_value_text')), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('toggle_balance_visibility_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('R\$\u00A0••••••'), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('toggle_balance_visibility_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('R\$\u00A0••••••'), findsNothing);
      },
    );

    testWidgets('renders error state and retries successfully', (tester) async {
      var shouldFail = true;
      final deps = buildTestDependencies(
        remoteDataSource: FakeRemoteDataSource(
          customHandler: () async {
            if (shouldFail) {
              return const Error(ServerFailure(statusCode: 503));
            }
            return Success(<CoinMarketDto>[
              CoinMarketDto(
                id: 'bitcoin',
                symbol: 'btc',
                name: 'Bitcoin',
                currentPrice: const Money(10000),
                priceChange24hBasisPoints: 100,
                marketCapRank: 1,
                lastUpdatedUtc: DateTime.now().toUtc(),
              ),
            ]);
          },
        ),
      );

      await tester.pumpWidget(ExtratoFinanceiroApp(dependencies: deps));
      await tester.pumpAndSettle();

      expect(find.text('Não foi possível carregar'), findsOneWidget);

      shouldFail = false;
      await tester.tap(find.text('Tentar novamente'));
      await tester.pumpAndSettle();

      expect(find.text('Saldo disponível'), findsOneWidget);
    });

    testWidgets('renders stale data banner when offline with cached data', (
      tester,
    ) async {
      final now = DateTime.now().toUtc();
      final cache = FakeSecureStorageDataSource()
        ..cached = CachedMarketPayload(
          markets: <CoinMarketDto>[
            CoinMarketDto(
              id: 'bitcoin',
              symbol: 'btc',
              name: 'Bitcoin',
              currentPrice: const Money(10000),
              priceChange24hBasisPoints: 100,
              marketCapRank: 1,
              lastUpdatedUtc: now,
            ),
          ],
          syncedAtUtc: now.subtract(const Duration(minutes: 15)),
        );

      final deps = buildTestDependencies(
        localDataSource: cache,
        networkInfo: FakeNetworkInfo(connected: false),
      );

      await tester.pumpWidget(ExtratoFinanceiroApp(dependencies: deps));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Dados podem estar desatualizados'),
        findsOneWidget,
      );
    });
  });
}
