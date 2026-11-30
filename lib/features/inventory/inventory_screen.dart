import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import '../catalog/catalog_repository.dart';
import '../commerce/commerce_models.dart';
import '../pos/pos_demo_data.dart';
import '../pos/pos_shared.dart';
import 'inventory_demo_data.dart';
import 'inventory_models.dart';
import 'inventory_repository.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({
    required this.api,
    required this.token,
    required this.isDemo,
    required this.permissions,
    this.currentBranchId,
    this.currentBranchName,
    super.key,
  });

  final ApiClient api;
  final String? token;
  final bool isDemo;
  final Set<String> permissions;
  final String? currentBranchId;
  final String? currentBranchName;

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late final InventoryRepository _repository;
  late final CatalogRepository _catalog;
  final _balanceSearch = TextEditingController();
  final _movementSearch = TextEditingController();
  Timer? _balanceDebounce;
  Timer? _movementDebounce;

  List<InventoryBalance> _balances = const <InventoryBalance>[];
  List<InventoryMovement> _movements = const <InventoryMovement>[];
  List<InventoryCountSummary> _counts = const <InventoryCountSummary>[];
  List<InventoryTransferSummary> _transfers =
      const <InventoryTransferSummary>[];
  List<BranchOption> _branches = const <BranchOption>[];
  bool _loading = true;
  String? _error;
  bool _lowOnly = false;
  bool _outOnly = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    _repository = InventoryRepository(api: widget.api, token: widget.token);
    _catalog = CatalogRepository(api: widget.api, token: widget.token);
    _loadAll();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _balanceDebounce?.cancel();
    _movementDebounce?.cancel();
    _balanceSearch.dispose();
    _movementSearch.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    if (widget.isDemo) {
      if (!mounted) return;
      setState(() {
        _balances = demoInventoryBalances;
        _movements = demoInventoryMovements;
        _counts = demoCounts;
        _transfers = demoTransfers;
        _branches = const [
          BranchOption(id: 'demo-centro', name: 'Sucursal Centro'),
          BranchOption(id: 'demo-norte', name: 'Sucursal Norte'),
        ];
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _safeList(_repository.fetchBalances()),
        _safeList(_repository.fetchMovements()),
        _safeList(_repository.fetchCounts()),
        _safeList(_repository.fetchTransfers()),
        _safeList(_repository.fetchBranches()),
      ]);
      if (!mounted) return;
      setState(() {
        _balances = results[0] as List<InventoryBalance>;
        _movements = results[1] as List<InventoryMovement>;
        _counts = results[2] as List<InventoryCountSummary>;
        _transfers = results[3] as List<InventoryTransferSummary>;
        _branches = results[4] as List<BranchOption>;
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

  Future<List<T>> _safeList<T>(Future<List<T>> future) async {
    try {
      return await future;
    } catch (_) {
      return <T>[];
    }
  }

  Future<void> _loadBalances() async {
    if (widget.isDemo) {
      final term = _balanceSearch.text.trim().toLowerCase();
      setState(() {
        _balances = demoInventoryBalances.where((balance) {
          final searchMatch =
              term.isEmpty ||
              balance.name.toLowerCase().contains(term) ||
              (balance.sku?.toLowerCase().contains(term) ?? false) ||
              (balance.barcode?.toLowerCase().contains(term) ?? false);
          final lowMatch = !_lowOnly || balance.isLow;
          final outMatch = !_outOnly || balance.isOut;
          return searchMatch && lowMatch && outMatch;
        }).toList();
      });
      return;
    }

    try {
      final balances = await _repository.fetchBalances(
        search: _balanceSearch.text,
        lowStock: _lowOnly,
        outOfStock: _outOnly,
      );
      if (!mounted) return;
      setState(() => _balances = balances);
    } on ApiException catch (error) {
      if (mounted) posSnack(context, error.message, error: true);
    }
  }

  Future<void> _loadMovements() async {
    if (widget.isDemo) {
      final term = _movementSearch.text.trim().toLowerCase();
      setState(() {
        _movements = demoInventoryMovements
            .where(
              (movement) =>
                  term.isEmpty ||
                  movement.productName.toLowerCase().contains(term),
            )
            .toList();
      });
      return;
    }
    try {
      final movements = await _repository.fetchMovements(
        search: _movementSearch.text,
      );
      if (!mounted) return;
      setState(() => _movements = movements);
    } on ApiException catch (error) {
      if (mounted) posSnack(context, error.message, error: true);
    }
  }

  bool _can(String permission) =>
      !widget.isDemo && posCan(widget.permissions, permission);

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
                  onPressed: _loadAll,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        if (widget.isDemo)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: PoslyColors.turquoise.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Modo demostración: los ajustes, mermas, conteos y '
              'transferencias no se guardan.',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        Material(
          color: Theme.of(context).colorScheme.surface,
          child: TabBar(
            controller: _tabs,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: const [
              Tab(icon: Icon(Icons.warehouse_outlined), text: 'Existencias'),
              Tab(icon: Icon(Icons.swap_vert_rounded), text: 'Movimientos'),
              Tab(icon: Icon(Icons.fact_check_outlined), text: 'Conteos'),
              Tab(
                icon: Icon(Icons.local_shipping_outlined),
                text: 'Transferencias',
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              _balancesTab(),
              _movementsTab(),
              _countsTab(),
              _transfersTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _balancesTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _balanceSearch,
                  onChanged: (_) {
                    _balanceDebounce?.cancel();
                    _balanceDebounce = Timer(
                      const Duration(milliseconds: 350),
                      _loadBalances,
                    );
                  },
                  decoration: const InputDecoration(
                    labelText: 'Buscar existencia',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Bajos'),
                selected: _lowOnly,
                onSelected: (value) {
                  setState(() => _lowOnly = value);
                  _loadBalances();
                },
              ),
              const SizedBox(width: 4),
              FilterChip(
                label: const Text('Agotados'),
                selected: _outOnly,
                onSelected: (value) {
                  setState(() => _outOnly = value);
                  _loadBalances();
                },
              ),
              const SizedBox(width: 4),
              IconButton.filledTonal(
                tooltip: 'Actualizar',
                onPressed: _loadBalances,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
        ),
        Expanded(
          child: _balances.isEmpty
              ? const Center(child: Text('No hay existencias para mostrar.'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: _balances.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final balance = _balances[index];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: PoslyColors.turquoise.withValues(
                            alpha: 0.14,
                          ),
                          child: const Icon(
                            Icons.inventory_2_outlined,
                            color: PoslyColors.turquoise,
                          ),
                        ),
                        title: Text(
                          balance.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          [
                            if (balance.sku != null) 'SKU ${balance.sku}',
                            'Mínimo ${balance.minimumStock.toStringAsFixed(0)}',
                          ].join(' · '),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  balance.onHand.toStringAsFixed(0),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                  ),
                                ),
                                if (balance.isOut)
                                  const Text(
                                    'Agotado',
                                    style: TextStyle(
                                      color: Color(0xFFEF4444),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  )
                                else if (balance.isLow)
                                  const Text(
                                    'Bajo',
                                    style: TextStyle(
                                      color: Color(0xFFF59E0B),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                              ],
                            ),
                            PopupMenuButton<String>(
                              tooltip: 'Acciones',
                              onSelected: (value) {
                                if (value == 'adjust') {
                                  _showAdjust(balance);
                                } else if (value == 'waste') {
                                  _showWaste(balance);
                                }
                              },
                              itemBuilder: (context) => [
                                if (_can('inventory.adjust'))
                                  const PopupMenuItem(
                                    value: 'adjust',
                                    child: Text('Ajustar existencia'),
                                  ),
                                if (_can('inventory.waste'))
                                  const PopupMenuItem(
                                    value: 'waste',
                                    child: Text('Registrar merma'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _movementsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _movementSearch,
                  onChanged: (_) {
                    _movementDebounce?.cancel();
                    _movementDebounce = Timer(
                      const Duration(milliseconds: 350),
                      _loadMovements,
                    );
                  },
                  decoration: const InputDecoration(
                    labelText: 'Buscar movimiento',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Actualizar',
                onPressed: _loadMovements,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
        ),
        Expanded(
          child: _movements.isEmpty
              ? const Center(child: Text('No hay movimientos para mostrar.'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: _movements.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final movement = _movements[index];
                    final positive = movement.delta >= 0;
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          positive
                              ? Icons.arrow_downward_rounded
                              : Icons.arrow_upward_rounded,
                          color: positive
                              ? const Color(0xFF22C55E)
                              : const Color(0xFFEF4444),
                        ),
                        title: Text(
                          movement.productName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          [
                            _movementLabel(movement.type),
                            if (movement.performedBy != null)
                              movement.performedBy!,
                            posDate(movement.occurredAt),
                          ].join(' · '),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              posAmount(movement.delta, sign: true),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: positive
                                    ? const Color(0xFF22C55E)
                                    : const Color(0xFFEF4444),
                              ),
                            ),
                            Text(
                              'Saldo ${movement.balanceAfter.toStringAsFixed(0)}',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _countsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Conteos físicos',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              FilledButton.icon(
                onPressed: _can('inventory.count') ? _createCount : null,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Nuevo conteo'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _counts.isEmpty
              ? const Center(child: Text('No hay conteos registrados.'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: _counts.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final count = _counts[index];
                    return Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.fact_check_outlined,
                          color: PoslyColors.turquoise,
                        ),
                        title: Text(
                          count.number,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${_statusLabel(count.status)} · '
                          '${posDate(count.createdAt)}',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _openCount(count),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _transfersTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Transferencias entre sucursales',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              FilledButton.icon(
                onPressed: _can('inventory.transfer') ? _createTransfer : null,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Nueva'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _transfers.isEmpty
              ? const Center(child: Text('No hay transferencias registradas.'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: _transfers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final transfer = _transfers[index];
                    return Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.local_shipping_outlined,
                          color: PoslyColors.turquoise,
                        ),
                        title: Text(
                          transfer.number,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${transfer.fromBranch ?? 'Origen'} → '
                          '${transfer.toBranch ?? 'Destino'} · '
                          '${_statusLabel(transfer.status)}',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _openTransfer(transfer),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  String _movementLabel(String type) => switch (type) {
    'sale_out' => 'Venta',
    'purchase_in' => 'Compra',
    'adjustment_in' => 'Ajuste entrada',
    'adjustment_out' => 'Ajuste salida',
    'waste_out' => 'Merma',
    'transfer_out' => 'Transferencia salida',
    'transfer_in' => 'Transferencia entrada',
    _ => type.replaceAll('_', ' '),
  };

  String _statusLabel(String status) => switch (status) {
    'draft' => 'Borrador',
    'sent' => 'Enviada',
    'received' => 'Recibida',
    'cancelled' => 'Cancelada',
    'approved' => 'Aprobado',
    _ => status,
  };

  Future<ProductOption?> _pickProduct() {
    return showDialog<ProductOption>(
      context: context,
      builder: (context) =>
          _ProductPickerDialog(repository: _catalog, isDemo: widget.isDemo),
    );
  }

  Future<void> _showAdjust(InventoryBalance balance) async {
    final draft = await showDialog<_AdjustDraft>(
      context: context,
      builder: (context) => _AdjustDialog(balance: balance),
    );
    if (draft == null) return;
    try {
      await _repository.adjust(
        productId: balance.productId,
        direction: draft.direction,
        quantity: draft.quantity,
        reason: draft.reason,
        unitCost: draft.unitCost,
      );
      await _loadBalances();
      await _loadMovements();
      if (mounted) posSnack(context, 'Existencia ajustada.');
    } on ApiException catch (error) {
      if (mounted) posSnack(context, error.message, error: true);
    }
  }

  Future<void> _showWaste(InventoryBalance balance) async {
    final draft = await showDialog<_WasteDraft>(
      context: context,
      builder: (context) => _WasteDialog(balance: balance),
    );
    if (draft == null) return;

    String? photoPath;
    if (draft.photoBytes != null && draft.photoName != null) {
      try {
        photoPath = await _repository.uploadWastePhoto(
          bytes: draft.photoBytes!,
          filename: draft.photoName!,
        );
      } on ApiException catch (error) {
        if (mounted) posSnack(context, error.message, error: true);
        return;
      }
    }

    try {
      await _repository.waste(
        productId: balance.productId,
        quantity: draft.quantity,
        reasonCode: draft.reasonCode,
        description: draft.description,
        photoPath: photoPath,
      );
      await _loadBalances();
      await _loadMovements();
      if (mounted) {
        posSnack(
          context,
          photoPath == null
              ? 'Merma registrada.'
              : 'Merma registrada con foto.',
        );
      }
    } on ApiException catch (error) {
      if (mounted) posSnack(context, error.message, error: true);
    }
  }

  Future<void> _createCount() async {
    final draft = await showDialog<_DocumentDraft>(
      context: context,
      builder: (context) => _DocumentDialog(
        title: 'Nuevo conteo físico',
        quantityLabel: 'Contada',
        onPickProduct: _pickProduct,
      ),
    );
    if (draft == null) return;
    try {
      await _repository.createCount(items: draft.items, notes: draft.notes);
      await _loadAll();
      if (mounted) posSnack(context, 'Conteo creado en borrador.');
    } on ApiException catch (error) {
      if (mounted) posSnack(context, error.message, error: true);
    }
  }

  Future<void> _openCount(InventoryCountSummary count) async {
    if (widget.isDemo) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(count.number),
          content: Text('Estado: ${_statusLabel(count.status)}'),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cerrar'),
            ),
          ],
        ),
      );
      return;
    }

    try {
      final detail = await _repository.fetchCount(count.id);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => _CountDetailDialog(
          repository: _repository,
          detail: detail,
          canManage: _can('inventory.count'),
          onChanged: _loadAll,
        ),
      );
    } on ApiException catch (error) {
      if (mounted) posSnack(context, error.message, error: true);
    }
  }

  Future<void> _createTransfer() async {
    final destinations = _branches
        .where((branch) => branch.id != widget.currentBranchId)
        .toList();
    if (destinations.isEmpty) {
      posSnack(context, 'No hay otra sucursal disponible para transferir.');
      return;
    }

    final draft = await showDialog<_TransferDraft>(
      context: context,
      builder: (context) =>
          _TransferDialog(branches: destinations, onPickProduct: _pickProduct),
    );
    if (draft == null) return;
    try {
      await _repository.createTransfer(
        toBranchId: draft.toBranchId,
        items: draft.items,
        notes: draft.notes,
      );
      await _loadAll();
      if (mounted) posSnack(context, 'Transferencia creada en borrador.');
    } on ApiException catch (error) {
      if (mounted) posSnack(context, error.message, error: true);
    }
  }

  Future<void> _openTransfer(InventoryTransferSummary transfer) async {
    if (widget.isDemo) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(transfer.number),
          content: Text('Estado: ${_statusLabel(transfer.status)}'),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cerrar'),
            ),
          ],
        ),
      );
      return;
    }

    try {
      final detail = await _repository.fetchTransfer(transfer.id);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => _TransferDetailDialog(
          repository: _repository,
          detail: detail,
          canManage: _can('inventory.transfer'),
          onChanged: _loadAll,
        ),
      );
    } on ApiException catch (error) {
      if (mounted) posSnack(context, error.message, error: true);
    }
  }
}

class _ProductPickerDialog extends StatefulWidget {
  const _ProductPickerDialog({required this.repository, required this.isDemo});

  final CatalogRepository repository;
  final bool isDemo;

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
    if (widget.isDemo) {
      final term = search.trim().toLowerCase();
      setState(() {
        _products = demoPosProducts
            .where(
              (product) =>
                  term.isEmpty ||
                  product.name.toLowerCase().contains(term) ||
                  (product.sku?.toLowerCase().contains(term) ?? false),
            )
            .toList();
        _loading = false;
      });
      return;
    }

    setState(() => _loading = true);
    try {
      final products = await widget.repository.searchProducts(search);
      if (!mounted) return;
      setState(() {
        _products = products;
        _loading = false;
      });
    } on ApiException {
      if (!mounted) return;
      setState(() {
        _products = const <ProductOption>[];
        _loading = false;
      });
    }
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

class _AdjustDraft {
  const _AdjustDraft({
    required this.direction,
    required this.quantity,
    required this.reason,
    this.unitCost,
  });

  final String direction;
  final String quantity;
  final String reason;
  final String? unitCost;
}

class _AdjustDialog extends StatefulWidget {
  const _AdjustDialog({required this.balance});

  final InventoryBalance balance;

  @override
  State<_AdjustDialog> createState() => _AdjustDialogState();
}

class _AdjustDialogState extends State<_AdjustDialog> {
  String _direction = 'in';
  final _quantity = TextEditingController();
  final _reason = TextEditingController();
  final _unitCost = TextEditingController();

  @override
  void dispose() {
    _quantity.dispose();
    _reason.dispose();
    _unitCost.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Ajustar ${widget.balance.name}'),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Existencia actual: ${widget.balance.onHand.toStringAsFixed(0)}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _direction,
              decoration: const InputDecoration(labelText: 'Dirección'),
              items: const [
                DropdownMenuItem(value: 'in', child: Text('Entrada')),
                DropdownMenuItem(value: 'out', child: Text('Salida')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _direction = value);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _quantity,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Cantidad'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _unitCost,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Costo unitario (opcional)',
                prefixText: '\$ ',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reason,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Motivo'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            final quantity = _quantity.text.trim().replaceAll(',', '.');
            final reason = _reason.text.trim();
            if (quantity.isEmpty ||
                double.tryParse(quantity) == null ||
                reason.length < 3) {
              posSnack(context, 'Captura cantidad y motivo válidos.');
              return;
            }
            Navigator.pop(
              context,
              _AdjustDraft(
                direction: _direction,
                quantity: quantity,
                reason: reason,
                unitCost: _unitCost.text,
              ),
            );
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class _WasteDraft {
  const _WasteDraft({
    required this.quantity,
    required this.reasonCode,
    required this.description,
    this.photoName,
    this.photoBytes,
  });

  final String quantity;
  final String reasonCode;
  final String description;
  final String? photoName;
  final Uint8List? photoBytes;
}

class _WasteDialog extends StatefulWidget {
  const _WasteDialog({required this.balance});

  final InventoryBalance balance;

  @override
  State<_WasteDialog> createState() => _WasteDialogState();
}

class _WasteDialogState extends State<_WasteDialog> {
  final _quantity = TextEditingController();
  final _description = TextEditingController();
  String _reasonCode = 'damaged';
  XFile? _photo;
  Uint8List? _photoBytes;

  @override
  void dispose() {
    _quantity.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 70,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photo = file;
        _photoBytes = bytes;
      });
    } catch (error) {
      if (mounted) {
        posSnack(context, 'No se pudo abrir la cámara: $error', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Merma de ${widget.balance.name}'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Existencia actual: ${widget.balance.onHand.toStringAsFixed(0)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _quantity,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Cantidad'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _reasonCode,
                decoration: const InputDecoration(labelText: 'Motivo'),
                items: const [
                  DropdownMenuItem(value: 'damaged', child: Text('Dañado')),
                  DropdownMenuItem(value: 'expired', child: Text('Caducado')),
                  DropdownMenuItem(value: 'lost', child: Text('Perdido')),
                  DropdownMenuItem(
                    value: 'internal_use',
                    child: Text('Consumo interno'),
                  ),
                  DropdownMenuItem(value: 'other', child: Text('Otro')),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _reasonCode = value);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _description,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Descripción'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pickPhoto,
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(
                  _photo == null ? 'Adjuntar foto' : 'Foto: ${_photo!.name}',
                ),
              ),
              if (_photoBytes != null) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    _photoBytes!,
                    height: 120,
                    fit: BoxFit.cover,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            final quantity = _quantity.text.trim().replaceAll(',', '.');
            final description = _description.text.trim();
            if (quantity.isEmpty ||
                double.tryParse(quantity) == null ||
                description.length < 3) {
              posSnack(context, 'Captura cantidad y descripción válidas.');
              return;
            }
            Navigator.pop(
              context,
              _WasteDraft(
                quantity: quantity,
                reasonCode: _reasonCode,
                description: description,
                photoName: _photo?.name,
                photoBytes: _photoBytes,
              ),
            );
          },
          child: const Text('Registrar merma'),
        ),
      ],
    );
  }
}

class _DocumentDraft {
  const _DocumentDraft({required this.items, this.notes});

  final List<Map<String, Object?>> items;
  final String? notes;
}

class _DocumentLine {
  _DocumentLine(this.product);

  final ProductOption product;
  final TextEditingController quantity = TextEditingController();
}

class _DocumentDialog extends StatefulWidget {
  const _DocumentDialog({
    required this.title,
    required this.quantityLabel,
    required this.onPickProduct,
  });

  final String title;
  final String quantityLabel;
  final Future<ProductOption?> Function() onPickProduct;

  @override
  State<_DocumentDialog> createState() => _DocumentDialogState();
}

class _DocumentDialogState extends State<_DocumentDialog> {
  final List<_DocumentLine> _lines = <_DocumentLine>[];
  final _notes = TextEditingController();

  @override
  void dispose() {
    for (final line in _lines) {
      line.quantity.dispose();
    }
    _notes.dispose();
    super.dispose();
  }

  Future<void> _addProduct() async {
    final product = await widget.onPickProduct();
    if (product == null) return;
    setState(() => _lines.add(_DocumentLine(product)));
  }

  void _submit() {
    final items = <Map<String, Object?>>[];
    for (final line in _lines) {
      final raw = line.quantity.text.trim().replaceAll(',', '.');
      final quantity = double.tryParse(raw);
      if (quantity != null && quantity >= 0) {
        items.add({
          'product_id': line.product.id,
          'counted_quantity': quantity.toString(),
        });
      }
    }
    if (items.isEmpty) {
      posSnack(context, 'Agrega al menos un producto con cantidad.');
      return;
    }
    Navigator.pop(context, _DocumentDraft(items: items, notes: _notes.text));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 500,
        height: 440,
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${_lines.length} productos',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _addProduct,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Agregar producto'),
                ),
              ],
            ),
            const SizedBox(height: 8),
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
                            decoration: InputDecoration(
                              labelText: widget.quantityLabel,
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
            TextField(
              controller: _notes,
              decoration: const InputDecoration(labelText: 'Notas (opcional)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Guardar')),
      ],
    );
  }
}

