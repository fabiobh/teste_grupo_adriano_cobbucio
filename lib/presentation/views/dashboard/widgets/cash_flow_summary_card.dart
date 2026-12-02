import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/brl_formatter.dart';
import '../../../../domain/entities/financial_summary.dart';
import '../../../../domain/entities/money.dart';
import '../../../../domain/entities/transaction_filter.dart';
import 'evolution_bar_chart.dart';

/// Period selector, credit/debit totals, and evolution bar chart.
class CashFlowSummaryCard extends StatelessWidget {
  const CashFlowSummaryCard({
    super.key,
    required this.summary,
    required this.selectedPeriod,
    required this.isBalanceHidden,
    required this.onSelectPeriod,
  });

  final FinancialSummary summary;
  final PeriodPreset selectedPeriod;
  final bool isBalanceHidden;
  final ValueChanged<PeriodPreset> onSelectPeriod;

  static const List<PeriodPreset> _periods = <PeriodPreset>[
    PeriodPreset.last7Days,
    PeriodPreset.last30Days,
    PeriodPreset.last90Days,
    PeriodPreset.all,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final creditColor = isDark ? AppTheme.creditDark : AppTheme.creditLight;
    final debitColor = isDark ? AppTheme.debitDark : AppTheme.debitLight;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Fluxo do período',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _periods
                    .map((period) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          key: Key('period_chip_${period.name}'),
                          label: Text(period.label),
                          selected: selectedPeriod == period,
                          onSelected: (_) => onSelectPeriod(period),
                        ),
                      );
                    })
                    .toList(growable: false),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: _TotalBox(
                    label: 'Entradas',
                    amount: summary.periodCredits,
                    isHidden: isBalanceHidden,
                    color: creditColor,
                    icon: Icons.south_west_rounded,
                    prefix: '+ ',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _TotalBox(
                    label: 'Saídas',
                    amount: summary.periodDebits,
                    isHidden: isBalanceHidden,
                    color: debitColor,
                    icon: Icons.north_east_rounded,
                    prefix: '- ',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            EvolutionBarChart(points: summary.evolution),
          ],
        ),
      ),
    );
  }
}

class _TotalBox extends StatelessWidget {
  const _TotalBox({
    required this.label,
    required this.amount,
    required this.isHidden,
    required this.color,
    required this.icon,
    required this.prefix,
  });

  final String label;
  final Money amount;
  final bool isHidden;
  final Color color;
  final IconData icon;
  final String prefix;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final formatted = isHidden
        ? 'R\$\u00A0••••'
        : '$prefix${BrlFormatter.formatCurrency(amount)}';

    return Semantics(
      label: '$label: ${isHidden ? 'valor oculto' : formatted}',
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              formatted,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
