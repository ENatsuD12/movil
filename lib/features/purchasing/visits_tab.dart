import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import '../catalog/catalog_repository.dart';
import '../commerce/commerce_models.dart';
import 'purchasing_demo_data.dart';
import 'purchasing_models.dart';
import 'purchasing_repository.dart';
import 'purchasing_shared.dart';

class VisitsOffersTab extends StatefulWidget {
  const VisitsOffersTab({
    required this.repository,
    required this.catalog,
    required this.isDemo,
    required this.permissions,
    super.key,
  });

  final PurchasingRepository repository;
  final CatalogRepository catalog;
  final bool isDemo;
  final Set<String> permissions;

  @override
  State<VisitsOffersTab> createState() => _VisitsOffersTabState();
}

class _VisitsOffersTabState extends State<VisitsOffersTab> {
  List<SupplierVisitSummary> _visits = const <SupplierVisitSummary>[];
  List<SupplierOffer> _offers = const <SupplierOffer>[];
  List<SupplierSummary> _suppliers = const <SupplierSummary>[];
  bool _loading = true;
  String? _error;

  bool get _canManage =>
      !widget.isDemo && purchasingCan(widget.permissions, 'suppliers.manage');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.isDemo) {
      if (!mounted) return;
      setState(() {
        _visits = demoVisits;
        _offers = demoOffers;
        _suppliers = demoSuppliers;
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final visits = await widget.repository.fetchVisits();
      final offers = await widget.repository.fetchOffers();
      final suppliers = await widget.repository.fetchSuppliers();
      if (!mounted) return;
      setState(() {
        _visits = visits;
        _offers = offers;
        _suppliers = suppliers;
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

  Future<void> _createVisit() async {
    if (!_canManage) {
      purchasingSnack(context, 'No tienes permiso para crear visitas.');
      return;
    }
    if (_suppliers.isEmpty) {
      purchasingSnack(context, 'Primero registra un proveedor.', error: true);
      return;
    }

    var supplierId = _suppliers.first.id;
    DateTime? scheduledFor;
    final notes = TextEditingController();

    final save = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Nueva visita'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: supplierId,
                  decoration: const InputDecoration(labelText: 'Proveedor'),
                  items: [
                    for (final supplier in _suppliers)
                      DropdownMenuItem(
                        value: supplier.id,
                        child: Text(supplier.tradeName),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => supplierId = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime.now().subtract(
                        const Duration(days: 30),
                      ),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (date != null) {
                      setDialogState(() => scheduledFor = date);
                    }
                  },
                  icon: const Icon(Icons.event_outlined),
                  label: Text(
                    scheduledFor == null
                        ? 'Fecha de visita (opcional)'
                        : purchasingDate(scheduledFor),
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
              child: const Text('Crear visita'),
            ),
          ],
        ),
      ),
    );

    if (save != true) return;
    try {
      await widget.repository.createVisit(
        supplierId: supplierId,
        scheduledFor: scheduledFor,
        notes: notes.text,
      );
      await _load();
    } on ApiException catch (error) {
      if (mounted) purchasingSnack(context, error.message, error: true);
    }
  }

  Future<void> _createOffer() async {
    if (!_canManage) {
      purchasingSnack(context, 'No tienes permiso para crear ofertas.');
      return;
    }
    if (_suppliers.isEmpty) {
      purchasingSnack(context, 'Primero registra un proveedor.', error: true);
      return;
    }

    var supplierId = _suppliers.first.id;
    ProductOption? product;
    final price = TextEditingController();
    final factor = TextEditingController(text: '1');

    final save = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Nueva oferta de proveedor'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: supplierId,
                  decoration: const InputDecoration(labelText: 'Proveedor'),
                  items: [
                    for (final supplier in _suppliers)
                      DropdownMenuItem(
                        value: supplier.id,
                        child: Text(supplier.tradeName),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => supplierId = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final selected = await pickPurchasingProduct(
                      context,
                      repository: widget.catalog,
                      isDemo: widget.isDemo,
                    );
                    if (selected != null) {
                      setDialogState(() => product = selected);
                    }
                  },
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: Text(product?.name ?? 'Seleccionar producto'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: price,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Precio ofrecido',
                    prefixText: '\$ ',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: factor,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Unidades base por presentación',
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
              child: const Text('Enviar a autorización'),
            ),
          ],
        ),
      ),
    );

    if (save != true) return;
    if (product == null || price.text.trim().isEmpty) {
      if (mounted) purchasingSnack(context, 'Selecciona producto y precio.');
      return;
    }
    try {
      await widget.repository.createOffer(
        supplierId: supplierId,
        productId: product!.id,
        price: price.text.trim().replaceAll(',', '.'),
        factor: factor.text.trim().isEmpty ? '1' : factor.text.trim(),
      );
      await _load();
    } on ApiException catch (error) {
      if (mounted) purchasingSnack(context, error.message, error: true);
    }
  }

  Future<void> _decideOffer(SupplierOffer offer, bool approve) async {
    try {
      if (approve) {
        await widget.repository.approveOffer(offer.id);
      } else {
        await widget.repository.rejectOffer(offer.id);
      }
      await _load();
    } on ApiException catch (error) {
      if (mounted) purchasingSnack(context, error.message, error: true);
    }
  }

  Future<void> _openVisit(SupplierVisitSummary visit) async {
    if (widget.isDemo) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(visit.supplierName),
          content: Text('Estado: ${visitStatusLabel(visit.status)}'),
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
      final detail = await widget.repository.fetchVisit(visit.id);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => _VisitDetailDialog(
          repository: widget.repository,
          catalog: widget.catalog,
          initial: detail,
          canManage: _canManage,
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
                'Ofertas pendientes de autorización',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            FilledButton.icon(
              onPressed: _canManage ? _createOffer : null,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nueva oferta'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_offers.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('No hay ofertas pendientes.'),
            ),
          )
        else
          for (final offer in _offers)
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                leading: const Icon(
                  Icons.sell_outlined,
                  color: PoslyColors.turquoise,
                ),
                title: Text(
                  '${offer.productName} · ${money(offer.price)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(offer.supplierName),
                trailing: _canManage
                    ? Wrap(
                        spacing: 4,
                        children: [
                          IconButton(
                            tooltip: 'Aprobar',
                            onPressed: () => _decideOffer(offer, true),
                            icon: const Icon(
                              Icons.check_circle_outline_rounded,
                              color: Color(0xFF22C55E),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Rechazar',
                            onPressed: () => _decideOffer(offer, false),
                            icon: const Icon(
                              Icons.cancel_outlined,
                              color: Color(0xFFEF4444),
                            ),
                          ),
                        ],
                      )
                    : null,
              ),
            ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                'Visitas de proveedor',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            FilledButton.icon(
              onPressed: _canManage ? _createVisit : null,
              icon: const Icon(Icons.event_available_outlined),
              label: const Text('Nueva visita'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_visits.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('No hay visitas registradas.'),
            ),
          )
        else
          for (final visit in _visits)
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                leading: const Icon(
                  Icons.local_shipping_outlined,
                  color: PoslyColors.turquoise,
                ),
                title: Text(
                  visit.supplierName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${visitStatusLabel(visit.status)} · '
                  '${purchasingDate(visit.scheduledFor)}',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _openVisit(visit),
              ),
            ),
      ],
    );
  }
}

