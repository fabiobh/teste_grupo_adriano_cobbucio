import 'package:flutter/foundation.dart';

import 'money.dart';
import 'transaction_enums.dart';

export 'transaction_enums.dart';

/// Additional metadata associated with a transaction, preserving API reference data.
@immutable
class TransactionMetadata {
  const TransactionMetadata({
    required this.assetId,
    required this.assetSymbol,
    required this.assetName,
    required this.category,
    required this.counterparty,
    required this.channel,
    required this.referencePrice,
    required this.change24hBasisPoints,
    required this.marketCapRank,
    required this.source,
  });

  final String assetId;
  final String assetSymbol;
  final String assetName;
  final String category;
  final String counterparty;
  final String channel;
  final Money referencePrice;
  final int change24hBasisPoints;
  final int marketCapRank;
  final String source;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransactionMetadata &&
          assetId == other.assetId &&
          assetSymbol == other.assetSymbol &&
          assetName == other.assetName &&
          category == other.category &&
          counterparty == other.counterparty &&
          channel == other.channel &&
          referencePrice == other.referencePrice &&
          change24hBasisPoints == other.change24hBasisPoints &&
          marketCapRank == other.marketCapRank &&
          source == other.source;

  @override
  int get hashCode => Object.hash(
    assetId,
    assetSymbol,
    assetName,
    category,
    counterparty,
    channel,
    referencePrice,
    change24hBasisPoints,
    marketCapRank,
    source,
  );
}

/// Immutable financial transaction entity.
///
/// [amount] is always non-negative; direction is represented by [type].
/// [occurredAtUtc] is always normalized to UTC.
@immutable
class Transaction {
  Transaction({
    required this.id,
    required this.description,
    required this.amount,
    required this.type,
    required this.status,
    required DateTime occurredAtUtc,
    required this.metadata,
  }) : occurredAtUtc = occurredAtUtc.toUtc();

  final String id;
  final String description;
  final Money amount;
  final TransactionType type;
  final TransactionStatus status;
  final DateTime occurredAtUtc;
  final TransactionMetadata metadata;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Transaction &&
          id == other.id &&
          description == other.description &&
          amount == other.amount &&
          type == other.type &&
          status == other.status &&
          occurredAtUtc == other.occurredAtUtc &&
          metadata == other.metadata;

  @override
  int get hashCode => Object.hash(
    id,
    description,
    amount,
    type,
    status,
    occurredAtUtc,
    metadata,
  );
}
