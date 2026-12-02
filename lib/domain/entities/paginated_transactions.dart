import 'package:flutter/foundation.dart';

import '../../core/error/failure.dart';
import 'transaction.dart';

/// Paginated slice of filtered financial transactions.
@immutable
class PaginatedTransactions {
  PaginatedTransactions({
    required List<Transaction> items,
    required this.page,
    required this.pageSize,
    required this.totalCount,
    required this.hasMore,
    required DateTime syncedAtUtc,
    this.isFromCache = false,
    this.staleReason,
  }) : items = List<Transaction>.unmodifiable(items),
       syncedAtUtc = syncedAtUtc.toUtc();

  final List<Transaction> items;
  final int page;
  final int pageSize;
  final int totalCount;
  final bool hasMore;
  final DateTime syncedAtUtc;
  final bool isFromCache;
  final Failure? staleReason;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PaginatedTransactions &&
          listEquals(items, other.items) &&
          page == other.page &&
          pageSize == other.pageSize &&
          totalCount == other.totalCount &&
          hasMore == other.hasMore &&
          syncedAtUtc == other.syncedAtUtc &&
          isFromCache == other.isFromCache &&
          staleReason == other.staleReason;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(items),
    page,
    pageSize,
    totalCount,
    hasMore,
    syncedAtUtc,
    isFromCache,
    staleReason,
  );
}
