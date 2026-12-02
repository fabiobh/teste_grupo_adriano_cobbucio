import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/error/failure.dart';
import '../../../core/logging/safe_logger.dart';
import '../../../core/result/result.dart';
import '../../dtos/coin_market_dto.dart';

@immutable
class CachedMarketPayload {
  CachedMarketPayload({
    required List<CoinMarketDto> markets,
    required DateTime syncedAtUtc,
  }) : markets = List<CoinMarketDto>.unmodifiable(markets),
       syncedAtUtc = syncedAtUtc.toUtc();

  final List<CoinMarketDto> markets;
  final DateTime syncedAtUtc;
}

abstract interface class SecureStorageDataSource {
  Future<Result<CachedMarketPayload?>> readCachedMarkets();
  Future<Result<void>> writeCachedMarkets(CachedMarketPayload payload);
}

class FlutterSecureStorageDataSource implements SecureStorageDataSource {
  FlutterSecureStorageDataSource({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
          );

  static const String _cacheKey = 'cached_coingecko_markets_v1';
  final FlutterSecureStorage _storage;

  @override
  Future<Result<CachedMarketPayload?>> readCachedMarkets() async {
    try {
      final raw = await _storage.read(key: _cacheKey);
      if (raw == null || raw.trim().isEmpty) {
        return const Success(null);
      }

      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, Object?>) {
        return const Error(
          ParsingFailure(debugReason: 'Invalid cache envelope'),
        );
      }

      final syncedAtRaw = decoded['synced_at_utc'];
      final syncedAt = syncedAtRaw is String
          ? DateTime.tryParse(syncedAtRaw)?.toUtc()
          : null;
      final itemsRaw = decoded['markets'];
      if (syncedAt == null || itemsRaw is! List<Object?>) {
        return const Error(
          ParsingFailure(debugReason: 'Corrupt cache payload'),
        );
      }

      final markets = <CoinMarketDto>[];
      for (final item in itemsRaw) {
        final dto = CoinMarketDto.tryFromJson(item, fallbackUtc: syncedAt);
        if (dto != null) {
          markets.add(dto);
        }
      }

      if (markets.isEmpty) {
        return const Success(null);
      }

      return Success(
        CachedMarketPayload(markets: markets, syncedAtUtc: syncedAt),
      );
    } catch (e) {
      SafeLogger.log('Failed to read secure cache', error: e);
      return const Error(CacheFailure());
    }
  }

  @override
  Future<Result<void>> writeCachedMarkets(CachedMarketPayload payload) async {
    try {
      final encoded = jsonEncode(<String, Object?>{
        'synced_at_utc': payload.syncedAtUtc.toUtc().toIso8601String(),
        'markets': payload.markets
            .map((m) => m.toJson())
            .toList(growable: false),
      });
      await _storage.write(key: _cacheKey, value: encoded);
      return const Success(null);
    } catch (e) {
      SafeLogger.log('Failed to write secure cache', error: e);
      return const Error(CacheFailure());
    }
  }
}
