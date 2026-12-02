import 'package:dio/dio.dart';

import '../../../core/result/result.dart';
import '../../../domain/entities/money.dart';
import '../../dtos/coin_market_dto.dart';
import 'coin_gecko_remote_datasource.dart';

/// Offline/local mock datasource implementing [CoinGeckoRemoteDataSource]
/// for `--dart-define=USE_MOCK_DATA=true` and deterministic testing.
class MockCoinGeckoDataSource implements CoinGeckoRemoteDataSource {
  MockCoinGeckoDataSource({DateTime? anchorUtc})
    : _anchorUtc = (anchorUtc ?? DateTime.now().toUtc()).toUtc();

  final DateTime _anchorUtc;

  @override
  Future<Result<List<CoinMarketDto>>> fetchMarkets({
    CancelToken? cancelToken,
  }) async {
    if (cancelToken?.isCancelled ?? false) {
      return Future<Result<List<CoinMarketDto>>>.value(
        Success(_buildFixtures()),
      );
    }
    return Success(_buildFixtures());
  }

  List<CoinMarketDto> _buildFixtures() {
    const seeds = <(String, String, String, int, int)>[
      ('bitcoin', 'btc', 'Bitcoin', 33124100, -237),
      ('ethereum', 'eth', 'Ethereum', 928109, -168),
      ('tether', 'usdt', 'Tether', 579, 12),
      ('solana', 'sol', 'Solana', 124580, 415),
      ('binancecoin', 'bnb', 'BNB', 362140, 185),
      ('ripple', 'xrp', 'XRP', 1425, 640),
      ('usd-coin', 'usdc', 'USDC', 578, 5),
      ('cardano', 'ada', 'Cardano', 542, -310),
      ('dogecoin', 'doge', 'Dogecoin', 218, 720),
      ('avalanche-2', 'avax', 'Avalanche', 21450, -142),
      ('chainlink', 'link', 'Chainlink', 11230, 325),
      ('polkadot', 'dot', 'Polkadot', 4890, -85),
      ('tron', 'trx', 'TRON', 148, 95),
      ('toncoin', 'ton', 'Toncoin', 3410, 210),
      ('shiba-inu', 'shib', 'Shiba Inu', 15, -450),
      ('litecoin', 'ltc', 'Litecoin', 58900, 130),
      ('uniswap', 'uni', 'Uniswap', 6740, 290),
      ('near', 'near', 'NEAR Protocol', 3290, -195),
      ('aptos', 'apt', 'Aptos', 5980, 405),
      ('stellar', 'xlm', 'Stellar', 265, 510),
      ('sui', 'sui', 'Sui', 1980, 680),
      ('arbitrum', 'arb', 'Arbitrum', 540, -260),
      ('optimism', 'op', 'Optimism', 1180, -110),
      ('cosmos', 'atom', 'Cosmos Hub', 4620, 145),
      ('render-token', 'rndr', 'Render', 4150, 370),
      ('aave', 'aave', 'Aave', 164200, 255),
      ('maker', 'mkr', 'Maker', 985000, -90),
      ('algorand', 'algo', 'Algorand', 210, 175),
      ('vechain', 'vet', 'VeChain', 32, -215),
      ('fantom', 'ftm', 'Fantom', 590, 310),
      ('hedera-hashgraph', 'hbar', 'Hedera', 168, 430),
      ('injective-protocol', 'inj', 'Injective', 14200, -155),
      ('the-graph', 'grt', 'The Graph', 145, 220),
      ('immutable-x', 'imx', 'Immutable', 1090, -340),
      ('fetch-ai', 'fet', 'Artificial Superintelligence', 980, 285),
    ];

    return <CoinMarketDto>[
      for (var i = 0; i < seeds.length; i++)
        CoinMarketDto(
          id: seeds[i].$1,
          symbol: seeds[i].$2,
          name: seeds[i].$3,
          currentPrice: Money(seeds[i].$4),
          priceChange24hBasisPoints: seeds[i].$5,
          marketCapRank: i + 1,
          lastUpdatedUtc: _anchorUtc,
        ),
    ];
  }
}
