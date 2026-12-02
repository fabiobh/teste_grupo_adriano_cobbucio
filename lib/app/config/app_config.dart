import 'package:flutter/foundation.dart';

/// Immutable runtime configuration loaded from compile-time `--dart-define` values.
@immutable
class AppConfig {
  const AppConfig({
    this.apiBaseUrl = const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'https://api.coingecko.com/api/v3',
    ),
    this.coinGeckoApiKey = const String.fromEnvironment(
      'COINGECKO_API_KEY',
      defaultValue: '',
    ),
    this.useMockData = const bool.fromEnvironment(
      'USE_MOCK_DATA',
      defaultValue: false,
    ),
  });

  final String apiBaseUrl;
  final String coinGeckoApiKey;
  final bool useMockData;

  bool get isHttpsValid {
    final uri = Uri.tryParse(apiBaseUrl);
    return uri != null &&
        uri.scheme.toLowerCase() == 'https' &&
        uri.host.isNotEmpty;
  }

  @override
  String toString() =>
      'AppConfig(apiBaseUrl: $apiBaseUrl, hasApiKey: ${coinGeckoApiKey.isNotEmpty}, useMockData: $useMockData)';
}
