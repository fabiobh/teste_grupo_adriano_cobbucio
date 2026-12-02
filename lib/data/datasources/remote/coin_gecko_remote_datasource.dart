import 'package:dio/dio.dart';

import '../../../core/error/failure.dart';
import '../../../core/logging/safe_logger.dart';
import '../../../core/result/result.dart';
import '../../dtos/coin_market_dto.dart';

abstract interface class CoinGeckoRemoteDataSource {
  Future<Result<List<CoinMarketDto>>> fetchMarkets({CancelToken? cancelToken});
}

class DioCoinGeckoRemoteDataSource implements CoinGeckoRemoteDataSource {
  DioCoinGeckoRemoteDataSource(this._dio);

  final Dio _dio;

  @override
  Future<Result<List<CoinMarketDto>>> fetchMarkets({
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        '/coins/markets',
        queryParameters: const <String, Object?>{
          'vs_currency': 'brl',
          'order': 'market_cap_desc',
          'per_page': 60,
          'page': 1,
          'sparkline': false,
          'price_change_percentage': '24h',
        },
        cancelToken: cancelToken,
      );

      final raw = response.data;
      if (raw is! List<Object?>) {
        return const Error(
          ParsingFailure(
            debugReason: 'Expected JSON array from /coins/markets',
          ),
        );
      }

      final dtos = <CoinMarketDto>[];
      for (final item in raw) {
        final dto = CoinMarketDto.tryFromJson(item);
        if (dto != null) {
          dtos.add(dto);
        }
      }

      if (dtos.isEmpty) {
        return const Error(
          ParsingFailure(debugReason: 'No valid market entries in response'),
        );
      }

      return Success(dtos);
    } on DioException catch (e) {
      return Error(_mapDioException(e));
    } catch (e) {
      SafeLogger.log('Unexpected remote datasource error', error: e);
      return const Error(UnknownFailure());
    }
  }

  Failure _mapDioException(DioException e) {
    if (e.error is SecurityFailure) {
      return e.error! as SecurityFailure;
    }

    if (e.type == DioExceptionType.cancel) {
      return const CancelledFailure();
    }

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return NetworkFailure(debugReason: e.message);
    }

    final statusCode = e.response?.statusCode;
    if (statusCode == 429) {
      final retryHeader = e.response?.headers.value('retry-after');
      final retrySeconds = retryHeader != null
          ? int.tryParse(retryHeader.trim())
          : null;
      return RateLimitFailure(
        retryAfter: retrySeconds != null
            ? Duration(seconds: retrySeconds)
            : null,
        debugReason: 'HTTP 429 from CoinGecko',
      );
    }

    if (statusCode != null) {
      return ServerFailure(
        statusCode: statusCode,
        debugReason: 'HTTP $statusCode',
      );
    }

    return NetworkFailure(debugReason: e.message);
  }
}
