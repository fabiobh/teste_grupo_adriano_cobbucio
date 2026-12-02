import 'package:flutter/foundation.dart';

import '../../domain/entities/money.dart';

/// Defensive DTO representing an asset entry from CoinGecko `/coins/markets`.
@immutable
class CoinMarketDto {
  const CoinMarketDto({
    required this.id,
    required this.symbol,
    required this.name,
    required this.currentPrice,
    required this.priceChange24hBasisPoints,
    required this.marketCapRank,
    required this.lastUpdatedUtc,
  });

  final String id;
  final String symbol;
  final String name;
  final Money currentPrice;
  final int priceChange24hBasisPoints;
  final int marketCapRank;
  final DateTime lastUpdatedUtc;

  /// Defensively parses a JSON object; returns `null` when required fields are invalid.
  static CoinMarketDto? tryFromJson(Object? raw, {DateTime? fallbackUtc}) {
    if (raw is! Map<Object?, Object?>) {
      return null;
    }

    final id = _readNonEmptyString(raw['id']);
    final symbol = _readNonEmptyString(raw['symbol']);
    final name = _readNonEmptyString(raw['name']);
    final currentPrice = Money.tryParse(raw['current_price']);

    if (id == null ||
        symbol == null ||
        name == null ||
        currentPrice == null ||
        !currentPrice.isPositive) {
      return null;
    }

    final changeBps =
        Money.tryParseBasisPoints(
          raw['price_change_percentage_24h_in_currency'] ??
              raw['price_change_percentage_24h'],
        ) ??
        0;

    final rawRank = raw['market_cap_rank'];
    final rank = rawRank is int && rawRank > 0 ? rawRank : 999;

    final rawDate = raw['last_updated'];
    DateTime? parsedDate;
    if (rawDate is String && rawDate.trim().isNotEmpty) {
      parsedDate = DateTime.tryParse(rawDate.trim())?.toUtc();
    }
    final lastUpdatedUtc =
        parsedDate ?? (fallbackUtc ?? DateTime.now().toUtc());

    return CoinMarketDto(
      id: id,
      symbol: symbol.toLowerCase(),
      name: name,
      currentPrice: currentPrice,
      priceChange24hBasisPoints: changeBps,
      marketCapRank: rank,
      lastUpdatedUtc: lastUpdatedUtc,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'symbol': symbol,
    'name': name,
    'current_price':
        '${currentPrice.cents ~/ 100}.${(currentPrice.cents % 100).toString().padLeft(2, '0')}',
    'price_change_percentage_24h':
        '${priceChange24hBasisPoints < 0 ? '-' : ''}${priceChange24hBasisPoints.abs() ~/ 100}.${(priceChange24hBasisPoints.abs() % 100).toString().padLeft(2, '0')}',
    'market_cap_rank': marketCapRank,
    'last_updated': lastUpdatedUtc.toIso8601String(),
  };

  static String? _readNonEmptyString(Object? value) {
    if (value is! String) {
      return null;
    }
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
