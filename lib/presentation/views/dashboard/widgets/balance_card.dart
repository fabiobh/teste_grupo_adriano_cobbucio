import 'package:flutter/material.dart';

import '../../../../core/formatting/brl_formatter.dart';
import '../../../../domain/entities/money.dart';

/// Displays available account balance with persistent hide/show toggle.
class BalanceCard extends StatelessWidget {
  const BalanceCard({
    super.key,
    required this.availableBalance,
    required this.isHidden,
    required this.pendingCount,
    required this.onToggleVisibility,
  });

  final Money availableBalance;
  final bool isHidden;
  final int pendingCount;
  final VoidCallback onToggleVisibility;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final formattedBalance = BrlFormatter.formatCurrency(availableBalance);

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Saldo disponível',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: scheme.onPrimaryContainer.withValues(alpha: 0.85),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: isHidden ? 'Exibir saldo' : 'Ocultar saldo',
                  child: IconButton(
                    key: const Key('toggle_balance_visibility_button'),
                    tooltip: isHidden ? 'Exibir saldo' : 'Ocultar saldo',
                    onPressed: onToggleVisibility,
                    icon: Icon(
                      isHidden
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Semantics(
              label: isHidden
                  ? 'Saldo oculto'
                  : 'Saldo disponível: $formattedBalance',
              child: Text(
                isHidden ? 'R\$\u00A0••••••' : formattedBalance,
                key: const Key('balance_value_text'),
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: scheme.onPrimaryContainer,
                  fontWeight: FontWeight.w800,
                  letterSpacing: isHidden ? 2 : -0.5,
                ),
              ),
            ),
            if (pendingCount > 0) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                '$pendingCount movimentação(ões) pendente(s) no período',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onPrimaryContainer.withValues(alpha: 0.8),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Semantics(
              label:
                  'Aviso: Dados de demonstração derivados da CoinGecko (BRL)',
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: scheme.onPrimaryContainer.withValues(alpha: 0.78),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Dados de demonstração derivados da CoinGecko (BRL)',
                      key: const Key('demo_data_notice'),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onPrimaryContainer.withValues(
                          alpha: 0.78,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
