import 'package:flutter/foundation.dart';

/// Monetary value object backed strictly by integer cents (no `double` arithmetic).
@immutable
class Money implements Comparable<Money> {
  const Money(this.cents);

  /// Safe upper bound (~R$ 90 trillion) to guard against 64-bit integer overflow.
  static const int maxSafeCents = 9000000000000000;
  static const Money zero = Money(0);

  final int cents;

  bool get isZero => cents == 0;
  bool get isPositive => cents > 0;
  bool get isNegative => cents < 0;
  Money get abs => Money(cents.abs());

  Money operator +(Money other) => Money(cents + other.cents);
  Money operator -(Money other) => Money(cents - other.cents);
  Money operator -() => Money(-cents);

  /// Parses an integer, decimal number, or numeric string into cents using
  /// exact string decimal expansion and round-half-up to 2 decimal places.
  ///
  /// Returns `null` for `NaN`, `Infinity`, malformed strings, or out-of-range values.
  static Money? tryParse(Object? raw) {
    if (raw == null) {
      return null;
    }
    if (raw is int) {
      if (raw.abs() > maxSafeCents ~/ 100) {
        return null;
      }
      return Money(raw * 100);
    }
    if (raw is num) {
      if (!raw.isFinite) {
        return null;
      }
      return _parseDecimalString(raw.toString());
    }
    if (raw is String) {
      return _parseDecimalString(raw);
    }
    return null;
  }

  /// Parses a CoinGecko `num`/`String` into integer basis points (1% = 100 bps)
  /// without floating-point arithmetic.
  static int? tryParseBasisPoints(Object? raw) {
    if (raw == null) {
      return null;
    }
    if (raw is num && !raw.isFinite) {
      return null;
    }
    final parsed = _parseScaledDecimalString(raw.toString(), scaleDigits: 2);
    return parsed;
  }

  static Money? _parseDecimalString(String input) {
    final cents = _parseScaledDecimalString(input, scaleDigits: 2);
    if (cents == null || cents.abs() > maxSafeCents) {
      return null;
    }
    return Money(cents);
  }

  static int? _parseScaledDecimalString(
    String input, {
    required int scaleDigits,
  }) {
    var trimmed = input.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    var isNegative = false;
    if (trimmed.startsWith('-')) {
      isNegative = true;
      trimmed = trimmed.substring(1);
    } else if (trimmed.startsWith('+')) {
      trimmed = trimmed.substring(1);
    }

    if (trimmed.isEmpty) {
      return null;
    }

    final lower = trimmed.toLowerCase();
    if (lower == 'nan' || lower == 'infinity' || lower == 'inf') {
      return null;
    }

    // Handle scientific notation (e.g. 1.5e-4, 3.2E5) via string digit shifting.
    var exponent = 0;
    final expIndex = lower.indexOf('e');
    var mantissa = trimmed;
    if (expIndex != -1) {
      mantissa = trimmed.substring(0, expIndex);
      final expPart = trimmed.substring(expIndex + 1);
      final parsedExp = int.tryParse(expPart);
      if (parsedExp == null || parsedExp.abs() > 30) {
        return null;
      }
      exponent = parsedExp;
    }

    final dotIndex = mantissa.indexOf('.');
    String intPart;
    String fracPart;
    if (dotIndex == -1) {
      intPart = mantissa;
      fracPart = '';
    } else {
      if (mantissa.indexOf('.', dotIndex + 1) != -1) {
        return null;
      }
      intPart = mantissa.substring(0, dotIndex);
      fracPart = mantissa.substring(dotIndex + 1);
    }

    if (intPart.isEmpty && fracPart.isEmpty) {
      return null;
    }
    if (!_isDigitsOnly(intPart) || !_isDigitsOnly(fracPart)) {
      return null;
    }

    final digits = '$intPart$fracPart';
    // Shift decimal point by exponent + scaleDigits to the right.
    final shift = exponent + scaleDigits - fracPart.length;

    String scaledWhole;
    String remainder;
    if (shift >= 0) {
      scaledWhole = digits + ('0' * shift);
      remainder = '';
    } else {
      final cut = digits.length + shift;
      if (cut <= 0) {
        scaledWhole = '0';
        remainder = ('0' * (-cut)) + digits;
      } else {
        scaledWhole = digits.substring(0, cut);
        remainder = digits.substring(cut);
      }
    }

    var value = int.tryParse(scaledWhole);
    if (value == null) {
      return null;
    }

    // Round half-up based on the first discarded digit.
    if (remainder.isNotEmpty) {
      final firstDiscarded = remainder.codeUnitAt(0) - 48;
      if (firstDiscarded >= 5) {
        value += 1;
      }
    }

    return isNegative ? -value : value;
  }

  static bool _isDigitsOnly(String value) {
    for (var i = 0; i < value.length; i++) {
      final code = value.codeUnitAt(i);
      if (code < 48 || code > 57) {
        return false;
      }
    }
    return true;
  }

  @override
  int compareTo(Money other) => cents.compareTo(other.cents);

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Money && other.cents == cents;

  @override
  int get hashCode => cents.hashCode;

  @override
  String toString() => 'Money($cents)';
}
