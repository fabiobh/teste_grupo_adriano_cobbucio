import 'dart:async';

import 'package:dio/dio.dart';

import 'retry_after_parser.dart';

/// Retries HTTP 429 (Rate Limit) and transient 5xx responses with exponential backoff.
class RetryInterceptor extends Interceptor {
  RetryInterceptor({
    required Dio dioClient,
    this.maxRetries = 3,
    this.baseDelay = const Duration(milliseconds: 500),
    this.maxRetryAfter = const Duration(seconds: 10),
    Future<void> Function(Duration)? delay,
    DateTime Function()? clock,
  }) : _dio = dioClient,
       _delay = delay ?? Future<void>.delayed,
       _nowUtc = clock;

  final Dio _dio;
  final int maxRetries;
  final Duration baseDelay;
  final Duration maxRetryAfter;
  final Future<void> Function(Duration) _delay;
  final DateTime Function()? _nowUtc;

  static const String _retryAttemptKey = 'retry_attempt';
  static const Set<int> _retryableStatusCodes = <int>{429, 502, 503, 504};

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final requestOptions = err.requestOptions;
    final statusCode = err.response?.statusCode;

    final isCancelled =
        err.type == DioExceptionType.cancel ||
        (requestOptions.cancelToken?.isCancelled ?? false);
    if (isCancelled ||
        statusCode == null ||
        !_retryableStatusCodes.contains(statusCode)) {
      handler.next(err);
      return;
    }

    final attempt = (requestOptions.extra[_retryAttemptKey] as int?) ?? 0;
    if (attempt >= maxRetries) {
      handler.next(err);
      return;
    }

    final waitDuration = _computeWaitDuration(
      attempt: attempt,
      retryAfterHeader: err.response?.headers.value('retry-after'),
    );

    await _delay(waitDuration);

    if (requestOptions.cancelToken?.isCancelled ?? false) {
      handler.next(err);
      return;
    }

    requestOptions.extra[_retryAttemptKey] = attempt + 1;

    try {
      final response = await _dio.fetch<dynamic>(requestOptions);
      handler.resolve(response);
    } on DioException catch (retryErr) {
      handler.next(retryErr);
    }
  }

  Duration _computeWaitDuration({
    required int attempt,
    String? retryAfterHeader,
  }) {
    final parsedRetryAfter = parseRetryAfterHeader(
      retryAfterHeader,
      nowUtc: _nowUtc,
    );
    if (parsedRetryAfter != null) {
      return parsedRetryAfter > maxRetryAfter
          ? maxRetryAfter
          : parsedRetryAfter;
    }

    final exponentialMs = baseDelay.inMilliseconds * (1 << attempt);
    final jitterMs = (attempt + 1) * 75;
    final total = Duration(milliseconds: exponentialMs + jitterMs);
    return total > maxRetryAfter ? maxRetryAfter : total;
  }
}
