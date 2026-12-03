import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_routes.dart';
import '../../../core/formatting/brl_formatter.dart';
import '../../shared/widgets/stale_data_banner.dart';
import '../../shared/widgets/state_feedback_views.dart';
import '../../shared/widgets/transaction_tile.dart';
import '../../viewmodels/statement_viewmodel.dart';
import '../../viewmodels/view_status.dart';
import 'widgets/statement_filter_bar.dart';

class StatementPage extends StatefulWidget {
  const StatementPage({super.key});

  @override
  State<StatementPage> createState() => _StatementPageState();
}

class _StatementPageState extends State<StatementPage> {
  late final ScrollController _scrollController;
  late StatementViewModel _viewModel;
  bool _didRestoreOffset = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _viewModel = context.read<StatementViewModel>();
      unawaited(_viewModel.loadInitial());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _viewModel = context.read<StatementViewModel>();
  }

  void _scheduleScrollRestoreIfNeeded(StatementState state) {
    if (_didRestoreOffset || state.status != ViewStatus.loaded) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _didRestoreOffset) return;
      final saved = _viewModel.state.savedScrollOffset;
      if (saved <= 0) {
        _didRestoreOffset = true;
        return;
      }
      if (_scrollController.hasClients &&
          _scrollController.position.maxScrollExtent > 0) {
        final maxExtent = _scrollController.position.maxScrollExtent;
        _scrollController.jumpTo(saved.clamp(0.0, maxExtent));
        _didRestoreOffset = true;
      }
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    _viewModel.saveScrollOffset(_scrollController.offset);
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      unawaited(_viewModel.loadNextPage());
    }
  }

  @override
  void dispose() {
    if (_scrollController.hasClients) {
      _viewModel.saveScrollOffset(_scrollController.offset);
    }
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<StatementViewModel>();
    final state = vm.state;
    _scheduleScrollRestoreIfNeeded(state);

    return Scaffold(
      appBar: AppBar(title: const Text('Extrato Financeiro')),
      body: Column(
        children: <Widget>[
          StatementFilterBar(
            filter: state.filter,
            onSearchChanged: vm.onSearchChanged,
            onTypeSelected: (type) => unawaited(vm.setTypeFilter(type)),
            onStatusSelected: (status) => unawaited(vm.setStatusFilter(status)),
            onPeriodSelected: (period) => unawaited(vm.setPeriodPreset(period)),
            onCustomRangeSelected: (range) =>
                unawaited(vm.setCustomDateRange(range)),
            onClearFilters: () => unawaited(vm.clearFilters()),
          ),
          if (state.isFromCache && state.syncedAtUtc != null)
            StaleDataBanner(
              syncedAtUtc: state.syncedAtUtc!,
              reason: state.staleReason,
              onRetry: vm.refresh,
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Dados demonstrativos derivados de cotações CoinGecko (BRL).',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _buildListBody(context, vm, state)),
        ],
      ),
    );
  }

  Widget _buildListBody(
    BuildContext context,
    StatementViewModel vm,
    StatementState state,
  ) {
    if (state.status == ViewStatus.initial ||
        state.status == ViewStatus.loading) {
      return const LoadingStateView(message: 'Carregando extrato...');
    }

    if (state.status == ViewStatus.error ||
        state.status == ViewStatus.offline) {
      return ErrorStateView(
        message: state.failure?.message ?? 'Erro ao carregar o extrato.',
        isOffline: state.status == ViewStatus.offline,
        onRetry: vm.refresh,
      );
    }

    if (state.status == ViewStatus.empty || state.groupedItems.isEmpty) {
      return EmptyStateView(
        title: 'Nenhuma transação encontrada',
        description: state.filter.isDefault
            ? 'Ainda não há movimentações registradas.'
            : 'Tente ajustar ou limpar os filtros aplicados.',
        actionLabel: state.filter.isDefault ? 'Atualizar' : 'Limpar filtros',
        onAction: state.filter.isDefault ? vm.refresh : vm.clearFilters,
      );
    }

    final itemCount = state.groupedItems.length + 1;

    return RefreshIndicator(
      onRefresh: vm.refresh,
      child: ListView.builder(
        key: const Key('statement_list_view'),
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: itemCount,
        itemBuilder: (context, index) {
          if (index == state.groupedItems.length) {
            return _PaginationFooter(
              isLoadingMore: state.isLoadingMore,
              hasMore: state.hasMore,
              totalCount: state.totalCount,
            );
          }

          final item = state.groupedItems[index];
          return switch (item) {
            StatementDateHeaderItem(:final localDate) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
              child: Text(
                BrlFormatter.formatDayHeader(localDate),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            StatementTransactionItem(:final transaction) => TransactionTile(
              transaction: transaction,
              onTap: () {
                if (_scrollController.hasClients) {
                  vm.saveScrollOffset(_scrollController.offset);
                }
                unawaited(
                  Navigator.pushNamed(
                    context,
                    AppRoutes.transactionDetail,
                    arguments: transaction.id,
                  ),
                );
              },
            ),
          };
        },
      ),
    );
  }
}

class _PaginationFooter extends StatelessWidget {
  const _PaginationFooter({
    required this.isLoadingMore,
    required this.hasMore,
    required this.totalCount,
  });

  final bool isLoadingMore;
  final bool hasMore;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    if (isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (!hasMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Text(
            'Exibindo todas as $totalCount movimentações',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
    return const SizedBox(height: 16);
  }
}
