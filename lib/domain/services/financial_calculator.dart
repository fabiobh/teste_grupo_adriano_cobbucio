import '../entities/financial_snapshot.dart';
import '../entities/financial_summary.dart';
import '../entities/money.dart';
import '../entities/transaction.dart';
import '../entities/transaction_filter.dart';

/// Pure domain service containing all financial calculation, filtering,
/// timezone-aware grouping, and dashboard aggregation rules.
class FinancialCalculator {
  FinancialCalculator({
    DateTime Function(DateTime utc)? toLocal,
    DateTime Function()? nowUtc,
  }) : _toLocal = toLocal ?? _defaultToLocal,
       _nowUtc = nowUtc ?? _defaultNowUtc;

  final DateTime Function(DateTime utc) _toLocal;
  final DateTime Function() _nowUtc;

  static DateTime _defaultToLocal(DateTime utc) => utc.toLocal();
  static DateTime _defaultNowUtc() => DateTime.now().toUtc();

  /// Computes available balance from [openingBalance] + completed transactions.
  ///
  /// Only [TransactionStatus.completed] alters the settled balance; pending,
  /// failed, and reversed transactions are excluded.
  Money calculateAvailableBalance({
    required Money openingBalance,
    required List<Transaction> transactions,
  }) {
    var cents = openingBalance.cents;
    for (final tx in transactions) {
      if (tx.status != TransactionStatus.completed) {
        continue;
      }
      if (tx.type == TransactionType.credit) {
        cents += tx.amount.cents;
      } else {
        cents -= tx.amount.cents;
      }
    }
    return Money(cents);
  }

  /// Filters and sorts [transactions] descending by [Transaction.occurredAtUtc].
  List<Transaction> filterTransactions({
    required List<Transaction> transactions,
    required TransactionFilter filter,
  }) {
    final query = filter.searchQuery.trim().toLowerCase();
    final range = _resolveLocalDateRange(filter.period, filter.customRange);

    final filtered = <Transaction>[];
    for (final tx in transactions) {
      if (filter.type != null && tx.type != filter.type) {
        continue;
      }
      if (filter.status != null && tx.status != filter.status) {
        continue;
      }
      if (range != null) {
        final localDate = _toLocalDateOnly(tx.occurredAtUtc);
        if (localDate.isBefore(range.startLocal) ||
            localDate.isAfter(range.endLocal)) {
          continue;
        }
      }
      if (query.isNotEmpty && !_matchesQuery(tx, query)) {
        continue;
      }
      filtered.add(tx);
    }

    filtered.sort((a, b) {
      final dateCmp = b.occurredAtUtc.compareTo(a.occurredAtUtc);
      if (dateCmp != 0) {
        return dateCmp;
      }
      return a.id.compareTo(b.id);
    });

    return filtered;
  }

  /// Builds the dashboard summary from [snapshot] for the given [period].
  ///
  /// [availableBalance] is always computed across ALL transactions so it remains
  /// consistent across dashboard, statement, and details.
  FinancialSummary buildDashboardSummary({
    required FinancialSnapshot snapshot,
    required PeriodPreset period,
    DateRangeLocal? customRange,
    int recentLimit = 5,
  }) {
    final availableBalance = calculateAvailableBalance(
      openingBalance: snapshot.openingBalance,
      transactions: snapshot.transactions,
    );

    final allSorted = filterTransactions(
      transactions: snapshot.transactions,
      filter: const TransactionFilter(period: PeriodPreset.all),
    );

    final periodTransactions = filterTransactions(
      transactions: allSorted,
      filter: TransactionFilter(period: period, customRange: customRange),
    );

    var creditsCents = 0;
    var debitsCents = 0;
    var pendingCount = 0;

    for (final tx in periodTransactions) {
      if (tx.status == TransactionStatus.pending) {
        pendingCount++;
      }
      if (tx.status != TransactionStatus.completed) {
        continue;
      }
      if (tx.type == TransactionType.credit) {
        creditsCents += tx.amount.cents;
      } else {
        debitsCents += tx.amount.cents;
      }
    }

    final periodCredits = Money(creditsCents);
    final periodDebits = Money(debitsCents);
    final periodNet = periodCredits - periodDebits;
    final evolution = _buildEvolutionPoints(
      transactions: periodTransactions,
      period: period,
      customRange: customRange,
    );

    final recent = allSorted.take(recentLimit).toList(growable: false);

    return FinancialSummary(
      availableBalance: availableBalance,
      periodCredits: periodCredits,
      periodDebits: periodDebits,
      periodNet: periodNet,
      pendingCount: pendingCount,
      evolution: evolution,
      recentTransactions: recent,
    );
  }

