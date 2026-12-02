import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../domain/entities/financial_summary.dart';

/// Simple grouped bar chart displaying credit vs debit evolution across buckets.
class EvolutionBarChart extends StatelessWidget {
  const EvolutionBarChart({super.key, required this.points});

  final List<EvolutionPoint> points;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);
    final creditColor = isDark ? AppTheme.creditDark : AppTheme.creditLight;
    final debitColor = isDark ? AppTheme.debitDark : AppTheme.debitLight;

    if (points.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          label:
              'Gráfico de evolução de entradas e saídas no período com ${points.length} intervalos',
          child: SizedBox(
            height: 148,
            width: double.infinity,
            child: CustomPaint(
              painter: _EvolutionBarPainter(
                points: points,
                creditColor: creditColor,
                debitColor: debitColor,
                gridColor: theme.colorScheme.outlineVariant.withValues(
                  alpha: 0.45,
                ),
                labelStyle:
                    theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 10,
                    ) ??
                    const TextStyle(fontSize: 10),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            _LegendItem(color: creditColor, label: 'Entradas'),
            const SizedBox(width: 20),
            _LegendItem(color: debitColor, label: 'Saídas'),
          ],
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }
}

class _EvolutionBarPainter extends CustomPainter {
  _EvolutionBarPainter({
    required this.points,
    required this.creditColor,
    required this.debitColor,
    required this.gridColor,
    required this.labelStyle,
  });

  final List<EvolutionPoint> points;
  final Color creditColor;
  final Color debitColor;
  final Color gridColor;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    const bottomLabelSpace = 22.0;
    const topPadding = 8.0;
    final chartHeight = math.max(
      1.0,
      size.height - bottomLabelSpace - topPadding,
    );

    var maxCents = 1;
    for (final point in points) {
      if (point.credits.cents > maxCents) maxCents = point.credits.cents;
      if (point.debits.cents > maxCents) maxCents = point.debits.cents;
    }

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (var i = 0; i <= 2; i++) {
      final y = topPadding + (chartHeight * (i / 2));
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final creditPaint = Paint()..color = creditColor;
    final debitPaint = Paint()..color = debitColor;

    final groupWidth = size.width / points.length;
    final barWidth = math.min(14.0, math.max(5.0, groupWidth * 0.28));
    const barGap = 4.0;

    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      final centerX = groupWidth * (i + 0.5);

      final creditRatio = point.credits.cents / maxCents;
      final debitRatio = point.debits.cents / maxCents;

      final creditHeight = point.credits.cents == 0
          ? 2.0
          : math.max(4.0, chartHeight * creditRatio);
      final debitHeight = point.debits.cents == 0
          ? 2.0
          : math.max(4.0, chartHeight * debitRatio);

      final creditRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          centerX - barWidth - (barGap / 2),
          topPadding + chartHeight - creditHeight,
          barWidth,
          creditHeight,
        ),
        const Radius.circular(4),
      );
      final debitRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          centerX + (barGap / 2),
          topPadding + chartHeight - debitHeight,
          barWidth,
          debitHeight,
        ),
        const Radius.circular(4),
      );

      canvas.drawRRect(creditRect, creditPaint);
      canvas.drawRRect(debitRect, debitPaint);

      final tp = TextPainter(
        text: TextSpan(text: point.label, style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: groupWidth);

      tp.paint(
        canvas,
        Offset(centerX - (tp.width / 2), topPadding + chartHeight + 5),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _EvolutionBarPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.creditColor != creditColor ||
        oldDelegate.debitColor != debitColor;
  }
}
