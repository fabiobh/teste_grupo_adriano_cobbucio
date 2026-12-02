import 'package:flutter/material.dart';

import '../../../../core/formatting/brl_formatter.dart';
import '../../../../domain/entities/transaction_enums.dart';
import '../../../../domain/entities/transaction_filter.dart';

/// Combined search + type + status + period filter bar for the statement.
class StatementFilterBar extends StatefulWidget {
  const StatementFilterBar({
    super.key,
    required this.filter,
    required this.onSearchChanged,
    required this.onTypeSelected,
    required this.onStatusSelected,
    required this.onPeriodSelected,
    required this.onCustomRangeSelected,
    required this.onClearFilters,
  });

  final TransactionFilter filter;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<TransactionType?> onTypeSelected;
  final ValueChanged<TransactionStatus?> onStatusSelected;
  final ValueChanged<PeriodPreset> onPeriodSelected;
  final ValueChanged<DateRangeLocal> onCustomRangeSelected;
  final VoidCallback onClearFilters;

  @override
  State<StatementFilterBar> createState() => _StatementFilterBarState();
}

class _StatementFilterBarState extends State<StatementFilterBar> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.filter.searchQuery);
  }

  @override
  void didUpdateWidget(covariant StatementFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.filter.searchQuery.isEmpty &&
        _searchController.text.isNotEmpty) {
      _searchController.clear();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickCustomDateRange() async {
    final now = DateTime.now();
    final initialStart =
        widget.filter.customRange?.startLocal ??
        now.subtract(const Duration(days: 14));
    final initialEnd = widget.filter.customRange?.endLocal ?? now;

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: DateTimeRange(start: initialStart, end: initialEnd),
      locale: const Locale('pt', 'BR'),
      helpText: 'Selecionar período',
      saveText: 'Aplicar',
    );
    if (picked != null && mounted) {
      widget.onCustomRangeSelected(
        DateRangeLocal(startLocal: picked.start, endLocal: picked.end),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filter = widget.filter;

    return Material(
      color: theme.colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: TextField(
              key: const Key('statement_search_field'),
              controller: _searchController,
              maxLength: TransactionFilter.maxSearchLength,
              textInputAction: TextInputAction.search,
              onChanged: widget.onSearchChanged,
              decoration: InputDecoration(
                counterText: '',
                hintText: 'Buscar por descrição, ativo ou contraparte...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Limpar busca',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchController.clear();
                          widget.onSearchChanged('');
                          setState(() {});
                        },
                      )
                    : null,
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: <Widget>[
                _TypeFilterChip(
                  selected: filter.type,
                  onSelected: widget.onTypeSelected,
                ),
                const SizedBox(width: 8),
                _StatusFilterChip(
                  selected: filter.status,
                  onSelected: widget.onStatusSelected,
                ),
                const SizedBox(width: 8),
                _PeriodFilterChip(
                  selected: filter.period,
                  customRange: filter.customRange,
                  onSelected: (preset) {
                    if (preset == PeriodPreset.custom) {
                      _pickCustomDateRange();
                    } else {
                      widget.onPeriodSelected(preset);
                    }
                  },
                ),
                if (!filter.isDefault) ...<Widget>[
                  const SizedBox(width: 8),
                  ActionChip(
                    key: const Key('clear_filters_chip'),
                    avatar: const Icon(Icons.filter_alt_off_outlined, size: 16),
                    label: Text('Limpar (${filter.activeFilterCount})'),
                    onPressed: () {
                      _searchController.clear();
                      widget.onClearFilters();
                    },
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
        ],
      ),
    );
  }
}

class _TypeFilterChip extends StatelessWidget {
  const _TypeFilterChip({required this.selected, required this.onSelected});

  final TransactionType? selected;
  final ValueChanged<TransactionType?> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      key: const Key('type_filter_menu'),
      onSelected: (value) {
        if (value == 'all') {
          onSelected(null);
        } else {
          onSelected(TransactionType.values.byName(value));
        }
      },
      itemBuilder: (_) => <PopupMenuEntry<String>>[
        const PopupMenuItem<String>(
          value: 'all',
          child: Text('Todos os tipos'),
        ),
        const PopupMenuItem<String>(value: 'credit', child: Text('Entradas')),
        const PopupMenuItem<String>(value: 'debit', child: Text('Saídas')),
      ],
      child: InputChip(
        label: Text(
          selected == null ? 'Tipo: Todos' : 'Tipo: ${selected!.label}',
        ),
        selected: selected != null,
        onPressed: null,
        avatar: const Icon(Icons.swap_vert_rounded, size: 16),
      ),
    );
  }
}

class _StatusFilterChip extends StatelessWidget {
  const _StatusFilterChip({required this.selected, required this.onSelected});

  final TransactionStatus? selected;
  final ValueChanged<TransactionStatus?> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      key: const Key('status_filter_menu'),
      onSelected: (value) {
        if (value == 'all') {
          onSelected(null);
        } else {
          onSelected(TransactionStatus.values.byName(value));
        }
      },
      itemBuilder: (_) => <PopupMenuEntry<String>>[
        const PopupMenuItem<String>(
          value: 'all',
          child: Text('Todos os status'),
        ),
        ...TransactionStatus.values.map(
          (status) => PopupMenuItem<String>(
            value: status.name,
            child: Text(status.label),
          ),
        ),
      ],
      child: InputChip(
        label: Text(
          selected == null ? 'Status: Todos' : 'Status: ${selected!.label}',
        ),
        selected: selected != null,
        onPressed: null,
        avatar: const Icon(Icons.verified_outlined, size: 16),
      ),
    );
  }
}

class _PeriodFilterChip extends StatelessWidget {
  const _PeriodFilterChip({
    required this.selected,
    required this.customRange,
    required this.onSelected,
  });

  final PeriodPreset selected;
  final DateRangeLocal? customRange;
  final ValueChanged<PeriodPreset> onSelected;

  @override
  Widget build(BuildContext context) {
    final String label;
    if (selected == PeriodPreset.custom && customRange != null) {
      final start = BrlFormatter.formatDateLocal(
        customRange!.startLocal.toUtc(),
        toLocal: (d) => customRange!.startLocal,
      );
      final end = BrlFormatter.formatDateLocal(
        customRange!.endLocal.toUtc(),
        toLocal: (d) => customRange!.endLocal,
      );
      label = '$start - $end';
    } else {
      label = 'Período: ${selected.label}';
    }

    return PopupMenuButton<PeriodPreset>(
      key: const Key('period_filter_menu'),
      onSelected: onSelected,
      itemBuilder: (_) => PeriodPreset.values
          .map(
            (preset) => PopupMenuItem<PeriodPreset>(
              value: preset,
              child: Text(preset.label),
            ),
          )
          .toList(growable: false),
      child: InputChip(
        label: Text(label),
        selected: selected != PeriodPreset.last30Days,
        onPressed: null,
        avatar: const Icon(Icons.date_range_rounded, size: 16),
      ),
    );
  }
}
