import 'package:flutter/foundation.dart';

import 'money.dart';
import 'transaction.dart';

/// Aggregated credits and debits for a single bucket in the evolution chart.
@immutable
class EvolutionPoint {
  const EvolutionPoint({
    required this.label,
    required this.bucketDateLocal,
    required this.credits,
    required this.debits,
  });

  final String label;
  final DateTime bucketDateLocal;
  final Money credits;
  final Money debits;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EvolutionPoint &&
          label == other.label &&
          bucketDateLocal == other.bucketDateLocal &&
          credits == other.credits &&
          debits == other.debits;

  @override
  int get hashCode => Object.hash(label, bucketDateLocal, credits, debits);
}

/// Financial dashboard summary derived from the single source of truth.
@immutable
class FinancialSummary {
  FinancialSummary({
    required this.availableBalance,
    required this.periodCredits,
    required this.periodDebits,
    required this.periodNet,
    required this.pendingCount,
    required List<EvolutionPoint> evolution,
    required List<Transaction> recentTransactions,
  }) : evolution = List<EvolutionPoint>.unmodifiable(evolution),
       recentTransactions = List<Transaction>.unmodifiable(recentTransactions);

  final Money availableBalance;
  final Money periodCredits;
  final Money periodDebits;
  final Money periodNet;
  final int pendingCount;
  final List<EvolutionPoint> evolution;
  final List<Transaction> recentTransactions;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FinancialSummary &&
          availableBalance == other.availableBalance &&
          periodCredits == other.periodCredits &&
          periodDebits == other.periodDebits &&
          periodNet == other.periodNet &&
          pendingCount == other.pendingCount &&
          listEquals(evolution, other.evolution) &&
          listEquals(recentTransactions, other.recentTransactions);

  @override
  int get hashCode => Object.hash(
    availableBalance,
    periodCredits,
    periodDebits,
    periodNet,
    pendingCount,
    Object.hashAll(evolution),
    Object.hashAll(recentTransactions),
  );
}
