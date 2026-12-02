import 'package:flutter/foundation.dart';

import 'transaction_enums.dart';

/// Supported period presets for dashboard and statement filtering.
enum PeriodPreset {
  last7Days,
  last30Days,
  last90Days,
  all,
  custom;

  String get label => switch (this) {
    PeriodPreset.last7Days => '7 dias',
    PeriodPreset.last30Days => '30 dias',
    PeriodPreset.last90Days => '90 dias',
    PeriodPreset.all => 'Todos',
    PeriodPreset.custom => 'Personalizado',
  };
}

/// Inclusive local-calendar date range `[startLocal, endLocal]`.
@immutable
class DateRangeLocal {
  DateRangeLocal({required DateTime startLocal, required DateTime endLocal})
    : startLocal = DateTime(startLocal.year, startLocal.month, startLocal.day),
      endLocal = DateTime(endLocal.year, endLocal.month, endLocal.day),
      assert(
        !DateTime(
          endLocal.year,
          endLocal.month,
          endLocal.day,
        ).isBefore(DateTime(startLocal.year, startLocal.month, startLocal.day)),
        'endLocal must not be before startLocal',
      );

  final DateTime startLocal;
  final DateTime endLocal;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DateRangeLocal &&
          startLocal == other.startLocal &&
          endLocal == other.endLocal;

  @override
  int get hashCode => Object.hash(startLocal, endLocal);
}

/// Combined filter criteria for the financial statement.
@immutable
class TransactionFilter {
  const TransactionFilter({
    this.type,
    this.status,
    this.period = PeriodPreset.last30Days,
    this.customRange,
    this.searchQuery = '',
  });

  static const int maxSearchLength = 100;

  final TransactionType? type;
  final TransactionStatus? status;
  final PeriodPreset period;
  final DateRangeLocal? customRange;
  final String searchQuery;

  bool get isDefault =>
      type == null &&
      status == null &&
      period == PeriodPreset.last30Days &&
      customRange == null &&
      searchQuery.trim().isEmpty;

  int get activeFilterCount {
    var count = 0;
    if (type != null) count++;
    if (status != null) count++;
    if (period != PeriodPreset.last30Days) count++;
    if (searchQuery.trim().isNotEmpty) count++;
    return count;
  }

  TransactionFilter copyWith({
    TransactionType? Function()? type,
    TransactionStatus? Function()? status,
    PeriodPreset? period,
    DateRangeLocal? Function()? customRange,
    String? searchQuery,
  }) {
    return TransactionFilter(
      type: type != null ? type() : this.type,
      status: status != null ? status() : this.status,
      period: period ?? this.period,
      customRange: customRange != null ? customRange() : this.customRange,
      searchQuery: searchQuery != null
          ? sanitizeSearchQuery(searchQuery)
          : this.searchQuery,
    );
  }

  /// Trims, strips control characters, and caps length for safe filtering.
  static String sanitizeSearchQuery(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '').trim();
    if (cleaned.length <= maxSearchLength) {
      return cleaned;
    }
    return cleaned.substring(0, maxSearchLength);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransactionFilter &&
          type == other.type &&
          status == other.status &&
          period == other.period &&
          customRange == other.customRange &&
          searchQuery == other.searchQuery;

  @override
  int get hashCode =>
      Object.hash(type, status, period, customRange, searchQuery);
}