  /// Groups [transactions] by local calendar date (`DateTime(year, month, day)`),
  /// preserving the input order.
  Map<DateTime, List<Transaction>> groupByLocalDate(
    List<Transaction> transactions,
  ) {
    final grouped = <DateTime, List<Transaction>>{};
    for (final tx in transactions) {
      final localDay = _toLocalDateOnly(tx.occurredAtUtc);
      grouped.putIfAbsent(localDay, () => <Transaction>[]).add(tx);
    }
    return grouped;
  }

  DateTime _toLocalDateOnly(DateTime utc) {
    final local = _toLocal(utc.toUtc());
    return DateTime(local.year, local.month, local.day);
  }

  DateRangeLocal? _resolveLocalDateRange(
    PeriodPreset period,
    DateRangeLocal? customRange,
  ) {
    if (period == PeriodPreset.all) {
      return null;
    }
    if (period == PeriodPreset.custom) {
      return customRange;
    }
    final nowLocal = _toLocal(_nowUtc());
    final endLocal = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
    final daysBack = switch (period) {
      PeriodPreset.last7Days => 6,
      PeriodPreset.last30Days => 29,
      PeriodPreset.last90Days => 89,
      PeriodPreset.all || PeriodPreset.custom => 0,
    };
    final startLocal = endLocal.subtract(Duration(days: daysBack));
    return DateRangeLocal(startLocal: startLocal, endLocal: endLocal);
  }

  bool _matchesQuery(Transaction tx, String query) {
    return tx.description.toLowerCase().contains(query) ||
        tx.id.toLowerCase().contains(query) ||
        tx.metadata.counterparty.toLowerCase().contains(query) ||
        tx.metadata.category.toLowerCase().contains(query) ||
        tx.metadata.assetSymbol.toLowerCase().contains(query);
  }

  List<EvolutionPoint> _buildEvolutionPoints({
    required List<Transaction> transactions,
    required PeriodPreset period,
    DateRangeLocal? customRange,
  }) {
    final range = _resolveLocalDateRange(period, customRange);
    final DateTime startDay;
    final DateTime endDay;

    if (range != null) {
      startDay = range.startLocal;
      endDay = range.endLocal;
    } else if (transactions.isNotEmpty) {
      var minDay = _toLocalDateOnly(transactions.first.occurredAtUtc);
      var maxDay = minDay;
      for (final tx in transactions) {
        final day = _toLocalDateOnly(tx.occurredAtUtc);
        if (day.isBefore(minDay)) minDay = day;
        if (day.isAfter(maxDay)) maxDay = day;
      }
      startDay = minDay;
      endDay = maxDay;
    } else {
      final today = _toLocalDateOnly(_nowUtc());
      startDay = today.subtract(const Duration(days: 6));
      endDay = today;
    }

    final totalDays = endDay.difference(startDay).inDays + 1;
    final bucketCount = totalDays <= 7 ? totalDays.clamp(1, 7) : 7;
    final span = totalDays / bucketCount;

    final creditBuckets = List<int>.filled(bucketCount, 0);
    final debitBuckets = List<int>.filled(bucketCount, 0);

    for (final tx in transactions) {
      if (tx.status != TransactionStatus.completed) {
        continue;
      }
      final day = _toLocalDateOnly(tx.occurredAtUtc);
      final dayOffset = day.difference(startDay).inDays;
      if (dayOffset < 0 || dayOffset >= totalDays) {
        continue;
      }
      final bucketIndex = ((dayOffset * bucketCount) ~/ totalDays).clamp(
        0,
        bucketCount - 1,
      );
      if (tx.type == TransactionType.credit) {
        creditBuckets[bucketIndex] += tx.amount.cents;
      } else {
        debitBuckets[bucketIndex] += tx.amount.cents;
      }
    }

    final points = <EvolutionPoint>[];
    for (var i = 0; i < bucketCount; i++) {
      final bucketStartOffset = (i * span).floor();
      final bucketDate = startDay.add(Duration(days: bucketStartOffset));
      final dayStr = bucketDate.day.toString().padLeft(2, '0');
      final monthStr = bucketDate.month.toString().padLeft(2, '0');
      points.add(
        EvolutionPoint(
          label: '$dayStr/$monthStr',
          bucketDateLocal: bucketDate,
          credits: Money(creditBuckets[i]),
          debits: Money(debitBuckets[i]),
        ),
      );
    }
    return points;
  }
}
