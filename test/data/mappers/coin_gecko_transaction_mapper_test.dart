import 'package:extrato_financeiro/data/dtos/coin_market_dto.dart';
import 'package:extrato_financeiro/data/mappers/coin_gecko_transaction_mapper.dart';
import 'package:extrato_financeiro/domain/entities/money.dart';
import 'package:extrato_financeiro/domain/entities/transaction_enums.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CoinMarketDto & CoinGeckoTransactionMapper', () {
    test(
      'CoinMarketDto.tryFromJson parses valid CoinGecko payload defensively',
      () {
        final dto = CoinMarketDto.tryFromJson(<String, Object?>{
          'id': 'bitcoin',
          'symbol': 'BTC',
          'name': 'Bitcoin',
          'current_price': 331241.5,
          'price_change_percentage_24h': -2.36714,
          'market_cap_rank': 1,
          'last_updated': '2026-12-02T18:56:58.000Z',
        });

        expect(dto, isNotNull);
        expect(dto!.id, 'bitcoin');
        expect(dto.symbol, 'btc');
        expect(dto.currentPrice, const Money(33124150));
        expect(dto.priceChange24hBasisPoints, -237);
        expect(dto.lastUpdatedUtc.isUtc, isTrue);
      },
    );

    test(
      'CoinMarketDto.tryFromJson rejects invalid or negative price payloads',
      () {
        expect(CoinMarketDto.tryFromJson('not a map'), isNull);
        expect(
          CoinMarketDto.tryFromJson(<String, Object?>{
            'id': '',
            'symbol': 'btc',
            'name': 'Bitcoin',
            'current_price': 100,
          }),
          isNull,
        );
        expect(
          CoinMarketDto.tryFromJson(<String, Object?>{
            'id': 'btc',
            'symbol': 'btc',
            'name': 'Bitcoin',
            'current_price': -50,
          }),
          isNull,
        );
        expect(
          CoinMarketDto.tryFromJson(<String, Object?>{
            'id': 'btc',
            'symbol': 'btc',
            'name': 'Bitcoin',
            'current_price': double.nan,
          }),
          isNull,
        );
      },
    );

    test(
      'CoinGeckoTransactionMapper maps DTOs deterministically with UTC dates',
      () {
        const mapper = CoinGeckoTransactionMapper();
        final dtos = <CoinMarketDto>[
          CoinMarketDto(
            id: 'bitcoin',
            symbol: 'btc',
            name: 'Bitcoin',
            currentPrice: const Money(33124100),
            priceChange24hBasisPoints: -237,
            marketCapRank: 1,
            lastUpdatedUtc: DateTime.utc(2026, 12, 2, 18, 0),
          ),
          CoinMarketDto(
            id: 'solana',
            symbol: 'sol',
            name: 'Solana',
            currentPrice: const Money(124580),
            priceChange24hBasisPoints: 415,
            marketCapRank: 4,
            lastUpdatedUtc: DateTime.utc(2026, 12, 2, 18, 0),
          ),
        ];

        final txs = mapper.mapList(dtos);
        expect(txs.length, 2);
        expect(txs[0].id, 'TXN-BTC-0001');
        expect(txs[0].type, TransactionType.debit);
        expect(txs[0].occurredAtUtc.isUtc, isTrue);
        expect(txs[0].amount.isPositive, isTrue);

        expect(txs[1].id, 'TXN-SOL-0004');
        expect(txs[1].type, TransactionType.credit);
      },
    );
  });
}
