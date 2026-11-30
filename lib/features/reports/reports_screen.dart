import 'package:flutter/material.dart';
import 'package:graphify/graphify.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import '../commerce/commerce_models.dart';
import 'reports_demo_data.dart';
import 'reports_models.dart';
import 'reports_repository.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({
    required this.api,
    required this.token,
    required this.isDemo,
    required this.permissions,
    super.key,
  });

  final ApiClient api;
  final String? token;
  final bool isDemo;
  final Set<String> permissions;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late final ReportsRepository _repository;
  late DateTime _from;
  late DateTime _to;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 6, vsync: this);
    _repository = ReportsRepository(api: widget.api, token: widget.token);
    final now = DateTime.now();
    _to = now;
    _from = DateTime(now.year, now.month, 1);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _setRange(DateTime from, DateTime to) {
    setState(() {
      _from = from;
      _to = to;
    });
  }

  Future<void> _pickRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (range != null) _setRange(range.start, range.end);
  }

  String get _rangeLabel {
    String format(DateTime date) =>
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
    return '${format(_from)} — ${format(_to)}';
  }

  String get _rangeKey =>
      '${_from.year}-${_from.month}-${_from.day}-'
      '${_to.year}-${_to.month}-${_to.day}';

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ChoiceChip(
                label: const Text('Hoy'),
                selected: _isToday,
                onSelected: (_) {
                  final now = DateTime.now();
                  _setRange(now, now);
                },
              ),
              ChoiceChip(
                label: const Text('Semana'),
                selected: false,
                onSelected: (_) {
                  final now = DateTime.now();
                  _setRange(now.subtract(const Duration(days: 6)), now);
                },
              ),
              ChoiceChip(
                label: const Text('Mes'),
                selected: false,
                onSelected: (_) {
                  final now = DateTime.now();
                  _setRange(DateTime(now.year, now.month, 1), now);
                },
              ),
              OutlinedButton.icon(
                onPressed: _pickRange,
                icon: const Icon(Icons.date_range_outlined),
                label: Text(_rangeLabel),
              ),
            ],
          ),
        ),
        Material(
          color: Theme.of(context).colorScheme.surface,
          child: TabBar(
            controller: _tabs,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: const [
              Tab(text: 'Resumen'),
              Tab(text: 'Productos'),
              Tab(text: 'Inventario'),
              Tab(text: 'Caja'),
              Tab(text: 'Cartera'),
              Tab(text: 'Compras'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              _SummaryTab(
                key: ValueKey('summary-$_rangeKey'),
                repository: _repository,
                isDemo: widget.isDemo,
                from: _from,
                to: _to,
              ),
              _ProductsTab(
                key: ValueKey('products-$_rangeKey'),
                repository: _repository,
                isDemo: widget.isDemo,
                from: _from,
                to: _to,
              ),
              _InventoryTab(repository: _repository, isDemo: widget.isDemo),
              _CashTab(
                key: ValueKey('cash-$_rangeKey'),
                repository: _repository,
                isDemo: widget.isDemo,
                from: _from,
                to: _to,
              ),
              _ReceivablesTab(repository: _repository, isDemo: widget.isDemo),
              _PurchasesTab(
                key: ValueKey('purchases-$_rangeKey'),
                repository: _repository,
                isDemo: widget.isDemo,
                from: _from,
                to: _to,
              ),
            ],
          ),
        ),
      ],
    );
  }

  bool get _isToday {
    final now = DateTime.now();
    return _from.year == now.year &&
        _from.month == now.month &&
        _from.day == now.day &&
        _to.year == now.year &&
        _to.month == now.month &&
        _to.day == now.day;
  }
}

class _SummaryTab extends StatefulWidget {
  const _SummaryTab({
    required this.repository,
    required this.isDemo,
    required this.from,
    required this.to,
    super.key,
  });

  final ReportsRepository repository;
  final bool isDemo;
  final DateTime from;
  final DateTime to;

  @override
  State<_SummaryTab> createState() => _SummaryTabState();
}

