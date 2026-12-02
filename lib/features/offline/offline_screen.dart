import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import '../commerce/commerce_models.dart';
import '../pos/pos_shared.dart';
import 'offline_models.dart';
import 'offline_sync_service.dart';
import 'viewmodels/offline_view_model.dart';

class SyncScreen extends StatefulWidget {
  const SyncScreen({
    required this.api,
    required this.token,
    required this.isDemo,
    required this.permissions,
    this.sync,
    super.key,
  });

  final ApiClient api;
  final String? token;
  final bool isDemo;
  final Set<String> permissions;
  final OfflineSyncService? sync;

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  late final OfflineViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = OfflineViewModel(
      api: widget.api,
      token: widget.token,
      isDemo: widget.isDemo,
      permissions: widget.permissions,
      sync: widget.sync,
    );
    _vm.refresh();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  Future<void> _allocate() async {
    if (!_vm.canAdjust) return;

    final draft = await showDialog<_AllocationDraft>(
      context: context,
      builder: (context) => _AllocationDialog(onSearch: _vm.searchProducts),
    );
    if (draft == null) return;

    final created = await _vm.allocateStock(
      items: draft.items,
      validMinutes: draft.validMinutes,
    );
    if (!mounted || created) return;
    posSnack(
      context,
      'No se pudo crear la asignación. Revisa la conexión y el stock.',
      error: true,
    );
  }

  Future<void> _release() => _vm.releaseAllocation();

  Future<void> _retry(OfflineOperation operation) => _vm.retry(operation);

  Future<void> _discard(OfflineOperation operation) => _vm.discard(operation);

  Future<void> _resolve(SyncConflict conflict) async {
    if (!_vm.canSell) return;
    var resolution = 'use_server';
    final notes = TextEditingController();

    final save = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Resolver conflicto'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  conflict.details['message']?.toString() ??
                      conflict.type.replaceAll('_', ' '),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: resolution,
                  decoration: const InputDecoration(labelText: 'Resolución'),
                  items: const [
                    DropdownMenuItem(
                      value: 'use_server',
                      child: Text('Usar datos del servidor'),
                    ),
                    DropdownMenuItem(
                      value: 'use_client',
                      child: Text('Reintentar operación del cliente'),
                    ),
                    DropdownMenuItem(
                      value: 'manual',
                      child: Text('Resolver manualmente'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => resolution = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notes,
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
              child: const Text('Resolver'),
            ),
          ],
        ),
      ),
    );

    final notesText = notes.text;
    notes.dispose();

    if (save != true) return;
    final resolved = await _vm.resolveConflict(
      conflict,
      resolution: resolution,
      notes: notesText,
    );
    if (!mounted || resolved) return;
    posSnack(
      context,
      _vm.error ?? 'No se pudo resolver el conflicto.',
      error: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (_vm.loading) return const Center(child: CircularProgressIndicator());
    if (_vm.error != null) {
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
                Text(_vm.error!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _vm.refresh,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final allocation = _vm.allocation;
    final device = _vm.device;
    final operations = _vm.operations;
    final conflicts = _vm.conflicts;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      allocation?.isActive == true
                          ? Icons.cloud_done_outlined
                          : Icons.cloud_off_outlined,
                      color: allocation?.isActive == true
                          ? const Color(0xFF22C55E)
                          : const Color(0xFFF59E0B),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        allocation?.isActive == true
                            ? 'Asignación offline activa'
                            : 'Sin asignación offline activa',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    if (_vm.hasSync)
                      Chip(
                        label: Text(_vm.online ? 'En línea' : 'Sin conexión'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Dispositivo: ${device?.name ?? 'No registrado'}'
                  '${device == null ? '' : ' · ${device.id}'}',
                ),
                if (allocation != null)
                  Text(
                    'Vigente hasta: ${posDate(allocation.validUntil)} · '
                    '${allocation.status}',
                  ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: _vm.canSyncNow ? _vm.syncNow : null,
                      icon: const Icon(Icons.sync_rounded),
                      label: const Text('Sincronizar ahora'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _vm.canAdjust ? _allocate : null,
                      icon: const Icon(Icons.inventory_2_outlined),
                      label: const Text('Asignar stock'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _vm.canAdjust && allocation != null
                          ? _release
                          : null,
                      icon: const Icon(Icons.lock_open_rounded),
                      label: const Text('Liberar asignación'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (allocation != null) ...[
          const SizedBox(height: 16),
          Text(
            'Stock asignado',
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          for (final item in allocation.items)
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                dense: true,
                title: Text(item.name),
                subtitle: Text(
                  'Asignado ${item.allocated.toStringAsFixed(0)} · '
                  'Consumido ${item.consumed.toStringAsFixed(0)} · '
                  'Disponible ${item.available.toStringAsFixed(0)}',
                ),
              ),
            ),
        ],
        const SizedBox(height: 20),
        Text(
          'Operaciones pendientes (${operations.length})',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        if (operations.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('No hay operaciones pendientes.'),
            ),
          )
        else
          for (final operation in operations)
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                leading: Icon(
                  operation.isConflict
                      ? Icons.warning_amber_rounded
                      : Icons.cloud_upload_outlined,
                  color: operation.isConflict
                      ? const Color(0xFFF59E0B)
                      : PoslyColors.turquoise,
                ),
                title: Text(
                  '${operation.type} · ${operation.status}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${posDate(operation.createdAt)}'
                  '${operation.error == null ? '' : '\n${operation.error}'}',
                ),
                isThreeLine: operation.error != null,
                trailing: _vm.isDemo
                    ? null
                    : PopupMenuButton<String>(
                        tooltip: 'Acciones',
                        onSelected: (value) {
                          if (value == 'retry') _retry(operation);
                          if (value == 'discard') _discard(operation);
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: 'retry',
                            child: Text('Reintentar'),
                          ),
                          PopupMenuItem(
                            value: 'discard',
                            child: Text('Descartar'),
                          ),
                        ],
                      ),
              ),
            ),
        const SizedBox(height: 20),
        Text(
          'Conflictos (${conflicts.length})',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        if (conflicts.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('No hay conflictos pendientes.'),
            ),
          )
        else
          for (final conflict in conflicts)
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                leading: const Icon(
                  Icons.warning_amber_rounded,
                  color: Color(0xFFEF4444),
                ),
                title: Text(
                  conflict.type.replaceAll('_', ' '),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  conflict.details['message']?.toString() ??
                      'Operación ${conflict.operationId}',
                ),
                trailing: _vm.canSell
                    ? TextButton(
                        onPressed: () => _resolve(conflict),
                        child: const Text('Resolver'),
                      )
                    : null,
              ),
            ),
      ],
    );
  }
}

