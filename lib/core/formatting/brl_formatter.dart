import '../../domain/entities/money.dart';
import '../../domain/entities/transaction_enums.dart';
import 'package:intl/intl.dart';

/// Locale-aware (`pt_BR`) formatting utilities for monetary values, dates, and percentages.
abstract final class BrlFormatter {
  static final NumberFormat _integerGroupFormat = NumberFormat.decimalPattern(
    'pt_BR',
  );

  /// Formats [money] as BRL currency without converting to `double`.
  static String formatCurrency(Money money, {bool showPositiveSign = false}) {
    final isNeg = money.isNegative;
    final absCents = money.cents.abs();
    final wholeReais = absCents ~/ 100;
    final remainderCents = (absCents % 100).toString().padLeft(2, '0');
    final groupedWhole = _integerGroupFormat.format(wholeReais);

    final prefix = isNeg
        ? '- '
        : (showPositiveSign && money.isPositive ? '+ ' : '');

    return '${prefix}R\$\u00A0$groupedWhole,$remainderCents';
  }

  /// Formats a transaction amount with explicit `+` or `-` direction prefix.
  static String formatSignedTransactionAmount(
    Money amount,
    TransactionType type,
  ) {
    final sign = type == TransactionType.credit ? '+ ' : '- ';
    return '$sign${formatCurrency(amount.abs)}';
  }

  /// Formats a UTC [DateTime] into local `dd/MM/yyyy`.
  static String formatDateLocal(
    DateTime utc, {
    DateTime Function(DateTime)? toLocal,
  }) {
    final local = (toLocal ?? _defaultToLocal)(utc.toUtc());
    return DateFormat('dd/MM/yyyy', 'pt_BR').format(local);
  }

  /// Formats a UTC [DateTime] into local `dd/MM/yyyy às HH:mm`.
  static String formatDateTimeLocal(
    DateTime utc, {
    DateTime Function(DateTime)? toLocal,
  }) {
    final local = (toLocal ?? _defaultToLocal)(utc.toUtc());
    return DateFormat("dd/MM/yyyy 'às' HH:mm", 'pt_BR').format(local);
  }

  /// Formats a UTC [DateTime] into `HH:mm` in local timezone.
  static String formatTimeLocal(
    DateTime utc, {
    DateTime Function(DateTime)? toLocal,
  }) {
    final local = (toLocal ?? _defaultToLocal)(utc.toUtc());
    return DateFormat('HH:mm', 'pt_BR').format(local);
  }

  /// Formats a UTC [DateTime] into `dd/MM/yyyy HH:mm:ss 'UTC'`.
  static String formatUtcTimestamp(DateTime utc) {
    final normalized = utc.toUtc();
    return '${DateFormat('dd/MM/yyyy HH:mm:ss', 'pt_BR').format(normalized)} UTC';
  }

  /// Formats a local calendar day as `'Hoje'`, `'Ontem'`, or `"dd 'de' MMMM 'de' yyyy"`.
  static String formatDayHeader(
    DateTime localDay, {
    DateTime? referenceNowLocal,
  }) {
    final now = referenceNowLocal ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(localDay.year, localDay.month, localDay.day);
    final diffDays = today.difference(target).inDays;

    if (diffDays == 0) {
      return 'Hoje';
    }
    if (diffDays == 1) {
      return 'Ontem';
    }
    return DateFormat("dd 'de' MMMM 'de' yyyy", 'pt_BR').format(target);
  }

  /// Formats integer basis points (e.g. `-237` -> `-2,37%`) without `double`.
  static String formatBasisPointsPercent(int bps) {
    final sign = bps > 0 ? '+' : (bps < 0 ? '-' : '');
    final absBps = bps.abs();
    final whole = absBps ~/ 100;
    final frac = (absBps % 100).toString().padLeft(2, '0');
    return '$sign$whole,$frac%';
  }

  static DateTime _defaultToLocal(DateTime utc) => utc.toLocal();
}
