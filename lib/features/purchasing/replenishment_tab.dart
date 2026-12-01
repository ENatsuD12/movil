import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import '../commerce/commerce_models.dart';
import 'purchasing_demo_data.dart';
import 'purchasing_models.dart';
import 'purchasing_repository.dart';
import 'purchasing_shared.dart';

class ReplenishmentTab extends StatefulWidget {
  const ReplenishmentTab({
    required this.repository,
    required this.isDemo,
    required this.permissions,
    super.key,
  });

  final PurchasingRepository repository;
  final bool isDemo;
  final Set<String> permissions;

  @override
  State<ReplenishmentTab> createState() => _ReplenishmentTabState();
}

class _ReplenishmentTabState extends State<ReplenishmentTab> {
  List<MissingProduct> _missing = const <MissingProduct>[];
  List<PurchaseListSummary> _lists = const <PurchaseListSummary>[];
  bool _loading = true;
  String? _error;

  bool get _canGenerate =>
      !widget.isDemo && purchasingCan(widget.permissions, 'purchases.create');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.isDemo) {
      if (!mounted) return;
      setState(() {
        _missing = demoMissing;
        _lists = demoPurchaseLists;
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final missing = await widget.repository.fetchMissing();
      final lists = await widget.repository.fetchPurchaseLists();
      if (!mounted) return;
      setState(() {
        _missing = missing;
        _lists = lists;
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

  Future<void> _generate() async {
    final analysis = TextEditingController(text: '30');
    final coverage = TextEditingController(text: '7');
    DateTime? targetDate;
    final notes = TextEditingController();

    final save = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Generar recomendaciones'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: analysis,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Días de análisis',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: coverage,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Días de cobertura',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (date != null) {
                      setDialogState(() => targetDate = date);
                    }
                  },
                  icon: const Icon(Icons.event_outlined),
                  label: Text(
                    targetDate == null
                        ? 'Fecha objetivo (opcional)'
                        : purchasingDate(targetDate),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notes,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Notas'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Generar'),
            ),
          ],
        ),
      ),
    );

    if (save != true) return;
    try {
      final result = await widget.repository.generateRecommendations(
        analysisDays: int.tryParse(analysis.text) ?? 30,
        coverageDays: int.tryParse(coverage.text) ?? 7,
        targetDate: targetDate,
        notes: notes.text,
      );
      await _load();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(result.listNumber),
          content: Text(
            'Productos sugeridos: ${result.itemsCount}\n'
            'Efectivo disponible: ${money(result.availableCash)}\n'
            'Análisis: ${result.analysisDays} días · '
            'Cobertura: ${result.coverageDays} días',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Entendido'),
            ),
          ],
        ),
      );
    } on ApiException catch (error) {
      if (mounted) purchasingSnack(context, error.message, error: true);
    }
  }

  Future<void> _openList(PurchaseListSummary list) async {
    if (widget.isDemo) {
      final detail = PurchaseListDetail(
        summary: list,
        items: demoPurchaseListItems,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => _PurchaseListDialog(
          repository: widget.repository,
          initial: detail,
          canDecide: false,
          onChange: _load,
        ),
      );
      return;
    }

    try {
      final detail = await widget.repository.fetchPurchaseList(list.id);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => _PurchaseListDialog(
          repository: widget.repository,
          initial: detail,
          canDecide: _canGenerate,
          onChange: _load,
        ),
      );
    } on ApiException catch (error) {
      if (mounted) purchasingSnack(context, error.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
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
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Reposición inteligente',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            FilledButton.icon(
              onPressed: _canGenerate ? _generate : null,
              icon: const Icon(Icons.auto_awesome_rounded),
              label: const Text('Generar recomendaciones'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Faltantes',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        if (_missing.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('No hay productos por debajo del mínimo.'),
            ),
          )
        else
          for (final product in _missing)
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                leading: Icon(
                  product.outOfStock
                      ? Icons.error_outline_rounded
                      : Icons.warning_amber_rounded,
                  color: product.outOfStock
                      ? const Color(0xFFEF4444)
                      : const Color(0xFFF59E0B),
                ),
                title: Text(
                  product.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Existencia ${product.onHand.toStringAsFixed(0)} · '
                  'Mínimo ${product.minimumStock.toStringAsFixed(0)}',
                ),
                trailing: Text(
                  'Faltan ${product.missingQuantity.toStringAsFixed(0)}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
        const SizedBox(height: 20),
        Text(
          'Listas de compra',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        if (_lists.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('Todavía no hay listas de compra.'),
            ),
          )
        else
          for (final list in _lists)
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                leading: const Icon(
                  Icons.checklist_rounded,
                  color: PoslyColors.turquoise,
                ),
                title: Text(
                  list.number,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${list.type} · ${list.status} · '
                  '${purchasingDate(list.createdAt)}',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _openList(list),
              ),
            ),
      ],
    );
  }
}