class _AllocationDraft {
  const _AllocationDraft({required this.items, required this.validMinutes});

  final List<Map<String, Object?>> items;
  final int validMinutes;
}

class _AllocationLine {
  _AllocationLine(this.product);

  final ProductOption product;
  final TextEditingController quantity = TextEditingController(text: '1');
}

class _AllocationDialog extends StatefulWidget {
  const _AllocationDialog({required this.onSearch});

  final Future<List<ProductOption>> Function(String search) onSearch;

  @override
  State<_AllocationDialog> createState() => _AllocationDialogState();
}

class _AllocationDialogState extends State<_AllocationDialog> {
  final List<_AllocationLine> _lines = <_AllocationLine>[];
  final _minutes = TextEditingController(text: '60');

  @override
  void dispose() {
    for (final line in _lines) {
      line.quantity.dispose();
    }
    _minutes.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final product = await showDialog<ProductOption>(
      context: context,
      builder: (context) => _ProductPickerDialog(onSearch: widget.onSearch),
    );
    if (product == null) return;
    setState(() => _lines.add(_AllocationLine(product)));
  }

  void _submit() {
    final items = <Map<String, Object?>>[];
    for (final line in _lines) {
      final quantity = double.tryParse(
        line.quantity.text.trim().replaceAll(',', '.'),
      );
      if (quantity != null && quantity > 0) {
        items.add({
          'product_id': line.product.id,
          'quantity': quantity.toString(),
        });
      }
    }
    if (items.isEmpty) {
      posSnack(context, 'Agrega al menos un producto con cantidad.');
      return;
    }
    Navigator.pop(
      context,
      _AllocationDraft(
        items: items,
        validMinutes: int.tryParse(_minutes.text) ?? 60,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Asignar stock offline'),
      content: SizedBox(
        width: 520,
        height: 460,
        child: Column(
          children: [
            TextField(
              controller: _minutes,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Vigencia en minutos',
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${_lines.length} productos',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _add,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Agregar producto'),
                ),
              ],
            ),
            Expanded(
              child: ListView.builder(
                itemCount: _lines.length,
                itemBuilder: (context, index) {
                  final line = _lines[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(child: Text(line.product.name)),
                        SizedBox(
                          width: 110,
                          child: TextField(
                            controller: line.quantity,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Cantidad',
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            setState(() {
                              _lines.removeAt(index);
                              line.quantity.dispose();
                            });
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Asignar')),
      ],
    );
  }
}

class _ProductPickerDialog extends StatefulWidget {
  const _ProductPickerDialog({required this.onSearch});

  final Future<List<ProductOption>> Function(String search) onSearch;

  @override
  State<_ProductPickerDialog> createState() => _ProductPickerDialogState();
}

class _ProductPickerDialogState extends State<_ProductPickerDialog> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<ProductOption> _products = const <ProductOption>[];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load([String search = '']) async {
    setState(() => _loading = true);
    final products = await widget.onSearch(search);
    if (!mounted) return;
    setState(() {
      _products = products;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Seleccionar producto'),
      content: SizedBox(
        width: 480,
        height: 420,
        child: Column(
          children: [
            TextField(
              controller: _search,
              onChanged: (_) {
                _debounce?.cancel();
                _debounce = Timer(
                  const Duration(milliseconds: 300),
                  () => _load(_search.text),
                );
              },
              decoration: const InputDecoration(
                labelText: 'Buscar',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      itemCount: _products.length,
                      itemBuilder: (context, index) {
                        final product = _products[index];
                        return ListTile(
                          title: Text(product.name),
                          subtitle: Text(
                            [
                              if (product.sku != null) product.sku!,
                              money(product.price),
                            ].join(' · '),
                          ),
                          onTap: () => Navigator.pop(context, product),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
      ],
    );
  }
}