class _SummaryTabState extends State<_SummaryTab> {
  SalesSummaryReport? _summary;
  bool _loading = true;
  String? _error;
  GraphifyController? _chart;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _chart?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (widget.isDemo) {
      if (!mounted) return;
      setState(() {
        _summary = demoSalesSummary;
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final summary = await widget.repository.fetchSummary(
        widget.from,
        widget.to,
      );
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Map<String, dynamic> _chartOptions() {
    final summary = _summary!;
    return {
      'backgroundColor': 'transparent',
      'tooltip': {'trigger': 'axis'},
      'grid': {
        'left': 8,
        'right': 16,
        'bottom': 8,
        'top': 24,
        'containLabel': true,
      },
      'xAxis': {
        'type': 'category',
        'data': ['Ventas netas', 'CMV', 'Ganancia bruta'],
        'axisLabel': {'color': '#64748B'},
      },
      'yAxis': {
        'type': 'value',
        'axisLabel': {'color': '#64748B'},
        'splitLine': {
          'lineStyle': {'color': '#E2E8F0'},
        },
      },
      'series': [
        {
          'type': 'bar',
          'barMaxWidth': 54,
          'data': [
            {
              'value': summary.netSales,
              'itemStyle': {
                'color': '#03BBD7',
                'borderRadius': [8, 8, 0, 0],
              },
            },
            {
              'value': summary.costOfGoodsSold,
              'itemStyle': {
                'color': '#F59E0B',
                'borderRadius': [8, 8, 0, 0],
              },
            },
            {
              'value': summary.grossProfit,
              'itemStyle': {
                'color': '#22C55E',
                'borderRadius': [8, 8, 0, 0],
              },
            },
          ],
        },
      ],
    };
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return _ErrorState(message: _error!, onRetry: _load);
    }
    final summary = _summary!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                if (widget.isDemo)
                  _DemoBars(summary: summary)
                else ...[
                  SizedBox(
                    height: 250,
                    child: GraphifyView(
                      controller: _chart ??= GraphifyController(),
                      initialOptions: _chartOptions(),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _Metric(label: 'Ventas', value: money(summary.total)),
            _Metric(
              label: 'Ticket promedio',
              value: money(summary.averageTicket),
            ),
            _Metric(label: 'Devoluciones', value: money(summary.returnsTotal)),
            _Metric(label: 'Ventas netas', value: money(summary.netSales)),
            _Metric(
              label: 'Costo de venta',
              value: money(summary.costOfGoodsSold),
            ),
            _Metric(label: 'Ganancia bruta', value: money(summary.grossProfit)),
            _Metric(
              label: 'Margen bruto',
              value: '${summary.grossMarginPercent.toStringAsFixed(1)}%',
            ),
            _Metric(label: 'Operaciones', value: '${summary.salesCount}'),
          ],
        ),
      ],
    );
  }
}

class _DemoBars extends StatelessWidget {
  const _DemoBars({required this.summary});

  final SalesSummaryReport summary;

