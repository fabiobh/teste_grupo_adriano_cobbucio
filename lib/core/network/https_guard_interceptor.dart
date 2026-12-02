import 'package:dio/dio.dart';

import '../error/failure.dart';

/// Enforces HTTPS-only requests and injects the optional CoinGecko API key header.
class HttpsGuardInterceptor extends Interceptor {
  HttpsGuardInterceptor({this.apiKey = ''});

  final String apiKey;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final uri = options.uri;
    if (uri.scheme.toLowerCase() != 'https') {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.badResponse,
          error: SecurityFailure(
            debugReason:
                'Blocked non-HTTPS request to ${uri.scheme}://${uri.host}',
          ),
        ),
      );
      return;
    }

    if (apiKey.isNotEmpty) {
      options.headers['x-cg-demo-api-key'] = apiKey;
    }

    handler.next(options);
  }
}
