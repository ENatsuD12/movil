import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import '../catalog/catalog_repository.dart';
import '../commerce/commerce_models.dart';
import '../pos/pos_shared.dart';
import '../purchasing/purchasing_shared.dart';
import 'offline_demo_data.dart';
import 'offline_models.dart';
import 'offline_store.dart';
import 'offline_sync_service.dart';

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
  late final CatalogRepository _catalog;
  List<OfflineOperation> _operations = const <OfflineOperation>[];
  List<SyncConflict> _conflicts = const <SyncConflict>[];
  OfflineAllocation? _allocation;
  DeviceInfo? _device;
  bool _loading = true;
  String? _error;

  bool get _canAdjust =>
      !widget.isDemo && posCan(widget.permissions, 'inventory.adjust');
  bool get _canSell =>
      !widget.isDemo && posCan(widget.permissions, 'sales.create');

  @override
  void initState() {
    super.initState();
    _catalog = CatalogRepository(api: widget.api, token: widget.token);
    _refresh();
  }

  Future<void> _refresh() async {
    if (widget.isDemo) {
      if (!mounted) return;
      setState(() {
        _operations = demoOfflineOperations;
        _conflicts = demoOfflineConflicts;
        _allocation = demoOfflineAllocation;
        _device = const DeviceInfo(id: 'demo-device', name: 'Tablet demo');
        _loading = false;
      });
      return;
    }

    final sync = widget.sync;
    if (sync == null) {
      setState(() {
        _error = 'La sincronización no está inicializada.';
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      var conflicts = <SyncConflict>[];
      try {
        conflicts = await sync.fetchConflicts();
      } on ApiException {
        conflicts = <SyncConflict>[];
      }
      if (!mounted) return;
      setState(() {
        _operations = OfflineStore.operations();
        _conflicts = conflicts;
        _allocation = OfflineStore.allocation();
        _device = OfflineStore.device();
        _loading = false;
      });
      await sync.refreshCounts();
    } on StateError catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Future<void> _syncNow() async {
    final sync = widget.sync;
    if (sync == null || widget.isDemo) return;
    await sync.flush();
    await _refresh();
  }

  Future<void> _allocate() async {
    final sync = widget.sync;
    if (sync == null || !_canAdjust) return;

    final draft = await showDialog<_AllocationDraft>(
      context: context,
      builder: (context) =>
          _AllocationDialog(catalog: _catalog, isDemo: widget.isDemo),
    );
    if (draft == null) return;

    final allocation = await sync.ensureAllocation(
      items: draft.items,
      validMinutes: draft.validMinutes,
    );
    if (!mounted) return;
    if (allocation == null) {
      posSnack(
        context,
        'No se pudo crear la asignación. Revisa la conexión y el stock.',
        error: true,
      );
      return;
    }
    await _refresh();
  }

  Future<void> _release() async {
    final sync = widget.sync;
    if (sync == null || !_canAdjust) return;
    await sync.releaseAllocation();
    await _refresh();
  }

  Future<void> _retry(OfflineOperation operation) async {
    final sync = widget.sync;
    if (sync == null) return;
    await sync.retry(operation);
    await _refresh();
  }

  Future<void> _discard(OfflineOperation operation) async {
    await OfflineStore.deleteOperation(operation.id);
    await widget.sync?.refreshCounts();
    await _refresh();
  }

  Future<void> _resolve(SyncConflict conflict) async {
    if (!_canSell || widget.sync == null) return;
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

    if (save != true) return;
    try {
      await widget.sync!.resolveConflict(
        conflict.id,
        resolution: resolution,
        notes: notes.text,
      );
      await _refresh();
    } on ApiException catch (error) {
      if (mounted) posSnack(context, error.message, error: true);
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
                  onPressed: _refresh,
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
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _allocation?.isActive == true
                          ? Icons.cloud_done_outlined
                          : Icons.cloud_off_outlined,
                      color: _allocation?.isActive == true
                          ? const Color(0xFF22C55E)
                          : const Color(0xFFF59E0B),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _allocation?.isActive == true
                            ? 'Asignación offline activa'
                            : 'Sin asignación offline activa',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    if (widget.sync != null)
                      ValueListenableBuilder<bool>(
                        valueListenable: widget.sync!.online,
                        builder: (context, online, _) => Chip(
                          label: Text(online ? 'En línea' : 'Sin conexión'),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Dispositivo: ${_device?.name ?? 'No registrado'}'
                  '${_device == null ? '' : ' · ${_device!.id}'}',
                ),
                if (_allocation != null)
                  Text(
                    'Vigente hasta: ${posDate(_allocation!.validUntil)} · '
                    '${_allocation!.status}',
                  ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: widget.isDemo ? null : _syncNow,
                      icon: const Icon(Icons.sync_rounded),
                      label: const Text('Sincronizar ahora'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _canAdjust ? _allocate : null,
                      icon: const Icon(Icons.inventory_2_outlined),
                      label: const Text('Asignar stock'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _canAdjust && _allocation != null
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
        if (_allocation != null) ...[
          const SizedBox(height: 16),
          Text(
            'Stock asignado',
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          for (final item in _allocation!.items)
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
          'Operaciones pendientes (${_operations.length})',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        if (_operations.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('No hay operaciones pendientes.'),
            ),
          )
        else
          for (final operation in _operations)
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
                trailing: widget.isDemo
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
          'Conflictos (${_conflicts.length})',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        if (_conflicts.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('No hay conflictos pendientes.'),
            ),
          )
        else
          for (final conflict in _conflicts)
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
                trailing: _canSell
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
  const _AllocationDialog({required this.catalog, required this.isDemo});

  final CatalogRepository catalog;
  final bool isDemo;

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
    final product = await pickPurchasingProduct(
      context,
      repository: widget.catalog,
      isDemo: widget.isDemo,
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