  @override
  Widget build(BuildContext context) {
    final values = [
      summary.netSales,
      summary.costOfGoodsSold,
      summary.grossProfit,
    ];
    final max = values.reduce((a, b) => a > b ? a : b);
    const labels = ['Ventas netas', 'CMV', 'Ganancia'];
    const colors = [
      PoslyColors.turquoise,
      Color(0xFFF59E0B),
      Color(0xFF22C55E),
    ];
    return SizedBox(
      height: 220,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var index = 0; index < values.length; index++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      money(values[index]),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: max == 0 ? 0.02 : values[index] / max,
                          child: Container(
                            decoration: BoxDecoration(
                              color: colors[index],
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(labels[index], style: const TextStyle(fontSize: 11)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProductsTab extends StatefulWidget {
  const _ProductsTab({
    required this.repository,
    required this.isDemo,
    required this.from,
    required this.to,
    super.key,
  });

  final ReportsRepository repository;
  final bool isDemo;
  final DateTime from;
  final DateTime to;

  @override
  State<_ProductsTab> createState() => _ProductsTabState();
}

class _ProductsTabState extends State<_ProductsTab> {
  List<ProductReportRow> _rows = const <ProductReportRow>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.isDemo) {
      if (!mounted) return;
      setState(() {
        _rows = demoProductReport;
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await widget.repository.fetchProducts(
        widget.from,
        widget.to,
      );
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return _ErrorState(message: _error!, onRetry: _load);
    if (_rows.isEmpty) {
      return const Center(
        child: Text('No hay ventas de productos en el periodo.'),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _rows.length,
      separatorBuilder: (_, _) => const SizedBox(height: 6),
      itemBuilder: (context, index) {
        final row = _rows[index];
        return Card(
          child: ListTile(
            title: Text(
              row.productName,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              '${row.units.toStringAsFixed(0)} unidades · '
              'Margen ${row.marginPercent.toStringAsFixed(1)}%',
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  money(row.revenue),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  'Ganancia ${money(row.margin)}',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _InventoryTab extends StatefulWidget {
  const _InventoryTab({required this.repository, required this.isDemo});

  final ReportsRepository repository;
  final bool isDemo;

  @override
  State<_InventoryTab> createState() => _InventoryTabState();
}

class _InventoryTabState extends State<_InventoryTab> {
  InventoryReport? _report;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.isDemo) {
      if (!mounted) return;
      setState(() {
        _report = demoInventoryReport;
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final report = await widget.repository.fetchInventory();
      if (!mounted) return;
      setState(() {
        _report = report;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return _ErrorState(message: _error!, onRetry: _load);
    final report = _report!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _Metric(label: 'Productos', value: '${report.items}'),
            _Metric(
              label: 'Valor a costo',
              value: money(report.inventoryValue),
            ),
            _Metric(label: 'Bajos', value: '${report.lowStock}'),
            _Metric(label: 'Agotados', value: '${report.outOfStock}'),
          ],
        ),
      ],
    );
  }
}

class _CashTab extends StatefulWidget {
  const _CashTab({
    required this.repository,
    required this.isDemo,
    required this.from,
    required this.to,
    super.key,
  });

  final ReportsRepository repository;
  final bool isDemo;
  final DateTime from;
  final DateTime to;

  @override
  State<_CashTab> createState() => _CashTabState();
}

class _CashTabState extends State<_CashTab> {
  CashReport? _report;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.isDemo) {
      if (!mounted) return;
      setState(() {
        _report = demoCashReport;
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final report = await widget.repository.fetchCash(widget.from, widget.to);
      if (!mounted) return;
      setState(() {
        _report = report;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return _ErrorState(message: _error!, onRetry: _load);
    final report = _report!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _Metric(label: 'Sesiones', value: '${report.sessions}'),
            _Metric(label: 'Fondo inicial', value: money(report.openingTotal)),
            _Metric(label: 'Esperado', value: money(report.expectedTotal)),
            _Metric(label: 'Contado', value: money(report.countedTotal)),
            _Metric(label: 'Diferencia', value: money(report.differenceTotal)),
          ],
        ),
      ],
    );
  }
}

class _ReceivablesTab extends StatefulWidget {
  const _ReceivablesTab({required this.repository, required this.isDemo});

  final ReportsRepository repository;
  final bool isDemo;

  @override
  State<_ReceivablesTab> createState() => _ReceivablesTabState();
}

class _ReceivablesTabState extends State<_ReceivablesTab> {
  ReceivablesReport? _report;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.isDemo) {
      if (!mounted) return;
      setState(() {
        _report = demoReceivablesReport;
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final report = await widget.repository.fetchReceivables();
      if (!mounted) return;
      setState(() {
        _report = report;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return _ErrorState(message: _error!, onRetry: _load);
    final report = _report!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _Metric(
              label: 'Clientes con saldo',
              value: '${report.customersWithBalance}',
            ),
            _Metric(
              label: 'Cartera total',
              value: money(report.totalReceivable),
            ),
          ],
        ),
      ],
    );
  }
}

class _PurchasesTab extends StatefulWidget {
  const _PurchasesTab({
    required this.repository,
    required this.isDemo,
    required this.from,
    required this.to,
    super.key,
  });

  final ReportsRepository repository;
  final bool isDemo;
  final DateTime from;
  final DateTime to;

  @override
  State<_PurchasesTab> createState() => _PurchasesTabState();
}

class _PurchasesTabState extends State<_PurchasesTab> {
  PurchasesReport? _report;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.isDemo) {
      if (!mounted) return;
      setState(() {
        _report = demoPurchasesReport;
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final report = await widget.repository.fetchPurchases(
        widget.from,
        widget.to,
      );
      if (!mounted) return;
      setState(() {
        _report = report;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return _ErrorState(message: _error!, onRetry: _load);
    final report = _report!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _Metric(label: 'Compras', value: '${report.count}'),
            _Metric(label: 'Total', value: money(report.total)),
            _Metric(label: 'Pendiente', value: money(report.pendingTotal)),
          ],
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 170,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 40,
                color: PoslyColors.turquoise,
              ),
              const SizedBox(height: 10),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
