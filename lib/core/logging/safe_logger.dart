import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Debug-only logger that redacts sensitive financial and credential keys.
abstract final class SafeLogger {
  static final RegExp _sensitivePattern = RegExp(
    r'(api_key|x-cg-demo-api-key|authorization|token|secret|password|balance|amount)\s*[:=]\s*[^\s,;\}]+',
    caseSensitive: false,
  );

  static void log(
    String message, {
    String name = 'ExtratoFinanceiro',
    Object? error,
  }) {
    if (kReleaseMode) {
      return;
    }
    final sanitized = sanitize(message);
    developer.log(
      sanitized,
      name: name,
      error: error == null ? null : sanitize(error.toString()),
    );
  }

  @visibleForTesting
  static String sanitize(String input) {
    return input.replaceAllMapped(_sensitivePattern, (match) {
      final key = match.group(1) ?? 'redacted';
      return '$key=[REDACTED]';
    });
  }
}