class _VisitDetailDialog extends StatefulWidget {
  const _VisitDetailDialog({
    required this.repository,
    required this.catalog,
    required this.initial,
    required this.canManage,
    required this.onChange,
  });

  final PurchasingRepository repository;
  final CatalogRepository catalog;
  final SupplierVisitDetail initial;
  final bool canManage;
  final VoidCallback onChange;

  @override
  State<_VisitDetailDialog> createState() => _VisitDetailDialogState();
}

class _VisitDetailDialogState extends State<_VisitDetailDialog> {
  late SupplierVisitDetail _detail = widget.initial;
  bool _busy = false;

  Future<void> _reload() async {
    final detail = await widget.repository.fetchVisit(_detail.summary.id);
    if (!mounted) return;
    setState(() => _detail = detail);
    widget.onChange();
  }

  Future<void> _setStatus(String status) async {
    setState(() => _busy = true);
    try {
      await widget.repository.updateVisit(_detail.summary.id, status: status);
      await _reload();
    } on ApiException catch (error) {
      if (mounted) purchasingSnack(context, error.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addItem() async {
    final product = await pickPurchasingProduct(
      context,
      repository: widget.catalog,
      isDemo: false,
    );
    if (product == null || !mounted) return;

    final offered = TextEditingController();
    final purchased = TextEditingController();
    final pending = TextEditingController();
    final price = TextEditingController();
    var status = 'offered';

    final save = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Agregar ${product.name}'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: offered,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Cantidad ofrecida',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: purchased,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Cantidad comprada',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: pending,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Cantidad pendiente',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: price,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Precio ofrecido',
                    prefixText: '\$ ',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(labelText: 'Estado'),
                  items: const [
                    DropdownMenuItem(value: 'offered', child: Text('Ofrecido')),
                    DropdownMenuItem(
                      value: 'purchased',
                      child: Text('Comprado'),
                    ),
                    DropdownMenuItem(
                      value: 'pending',
                      child: Text('Pendiente'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setDialogState(() => status = value);
                  },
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
              child: const Text('Agregar'),
            ),
          ],
        ),
      ),
    );

    if (save != true) return;
    try {
      await widget.repository.addVisitItem(
        visitId: _detail.summary.id,
        productId: product.id,
        offered: double.tryParse(offered.text.replaceAll(',', '.')) ?? 0,
        purchased: double.tryParse(purchased.text.replaceAll(',', '.')) ?? 0,
        pending: double.tryParse(pending.text.replaceAll(',', '.')) ?? 0,
        offeredPrice: price.text.trim().isEmpty
            ? null
            : double.tryParse(price.text.replaceAll(',', '.')),
        status: status,
      );
      await _reload();
    } on ApiException catch (error) {
      if (mounted) purchasingSnack(context, error.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _detail.summary.status;
    return AlertDialog(
      title: Text(_detail.summary.supplierName),
      content: SizedBox(
        width: 520,
        child: ListView(
          shrinkWrap: true,
          children: [
            Text(
              'Estado: ${visitStatusLabel(status)} · '
              '${purchasingDate(_detail.summary.scheduledFor)}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if (_detail.summary.notes != null) Text(_detail.summary.notes!),
            const Divider(height: 20),
            for (final item in _detail.items)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(item.productName),
                subtitle: Text(
                  'Ofrecido ${item.offered.toStringAsFixed(0)} · '
                  'Comprado ${item.purchased.toStringAsFixed(0)} · '
                  'Pendiente ${item.pending.toStringAsFixed(0)}'
                  '${item.offeredPrice == null ? '' : ' · ${money(item.offeredPrice!)}'}',
                ),
                trailing: Text(
                  listItemStatusLabel(item.status),
                  style: const TextStyle(fontWeight: FontWeight.w700),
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
        if (widget.canManage && status != 'cancelled' && status != 'completed')
          TextButton.icon(
            onPressed: _busy ? null : _addItem,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Agregar producto'),
          ),
        if (widget.canManage && status == 'scheduled')
          FilledButton(
            onPressed: _busy ? null : () => _setStatus('in_progress'),
            child: const Text('Iniciar visita'),
          ),
        if (widget.canManage && status == 'in_progress')
          FilledButton(
            onPressed: _busy ? null : () => _setStatus('completed'),
            child: const Text('Completar'),
          ),
        if (widget.canManage && status != 'cancelled' && status != 'completed')
          TextButton(
            onPressed: _busy ? null : () => _setStatus('cancelled'),
            child: const Text('Cancelar visita'),
          ),
      ],
    );
  }
}
