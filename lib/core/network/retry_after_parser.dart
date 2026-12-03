import 'dart:io';

/// Parses an HTTP `Retry-After` header in either delay-seconds or RFC 9110 HTTP-date format.
Duration? parseRetryAfterHeader(String? raw, {DateTime Function()? nowUtc}) {
  if (raw == null) {
    return null;
  }
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return null;
  }

  final seconds = int.tryParse(trimmed);
  if (seconds != null) {
    return seconds > 0 ? Duration(seconds: seconds) : null;
  }

  try {
    final targetUtc = HttpDate.parse(trimmed).toUtc();
    final currentUtc = (nowUtc ?? _defaultNowUtc)().toUtc();
    final delta = targetUtc.difference(currentUtc);
    return delta > Duration.zero ? delta : null;
  } on HttpException {
    return null;
  } on FormatException {
    return null;
  }
}

DateTime _defaultNowUtc() => DateTime.now().toUtc();