class _CountDetailDialog extends StatefulWidget {
  const _CountDetailDialog({
    required this.repository,
    required this.detail,
    required this.canManage,
    required this.onChanged,
  });

  final InventoryRepository repository;
  final InventoryCountDetail detail;
  final bool canManage;
  final VoidCallback onChanged;

  @override
  State<_CountDetailDialog> createState() => _CountDetailDialogState();
}

class _CountDetailDialogState extends State<_CountDetailDialog> {
  late InventoryCountDetail _detail = widget.detail;
  bool _busy = false;

  Future<void> _reload() async {
    final detail = await widget.repository.fetchCount(_detail.summary.id);
    if (!mounted) return;
    setState(() => _detail = detail);
    widget.onChanged();
  }

  Future<void> _editLine(CountLine line) async {
    final quantity = TextEditingController(
      text: line.counted.toStringAsFixed(0),
    );
    final reason = TextEditingController();

    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Corregir ${line.productName}'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Esperado: ${line.expected.toStringAsFixed(0)}'),
              const SizedBox(height: 12),
              TextField(
                controller: quantity,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Cantidad contada',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reason,
                decoration: const InputDecoration(
                  labelText: 'Motivo de la corrección',
                ),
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
    final counted = quantity.text.trim().replaceAll(',', '.');
    final reasonText = reason.text.trim();
    if (counted.isEmpty ||
        double.tryParse(counted) == null ||
        reasonText.isEmpty) {
      if (mounted) posSnack(context, 'Captura cantidad y motivo válidos.');
      return;
    }

    setState(() => _busy = true);
    try {
      await widget.repository.updateCountLine(
        countId: _detail.summary.id,
        lineId: line.id,
        countedQuantity: counted,
        reason: reasonText,
      );
      await _reload();
    } on ApiException catch (error) {
      if (mounted) posSnack(context, error.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDraft = _detail.summary.status == 'draft';
    return AlertDialog(
      title: Text(_detail.summary.number),
      content: SizedBox(
        width: 480,
        child: ListView(
          shrinkWrap: true,
          children: [
            Text(
              'Estado: ${_statusLabel(_detail.summary.status)}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const Divider(height: 20),
            for (final line in _detail.lines)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(line.productName),
                subtitle: Text(
                  'Esperado ${line.expected.toStringAsFixed(0)} · '
                  'Contado ${line.counted.toStringAsFixed(0)}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      line.difference.toStringAsFixed(0),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: line.difference == 0
                            ? null
                            : line.difference > 0
                            ? const Color(0xFF22C55E)
                            : const Color(0xFFEF4444),
                      ),
                    ),
                    if (isDraft && widget.canManage)
                      IconButton(
                        tooltip: 'Corregir línea',
                        onPressed: _busy ? null : () => _editLine(line),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                  ],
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
        if (isDraft && widget.canManage)
          TextButton(
            onPressed: _busy
                ? null
                : () async {
                    try {
                      await widget.repository.cancelCount(_detail.summary.id);
                      if (!context.mounted) return;
                      Navigator.pop(context);
                      widget.onChanged();
                    } on ApiException catch (error) {
                      if (context.mounted) {
                        posSnack(context, error.message, error: true);
                      }
                    }
                  },
            child: const Text('Cancelar conteo'),
          ),
        if (isDraft && widget.canManage)
          FilledButton(
            onPressed: _busy
                ? null
                : () async {
                    try {
                      await widget.repository.approveCount(_detail.summary.id);
                      if (!context.mounted) return;
                      Navigator.pop(context);
                      widget.onChanged();
                    } on ApiException catch (error) {
                      if (context.mounted) {
                        posSnack(context, error.message, error: true);
                      }
                    }
                  },
            child: const Text('Aprobar'),
          ),
      ],
    );
  }

  String _statusLabel(String status) => switch (status) {
    'draft' => 'Borrador',
    'approved' => 'Aprobado',
    'cancelled' => 'Cancelado',
    _ => status,
  };
}

class _TransferDraft {
  const _TransferDraft({
    required this.toBranchId,
    required this.items,
    this.notes,
  });

  final String toBranchId;
  final List<Map<String, Object?>> items;
  final String? notes;
}

class _TransferDialog extends StatefulWidget {
  const _TransferDialog({required this.branches, required this.onPickProduct});

  final List<BranchOption> branches;
  final Future<ProductOption?> Function() onPickProduct;

  @override
  State<_TransferDialog> createState() => _TransferDialogState();
}

class _TransferDialogState extends State<_TransferDialog> {
  late String _branchId = widget.branches.first.id;
  final List<_DocumentLine> _lines = <_DocumentLine>[];
  final _notes = TextEditingController();

  @override
  void dispose() {
    for (final line in _lines) {
      line.quantity.dispose();
    }
    _notes.dispose();
    super.dispose();
  }

  Future<void> _addProduct() async {
    final product = await widget.onPickProduct();
    if (product == null) return;
    setState(() => _lines.add(_DocumentLine(product)));
  }

  void _submit() {
    final items = <Map<String, Object?>>[];
    for (final line in _lines) {
      final raw = line.quantity.text.trim().replaceAll(',', '.');
      final quantity = double.tryParse(raw);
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
      _TransferDraft(toBranchId: _branchId, items: items, notes: _notes.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nueva transferencia'),
      content: SizedBox(
        width: 520,
        height: 480,
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              initialValue: _branchId,
              decoration: const InputDecoration(labelText: 'Sucursal destino'),
              items: [
                for (final branch in widget.branches)
                  DropdownMenuItem(value: branch.id, child: Text(branch.name)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _branchId = value);
              },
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
                  onPressed: _addProduct,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Agregar'),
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
            TextField(
              controller: _notes,
              decoration: const InputDecoration(labelText: 'Notas (opcional)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Crear borrador')),
      ],
    );
  }
}

class _TransferDetailDialog extends StatelessWidget {
  const _TransferDetailDialog({
    required this.repository,
    required this.detail,
    required this.canManage,
    required this.onChanged,
  });

  final InventoryRepository repository;
  final InventoryTransferDetail detail;
  final bool canManage;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final status = detail.summary.status;
    return AlertDialog(
      title: Text(detail.summary.number),
      content: SizedBox(
        width: 480,
        child: ListView(
          shrinkWrap: true,
          children: [
            Text(
              '${detail.summary.fromBranch ?? 'Origen'} → '
              '${detail.summary.toBranch ?? 'Destino'}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            Text('Estado: ${_statusLabel(status)}'),
            const Divider(height: 20),
            for (final line in detail.lines)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(line.productName),
                subtitle: Text(
                  'Solicitado ${line.requested.toStringAsFixed(0)}'
                  '${line.sent == null ? '' : ' · Enviado ${line.sent!.toStringAsFixed(0)}'}'
                  '${line.received == null ? '' : ' · Recibido ${line.received!.toStringAsFixed(0)}'}',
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
        if (canManage && status == 'draft')
          FilledButton(
            onPressed: () async {
              try {
                await repository.sendTransfer(detail.summary.id);
                if (!context.mounted) return;
                Navigator.pop(context);
                onChanged();
              } on ApiException catch (error) {
                if (context.mounted) {
                  posSnack(context, error.message, error: true);
                }
              }
            },
            child: const Text('Enviar'),
          ),
        if (canManage && status == 'sent')
          FilledButton(
            onPressed: () async {
              try {
                await repository.receiveTransfer(detail.summary.id);
                if (!context.mounted) return;
                Navigator.pop(context);
                onChanged();
              } on ApiException catch (error) {
                if (context.mounted) {
                  posSnack(context, error.message, error: true);
                }
              }
            },
            child: const Text('Recibir'),
          ),
      ],
    );
  }

  String _statusLabel(String status) => switch (status) {
    'draft' => 'Borrador',
    'sent' => 'Enviada',
    'received' => 'Recibida',
    _ => status,
  };
}
