import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../domain/entities/transaction_enums.dart';

/// Accessible status pill combining icon, color, and text label.
class TransactionStatusBadge extends StatelessWidget {
  const TransactionStatusBadge({super.key, required this.status});

  final TransactionStatus status;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;

    final (IconData icon, Color fg, Color bg) = switch (status) {
      TransactionStatus.completed => (
        Icons.check_circle_outline_rounded,
        isDark ? AppTheme.creditDark : AppTheme.creditLight,
        (isDark ? AppTheme.creditDark : AppTheme.creditLight).withValues(
          alpha: 0.14,
        ),
      ),
      TransactionStatus.pending => (
        Icons.schedule_rounded,
        isDark ? AppTheme.pendingDark : AppTheme.pendingLight,
        (isDark ? AppTheme.pendingDark : AppTheme.pendingLight).withValues(
          alpha: 0.14,
        ),
      ),
      TransactionStatus.failed => (
        Icons.error_outline_rounded,
        isDark ? AppTheme.debitDark : AppTheme.debitLight,
        (isDark ? AppTheme.debitDark : AppTheme.debitLight).withValues(
          alpha: 0.14,
        ),
      ),
      TransactionStatus.reversed => (
        Icons.replay_rounded,
        scheme.secondary,
        scheme.secondaryContainer.withValues(alpha: 0.6),
      ),
    };

    return Semantics(
      label: 'Status: ${status.label}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: fg.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
            Text(
              status.label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
