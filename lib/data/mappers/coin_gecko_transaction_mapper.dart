import '../../domain/entities/money.dart';
import '../../domain/entities/transaction.dart';
import '../dtos/coin_market_dto.dart';

/// Deterministic mapper translating CoinGecko `/coins/markets` assets into
/// financial account [Transaction] entities using integer-cent arithmetic only.
class CoinGeckoTransactionMapper {
  const CoinGeckoTransactionMapper();

  static const List<String> _channels = <String>[
    'PIX',
    'TED',
    'Custódia Digital',
    'Débito Automático',
  ];

  static const List<String> _categories = <String>[
    'Renda Variável',
    'Ativos Digitais',
    'Liquidação',
    'Tesouraria',
  ];

  List<Transaction> mapList(List<CoinMarketDto> dtos) {
    final transactions = <Transaction>[];
    for (var i = 0; i < dtos.length; i++) {
      transactions.add(_mapSingle(dtos[i], index: i));
    }
    return transactions;
  }

  Transaction _mapSingle(CoinMarketDto dto, {required int index}) {
    final rank = dto.marketCapRank;
    final symbolUpper = dto.symbol.toUpperCase();

    // Scale asset price in cents into a realistic BRL account movement (R$ 15,00 to R$ 12.000,00)
    // using pure integer arithmetic.
    final scaledCents = _deriveTransactionCents(
      dto.currentPrice.cents,
      index: index,
    );

    // Determine direction from 24h market variation, ensuring both credits and debits exist.
    final isCredit = dto.priceChange24hBasisPoints >= 0 || rank % 3 == 0;
    final type = isCredit ? TransactionType.credit : TransactionType.debit;

    final status = _deriveStatus(index);

    // Spread transactions deterministically across the last 55 days in UTC.
    final dayOffset = index == 0 ? 0 : (index * 13) % 55;
    final minuteOffset = (index * 37) % 1440;
    final occurredAtUtc = dto.lastUpdatedUtc.toUtc().subtract(
      Duration(days: dayOffset, minutes: minuteOffset),
    );

    final description = switch (type) {
      TransactionType.credit => 'Resgate ${dto.name} ($symbolUpper)',
      TransactionType.debit => 'Aplicação ${dto.name} ($symbolUpper)',
    };

    final counterparty = switch (type) {
      TransactionType.credit => 'Mesa de Liquidação $symbolUpper',
      TransactionType.debit => 'Custódia $symbolUpper Brasil',
    };

    return Transaction(
      id: 'TXN-$symbolUpper-${rank.toString().padLeft(4, '0')}',
      description: description,
      amount: Money(scaledCents),
      type: type,
      status: status,
      occurredAtUtc: occurredAtUtc,
      metadata: TransactionMetadata(
        assetId: dto.id,
        assetSymbol: symbolUpper,
        assetName: dto.name,
        category: _categories[index % _categories.length],
        counterparty: counterparty,
        channel: _channels[index % _channels.length],
        referencePrice: dto.currentPrice,
        change24hBasisPoints: dto.priceChange24hBasisPoints,
        marketCapRank: rank,
        source: 'CoinGecko API v3 (BRL)',
      ),
    );
  }

  int _deriveTransactionCents(int priceCents, {required int index}) {
    // Keep values realistic even when CoinGecko asset prices range from R$ 0,05 to R$ 500.000,00.
    final factor = (index % 5) + 1;
    var cents = priceCents;
    if (cents >= 10000000) {
      cents = cents ~/ 120;
    } else if (cents >= 1000000) {
      cents = cents ~/ 25;
    } else if (cents >= 100000) {
      cents = cents ~/ 5;
    } else if (cents < 1500) {
      cents = cents * (15 + factor * 5);
    }
    return cents.clamp(1500, 1250000);
  }

  TransactionStatus _deriveStatus(int index) {
    final mod = index % 16;
    if (mod == 5) {
      return TransactionStatus.pending;
    }
    if (mod == 10) {
      return TransactionStatus.pending;
    }
    if (mod == 13) {
      return TransactionStatus.failed;
    }
    if (mod == 15) {
      return TransactionStatus.reversed;
    }
    return TransactionStatus.completed;
  }
}
