import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/formatting/brl_formatter.dart';
import '../../../domain/entities/transaction.dart';
import '../../shared/widgets/state_feedback_views.dart';
import '../../shared/widgets/transaction_status_badge.dart';
import '../../viewmodels/transaction_detail_viewmodel.dart';
import '../../viewmodels/view_status.dart';

class TransactionDetailPage extends StatefulWidget {
  const TransactionDetailPage({
    super.key,
    required this.transactionId,
    required this.viewModel,
    this.ownsViewModel = false,
  });

  final String transactionId;
  final TransactionDetailViewModel viewModel;
  final bool ownsViewModel;

  @override
  State<TransactionDetailPage> createState() => _TransactionDetailPageState();
}

class _TransactionDetailPageState extends State<TransactionDetailPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(widget.viewModel.load(widget.transactionId));
      }
    });
  }

  @override
  void dispose() {
    if (widget.ownsViewModel) {
      widget.viewModel.dispose();
    }
    super.dispose();
  }

  Future<void> _copyId(String id) async {
    await Clipboard.setData(ClipboardData(text: id));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Identificador copiado'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.viewModel,
      builder: (context, _) {
        final state = widget.viewModel.state;
        return Scaffold(
          appBar: AppBar(title: const Text('Detalhes da Transação')),
          body: _buildBody(context, state),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, TransactionDetailState state) {
    if (state.status == ViewStatus.initial ||
        state.status == ViewStatus.loading) {
      return const LoadingStateView(message: 'Carregando detalhes...');
    }

    final tx = state.transaction;
    if (state.status == ViewStatus.error || tx == null) {
      return ErrorStateView(
        message: state.failure?.message ?? 'Transação não encontrada.',
        onRetry: () => widget.viewModel.load(widget.transactionId),
      );
    }

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isCredit = tx.type == TransactionType.credit;
    final accentColor = isCredit
        ? (isDark ? AppTheme.creditDark : AppTheme.creditLight)
        : (isDark ? AppTheme.debitDark : AppTheme.debitLight);
    final signedAmount = BrlFormatter.formatSignedTransactionAmount(
      tx.amount,
      tx.type,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    CircleAvatar(
                      backgroundColor: accentColor.withValues(alpha: 0.14),
                      foregroundColor: accentColor,
                      child: Icon(
                        isCredit
                            ? Icons.south_west_rounded
                            : Icons.north_east_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        tx.type.label,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TransactionStatusBadge(status: tx.status),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  signedAmount,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  tx.description,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Identificador da transação',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          SelectableText(
                            tx.id,
                            key: const Key('transaction_id_text'),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.tonalIcon(
                      key: const Key('copy_transaction_id_button'),
                      onPressed: () => _copyId(tx.id),
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Copiar'),
                    ),
                  ],
                ),
                const Divider(height: 24),
                _DetailRow(
                  label: 'Data e hora (local)',
                  value: BrlFormatter.formatDateTimeLocal(tx.occurredAtUtc),
                ),
                _DetailRow(
                  label: 'Carimbo UTC',
                  value: BrlFormatter.formatUtcTimestamp(tx.occurredAtUtc),
                ),
                _DetailRow(label: 'Tipo', value: tx.type.label),
                _DetailRow(label: 'Status', value: tx.status.label),
                _DetailRow(label: 'Categoria', value: tx.metadata.category),
                _DetailRow(
                  label: 'Contraparte',
                  value: tx.metadata.counterparty,
                ),
                _DetailRow(label: 'Canal', value: tx.metadata.channel),
                _DetailRow(
                  label: 'Ativo de referência',
                  value:
                      '${tx.metadata.assetName} (${tx.metadata.assetSymbol})',
                ),
                _DetailRow(
                  label: 'Cotação de referência',
                  value: BrlFormatter.formatCurrency(
                    tx.metadata.referencePrice,
                  ),
                ),
                _DetailRow(
                  label: 'Variação 24h do ativo',
                  value: BrlFormatter.formatBasisPointsPercent(
                    tx.metadata.change24hBasisPoints,
                  ),
                ),
                _DetailRow(
                  label: 'Ranking de mercado',
                  value: '#${tx.metadata.marketCapRank}',
                ),
                _DetailRow(
                  label: 'Origem dos dados',
                  value: tx.metadata.source,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
