import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_routes.dart';
import '../../shared/widgets/stale_data_banner.dart';
import '../../shared/widgets/state_feedback_views.dart';
import '../../shared/widgets/transaction_tile.dart';
import '../../viewmodels/dashboard_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../../viewmodels/view_status.dart';
import 'widgets/balance_card.dart';
import 'widgets/cash_flow_summary_card.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final vm = context.read<DashboardViewModel>();
      if (vm.state.status == ViewStatus.initial) {
        unawaited(vm.load());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeVm = context.watch<ThemeViewModel>();
    final dashboardVm = context.watch<DashboardViewModel>();
    final state = dashboardVm.state;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Minha Conta'),
        actions: <Widget>[
          IconButton(
            key: const Key('theme_toggle_button'),
            tooltip: isDark
                ? 'Alternar para tema claro'
                : 'Alternar para tema escuro',
            onPressed: themeVm.toggleTheme,
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
        ],
      ),
      body: _buildBody(context, dashboardVm, state),
    );
  }

  Widget _buildBody(
    BuildContext context,
    DashboardViewModel vm,
    DashboardState state,
  ) {
    if (state.status == ViewStatus.initial ||
        state.status == ViewStatus.loading) {
      return const LoadingStateView(message: 'Carregando resumo financeiro...');
    }

    if (state.status == ViewStatus.error ||
        state.status == ViewStatus.offline) {
      return ErrorStateView(
        message:
            state.failure?.message ?? 'Não foi possível carregar os dados.',
        isOffline: state.status == ViewStatus.offline,
        onRetry: vm.load,
      );
    }

    final summary = state.summary;
    if (summary == null) {
      return EmptyStateView(
        title: 'Nenhuma movimentação encontrada',
        description: 'Não há dados financeiros disponíveis no momento.',
        actionLabel: 'Atualizar',
        onAction: vm.refresh,
      );
    }

    return RefreshIndicator(
      onRefresh: vm.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          if (state.isFromCache && state.syncedAtUtc != null)
            StaleDataBanner(
              syncedAtUtc: state.syncedAtUtc!,
              reason: state.staleReason,
              onRetry: vm.refresh,
            ),
          BalanceCard(
            availableBalance: summary.availableBalance,
            isHidden: state.isBalanceHidden,
            pendingCount: summary.pendingCount,
            onToggleVisibility: vm.toggleBalanceVisibility,
          ),
          CashFlowSummaryCard(
            summary: summary,
            selectedPeriod: state.selectedPeriod,
            isBalanceHidden: state.isBalanceHidden,
            onSelectPeriod: vm.selectPeriod,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Transações recentes',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  key: const Key('view_full_statement_button'),
                  onPressed: () {
                    unawaited(
                      Navigator.pushNamed(context, AppRoutes.statement),
                    );
                  },
                  child: const Text('Ver extrato completo'),
                ),
              ],
            ),
          ),
          if (summary.recentTransactions.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: EmptyStateView(
                title: 'Sem transações recentes',
                description: 'Suas movimentações aparecerão aqui.',
              ),
            )
          else
            ...summary.recentTransactions.map(
              (tx) => TransactionTile(
                transaction: tx,
                onTap: () {
                  unawaited(
                    Navigator.pushNamed(
                      context,
                      AppRoutes.transactionDetail,
                      arguments: tx.id,
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
