import 'package:flutter/material.dart';

import '../../../core/error/failure.dart';
import '../../../core/formatting/brl_formatter.dart';

/// Warning banner displayed when showing locally cached data offline or after API failure.
class StaleDataBanner extends StatelessWidget {
  const StaleDataBanner({
    super.key,
    required this.syncedAtUtc,
    this.reason,
    required this.onRetry,
  });

  final DateTime syncedAtUtc;
  final Failure? reason;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final syncedLabel = BrlFormatter.formatDateTimeLocal(syncedAtUtc);
    final reasonText = reason?.message ?? 'Exibindo dados salvos localmente.';

    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.tertiaryContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.colorScheme.tertiary.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              Icons.cloud_off_rounded,
              color: theme.colorScheme.onTertiaryContainer,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Dados podem estar desatualizados (última sincronização em $syncedLabel). $reasonText',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onTertiaryContainer,
                ),
              ),
            ),
            TextButton(onPressed: onRetry, child: const Text('Atualizar')),
          ],
        ),
      ),
    );
  }
}
