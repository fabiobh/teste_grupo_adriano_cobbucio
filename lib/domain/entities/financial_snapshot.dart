import 'package:flutter/foundation.dart';

import '../../core/error/failure.dart';
import 'money.dart';
import 'transaction.dart';

/// Single-source-of-truth snapshot of the account's financial state.
@immutable
class FinancialSnapshot {
  FinancialSnapshot({
    required this.openingBalance,
    required List<Transaction> transactions,
    required DateTime syncedAtUtc,
    this.isFromCache = false,
    this.staleReason,
  }) : transactions = List<Transaction>.unmodifiable(transactions),
       syncedAtUtc = syncedAtUtc.toUtc();

  final Money openingBalance;
  final List<Transaction> transactions;
  final DateTime syncedAtUtc;
  final bool isFromCache;
  final Failure? staleReason;

  FinancialSnapshot copyWith({
    Money? openingBalance,
    List<Transaction>? transactions,
    DateTime? syncedAtUtc,
    bool? isFromCache,
    Failure? Function()? staleReason,
  }) {
    return FinancialSnapshot(
      openingBalance: openingBalance ?? this.openingBalance,
      transactions: transactions ?? this.transactions,
      syncedAtUtc: syncedAtUtc ?? this.syncedAtUtc,
      isFromCache: isFromCache ?? this.isFromCache,
      staleReason: staleReason != null ? staleReason() : this.staleReason,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FinancialSnapshot &&
          openingBalance == other.openingBalance &&
          listEquals(transactions, other.transactions) &&
          syncedAtUtc == other.syncedAtUtc &&
          isFromCache == other.isFromCache &&
          staleReason == other.staleReason;

  @override
  int get hashCode => Object.hash(
    openingBalance,
    Object.hashAll(transactions),
    syncedAtUtc,
    isFromCache,
    staleReason,
  );
}
