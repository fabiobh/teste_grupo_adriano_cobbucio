import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/formatting/brl_formatter.dart';
import '../../../domain/entities/transaction.dart';
import 'transaction_status_badge.dart';

/// Transaction row differentiating credit vs debit via icon, sign, label, and color.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    required this.onTap,
  });

  final Transaction transaction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);
    final isCredit = transaction.type == TransactionType.credit;

    final accentColor = isCredit
        ? (isDark ? AppTheme.creditDark : AppTheme.creditLight)
        : (isDark ? AppTheme.debitDark : AppTheme.debitLight);

    final icon = isCredit ? Icons.south_west_rounded : Icons.north_east_rounded;
    final formattedAmount = BrlFormatter.formatSignedTransactionAmount(
      transaction.amount,
      transaction.type,
    );
    final formattedDate = BrlFormatter.formatDateTimeLocal(
      transaction.occurredAtUtc,
    );

    return Semantics(
      button: true,
      label:
          '${transaction.type.label}: ${transaction.description}, valor $formattedAmount, status ${transaction.status.label}, em $formattedDate',
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Icon(
                    icon,
                    color: accentColor,
                    size: 20,
                    semanticLabel: transaction.type.label,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        transaction.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${transaction.type.label} • $formattedDate',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TransactionStatusBadge(status: transaction.status),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      formattedAmount,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: accentColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      transaction.metadata.channel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