class _PurchaseListDialog extends StatefulWidget {
  const _PurchaseListDialog({
    required this.repository,
    required this.initial,
    required this.canDecide,
    required this.onChange,
  });

  final PurchasingRepository repository;
  final PurchaseListDetail initial;
  final bool canDecide;
  final VoidCallback onChange;

  @override
  State<_PurchaseListDialog> createState() => _PurchaseListDialogState();
}

class _PurchaseListDialogState extends State<_PurchaseListDialog> {
  late PurchaseListDetail _detail = widget.initial;
  bool _busy = false;

  Future<void> _reload() async {
    final detail = await widget.repository.fetchPurchaseList(
      _detail.summary.id,
    );
    if (!mounted) return;
    setState(() => _detail = detail);
    widget.onChange();
  }

  Future<void> _decide(PurchaseListItem item, String status) async {
    double? planned;
    double? purchased;
    String? reason;

    if (status == 'modified') {
      final quantity = TextEditingController(
        text: item.planned.toStringAsFixed(0),
      );
      final reasonController = TextEditingController();
      final save = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Modificar cantidad'),
          content: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: quantity,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Cantidad planificada',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonController,
                  decoration: const InputDecoration(labelText: 'Motivo'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Guardar'),
            ),
          ],
        ),
      );
      if (save != true) return;
      planned = double.tryParse(quantity.text.replaceAll(',', '.'));
      reason = reasonController.text;
    }

    if (status == 'purchased') {
      purchased = item.planned;
    }

    setState(() => _busy = true);
    try {
      await widget.repository.decideListItem(
        listId: _detail.summary.id,
        itemId: item.id,
        status: status,
        plannedQuantity: planned,
        purchasedQuantity: purchased,
        reason: reason,
      );
      await _reload();
    } on ApiException catch (error) {
      if (mounted) purchasingSnack(context, error.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_detail.summary.number),
      content: SizedBox(
        width: 560,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final item in _detail.items)
              Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  title: Text(
                    item.productName,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Sugerido ${item.recommended.toStringAsFixed(0)} · '
                    'Plan ${item.planned.toStringAsFixed(0)} · '
                    '${priorityLabel(item.priority)} · '
                    '${listItemStatusLabel(item.status)}',
                  ),
                  trailing: widget.canDecide
                      ? PopupMenuButton<String>(
                          tooltip: 'Decidir',
                          enabled: !_busy,
                          onSelected: (value) => _decide(item, value),
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'accepted',
                              child: Text('Aceptar'),
                            ),
                            PopupMenuItem(
                              value: 'modified',
                              child: Text('Modificar cantidad'),
                            ),
                            PopupMenuItem(
                              value: 'purchased',
                              child: Text('Marcar comprado'),
                            ),
                            PopupMenuItem(
                              value: 'postponed',
                              child: Text('Posponer'),
                            ),
                            PopupMenuItem(
                              value: 'cancelled',
                              child: Text('Cancelar'),
                            ),
                          ],
                        )
                      : Text(
                          item.estimatedTotal == null
                              ? '—'
                              : money(item.estimatedTotal!),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }
}
