import 'package:flutter/material.dart';
import 'package:graphify/graphify.dart';

import 'project_compliance.dart';
import 'viewmodels/compliance_view_model.dart';

/// Pantalla que resume, con gráficas de Graphify (Apache ECharts), cuántos
/// puntos de la guía técnica están cumplidos, parciales o pendientes.
class ComplianceScreen extends StatefulWidget {
  const ComplianceScreen({super.key});

  @override
  State<ComplianceScreen> createState() => _ComplianceScreenState();
}

class _ComplianceScreenState extends State<ComplianceScreen> {
  late final GraphifyController _totalsController;
  late final GraphifyController _categoryController;
  late final ComplianceViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = ComplianceViewModel();
    _totalsController = GraphifyController();
    _categoryController = GraphifyController();
  }

  @override
  void dispose() {
    _totalsController.dispose();
    _categoryController.dispose();
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    final theme = Theme.of(context);
    final total = _vm.total;
    final cumplido = _vm.countFor(ComplianceStatus.cumplido);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'Cumplimiento de la guía',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Revisión de los $total puntos de la Guía Técnica de Arquitectura y '
          'Desarrollo Móvil (Flutter) contra el código actual del proyecto.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 4),
        Text(
          'Última revisión: ${_vm.lastReviewed}.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _SummaryChip(
              label: 'Cumplidos',
              value: cumplido,
              color: ComplianceStatus.cumplido.color,
            ),
            _SummaryChip(
              label: 'Parciales',
              value: _vm.countFor(ComplianceStatus.parcial),
              color: ComplianceStatus.parcial.color,
            ),
            _SummaryChip(
              label: 'Pendientes',
              value: _vm.countFor(ComplianceStatus.pendiente),
              color: ComplianceStatus.pendiente.color,
            ),
            _SummaryChip(
              label: 'Avance',
              value: _vm.compliancePercent,
              suffix: '%',
              color: '#03BBD7',
            ),
          ],
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 980;
            final distribution = _ChartCard(
              title: 'Distribución general',
              subtitle: 'Puntos por estado de cumplimiento.',
              height: 320,
              child: GraphifyView(
                controller: _totalsController,
                initialOptions: _distributionOptions(theme),
              ),
            );
            final categories = _ChartCard(
              title: 'Avance por sección',
              subtitle: 'Estado de cada bloque de la guía.',
              height: 360,
              child: GraphifyView(
                controller: _categoryController,
                initialOptions: _categoryOptions(theme),
              ),
            );
            if (!wide) {
              return Column(
                children: [
                  distribution,
                  const SizedBox(height: 16),
                  categories,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: distribution),
                const SizedBox(width: 16),
                Expanded(child: categories),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        for (final category in _vm.categories) ...[
          _CategoryCard(category: category, items: _vm.itemsFor(category)),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Map<String, dynamic> _distributionOptions(ThemeData theme) {
    final totals = _vm.totals;
    final textColor = _hex(theme.colorScheme.onSurface);
    final border = _hex(theme.colorScheme.surface);

    return {
      'backgroundColor': 'transparent',
      'tooltip': {'trigger': 'item'},
      'legend': {
        'bottom': 0,
        'textStyle': {'color': textColor},
      },
      'series': [
        {
          'name': 'Estado',
          'type': 'pie',
          'radius': ['46%', '72%'],
          'center': ['50%', '46%'],
          'avoidLabelOverlap': true,
          'itemStyle': {
            'borderRadius': 8,
            'borderColor': border,
            'borderWidth': 2,
          },
          'label': {'show': false},
          'emphasis': {
            'label': {'show': true, 'fontWeight': 'bold', 'color': textColor},
          },
          'data': [
            for (final status in ComplianceStatus.values)
              {
                'value': totals[status] ?? 0,
                'name': status.label,
                'itemStyle': {'color': status.color},
              },
          ],
        },
      ],
    };
  }

  Map<String, dynamic> _categoryOptions(ThemeData theme) {
    final byCategory = _vm.byCategory;
    final categories = _vm.categories;
    final textColor = _hex(theme.colorScheme.onSurface);
    final gridColor = _hex(theme.colorScheme.outline.withValues(alpha: 0.35));

    return {
      'backgroundColor': 'transparent',
      'tooltip': {
        'trigger': 'axis',
        'axisPointer': {'type': 'shadow'},
      },
      'legend': {
        'top': 0,
        'textStyle': {'color': textColor},
      },
      'grid': {
        'left': 8,
        'right': 20,
        'bottom': 8,
        'top': 42,
        'containLabel': true,
      },
      'xAxis': {
        'type': 'value',
        'minInterval': 1,
        'axisLabel': {'color': textColor},
        'splitLine': {
          'lineStyle': {'color': gridColor},
        },
      },
      'yAxis': {
        'type': 'category',
        'data': categories,
        'axisLabel': {'color': textColor},
        'axisLine': {
          'lineStyle': {'color': gridColor},
        },
      },
      'series': [
        for (final status in ComplianceStatus.values)
          {
            'name': status.label,
            'type': 'bar',
            'stack': 'total',
            'barMaxWidth': 22,
            'itemStyle': {'color': status.color},
            'data': [
              for (final category in categories)
                byCategory[category]?[status] ?? 0,
            ],
          },
      ],
    };
  }

  String _hex(Color color) {
    final value = color.toARGB32() & 0xFFFFFF;
    return '#${value.toRadixString(16).padLeft(6, '0')}';
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.label,
    required this.value,
    required this.color,
    this.suffix = '',
  });

  final String label;
  final int value;
  final String suffix;
  final String color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Color(int.parse('FF${color.substring(1)}', radix: 16))
            .withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: Color(int.parse('FF${color.substring(1)}', radix: 16)),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$label: $value$suffix',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.height,
    required this.child,
  });

  final String title;
  final String subtitle;
  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(subtitle, style: theme.textTheme.bodySmall),
            const SizedBox(height: 10),
            SizedBox(height: height, child: child),
          ],
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category, required this.items});

  final String category;
  final List<ComplianceItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              category,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: Color(
                            int.parse(
                              'FF${item.status.color.substring(1)}',
                              radix: 16,
                            ),
                          ),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(item.evidence, style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    _StatusBadge(status: item.status),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final ComplianceStatus status;

  @override
  Widget build(BuildContext context) {
    final color = Color(int.parse('FF${status.color.substring(1)}', radix: 16));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.w800),
      ),
    );
  }
}
