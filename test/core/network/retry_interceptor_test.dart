import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:extrato_financeiro/core/error/failure.dart';
import 'package:extrato_financeiro/core/network/https_guard_interceptor.dart';
import 'package:extrato_financeiro/core/network/retry_interceptor.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this._onFetch);

  final Future<ResponseBody> Function(RequestOptions options) _onFetch;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _onFetch(options);

  @override
  void close({bool force = false}) {}
}

void main() {
  group('Network Interceptors', () {
    test(
      'HttpsGuardInterceptor blocks non-HTTPS requests with SecurityFailure',
      () async {
        final dio = Dio(
          BaseOptions(baseUrl: 'http://api.coingecko.com/api/v3'),
        );
        dio.interceptors.add(HttpsGuardInterceptor());
        dio.httpClientAdapter = _FakeHttpClientAdapter(
          (_) async => ResponseBody.fromString('[]', 200),
        );

        expect(
          () => dio.get<Object?>('/coins/markets'),
          throwsA(
            isA<DioException>().having(
              (e) => e.error,
              'error',
              isA<SecurityFailure>(),
            ),
          ),
        );
      },
    );

    test(
      'HttpsGuardInterceptor injects API key header when configured',
      () async {
        final dio = Dio(
          BaseOptions(baseUrl: 'https://api.coingecko.com/api/v3'),
        );
        dio.interceptors.add(HttpsGuardInterceptor(apiKey: 'secret-demo-key'));

        String? seenHeader;
        dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
          seenHeader = options.headers['x-cg-demo-api-key'] as String?;
          return ResponseBody.fromString(
            jsonEncode(<Object?>[]),
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>[Headers.jsonContentType],
            },
          );
        });

        await dio.get<Object?>('/coins/markets');
        expect(seenHeader, 'secret-demo-key');
      },
    );

    test(
      'RetryInterceptor retries HTTP 429 with exponential backoff and succeeds',
      () async {
        final dio = Dio(
          BaseOptions(baseUrl: 'https://api.coingecko.com/api/v3'),
        );
        final recordedDelays = <Duration>[];

        dio.interceptors.add(
          RetryInterceptor(
            dioClient: dio,
            maxRetries: 3,
            baseDelay: const Duration(milliseconds: 100),
            delay: (d) async => recordedDelays.add(d),
          ),
        );

        var attempts = 0;
        dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
          attempts++;
          if (attempts <= 2) {
            return ResponseBody.fromString('rate limited', 429);
          }
          return ResponseBody.fromString(
            '[{"id":"bitcoin"}]',
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>[Headers.jsonContentType],
            },
          );
        });

        final response = await dio.get<Object?>('/coins/markets');
        expect(response.statusCode, 200);
        expect(attempts, 3);
        expect(recordedDelays.length, 2);
        expect(recordedDelays[1] > recordedDelays[0], isTrue);
      },
    );

    test('RetryInterceptor respects Retry-After header on HTTP 429', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.coingecko.com/api/v3'));
      final recordedDelays = <Duration>[];

      dio.interceptors.add(
        RetryInterceptor(
          dioClient: dio,
          maxRetries: 1,
          delay: (d) async => recordedDelays.add(d),
        ),
      );

      var attempts = 0;
      dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
        attempts++;
        if (attempts == 1) {
          return ResponseBody.fromString(
            'rate limited',
            429,
            headers: <String, List<String>>{
              'retry-after': <String>['3'],
            },
          );
        }
        return ResponseBody.fromString('[]', 200);
      });

      await dio.get<Object?>('/coins/markets');
      expect(recordedDelays, <Duration>[const Duration(seconds: 3)]);
    });

    test(
      'RetryInterceptor parses Retry-After in RFC 9110 HTTP-date format',
      () async {
        final dio = Dio(
          BaseOptions(baseUrl: 'https://api.coingecko.com/api/v3'),
        );
        final recordedDelays = <Duration>[];
        final fixedNow = DateTime.utc(2026, 12, 3, 12, 0, 0);

        dio.interceptors.add(
          RetryInterceptor(
            dioClient: dio,
            maxRetries: 1,
            clock: () => fixedNow,
            delay: (d) async => recordedDelays.add(d),
          ),
        );

        var attempts = 0;
        dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
          attempts++;
          if (attempts == 1) {
            return ResponseBody.fromString(
              'rate limited',
              429,
              headers: <String, List<String>>{
                'retry-after': <String>['Thu, 03 Dec 2026 12:00:04 GMT'],
              },
            );
          }
          return ResponseBody.fromString('[]', 200);
        });

        await dio.get<Object?>('/coins/markets');
        expect(recordedDelays, <Duration>[const Duration(seconds: 4)]);
      },
    );
  });
}
