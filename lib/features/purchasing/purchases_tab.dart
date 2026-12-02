import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../catalog/catalog_repository.dart';
import '../commerce/commerce_models.dart';
import '../commerce/commerce_repository.dart';
import 'purchasing_models.dart';
import 'purchasing_repository.dart';
import 'purchasing_shared.dart';
import 'viewmodels/purchases_view_model.dart';

class PurchasesTab extends StatefulWidget {
  const PurchasesTab({
    required this.repository,
    required this.commerce,
    required this.catalog,
    required this.isDemo,
    required this.permissions,
    super.key,
  });

  final PurchasingRepository repository;
  final CommerceRepository commerce;
  final CatalogRepository catalog;
  final bool isDemo;
  final Set<String> permissions;

  @override
  State<PurchasesTab> createState() => _PurchasesTabState();
}

class _PurchasesTabState extends State<PurchasesTab> {
  late final PurchasesViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = PurchasesViewModel(
      repository: widget.repository,
      commerce: widget.commerce,
      isDemo: widget.isDemo,
      permissions: widget.permissions,
    );
    _vm.load();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  Future<void> _openDetail(PurchaseSummary purchase) async {
    if (_vm.isDemo) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(purchase.number),
          content: Text(
            '${purchase.supplierName}\n'
            '${purchaseConditionLabel(purchase.condition)} · '
            '${purchasePaymentLabel(purchase.paymentStatus)} · '
            '${money(purchase.total)}',
          ),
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

    final opened = await _vm.openPurchase(purchase.id);
    if (!mounted) return;
    if (!opened) {
      purchasingSnack(
        context,
        _vm.error ?? 'No se pudo cargar la compra.',
        error: true,
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (context) => _PurchaseDetailDialog(
        viewModel: _vm,
        onChange: _vm.load,
      ),
    );
  }

  Future<void> _createPurchase() async {
    if (!_vm.canCreate) {
      purchasingSnack(context, 'No tienes permiso para registrar compras.');
      return;
    }
    if (_vm.suppliers.isEmpty) {
      purchasingSnack(context, 'Primero registra un proveedor.', error: true);
      return;
    }

    final draft = await showDialog<_PurchaseDraft>(
      context: context,
      builder: (context) => _PurchaseFormDialog(
        suppliers: _vm.suppliers,
        methods: _vm.methods,
        catalog: widget.catalog,
        isDemo: widget.isDemo,
      ),
    );
    if (draft == null) return;

    final result = await _vm.createPurchase(
      supplierId: draft.supplierId,
      items: draft.items,
      condition: draft.condition,
      paymentMethodId: draft.paymentMethodId,
      invoiceReference: draft.invoiceReference,
      notes: draft.notes,
    );
    if (!mounted) return;
    if (result == null) {
      purchasingSnack(
        context,
        _vm.error ?? 'No se pudo registrar la compra.',
        error: true,
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(result.number),
        content: Text(
          'Total: ${money(result.total)}\n'
          '${purchaseConditionLabel(result.condition)} · '
          '${purchasePaymentLabel(result.paymentStatus)}',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Entendido'),
          ),
        ],
      ),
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
                  onPressed: _vm.load,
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
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Compras registradas',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              FilledButton.icon(
                onPressed: _vm.canCreate ? _createPurchase : null,
                icon: const Icon(Icons.add_shopping_cart_rounded),
                label: const Text('Nueva compra'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _vm.purchases.isEmpty
              ? const Center(child: Text('No hay compras registradas.'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: _vm.purchases.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final purchase = _vm.purchases[index];
                    return Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.shopping_cart_outlined,
                          color: PoslyColors.turquoise,
                        ),
                        title: Text(
                          purchase.number,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${purchase.supplierName} · '
                          '${purchaseConditionLabel(purchase.condition)} · '
                          '${purchasePaymentLabel(purchase.paymentStatus)}',
                        ),
                        trailing: Text(
                          money(purchase.total),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        onTap: () => _openDetail(purchase),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _PurchaseDraft {
  const _PurchaseDraft({
    required this.supplierId,
    required this.items,
    required this.condition,
    this.paymentMethodId,
    this.invoiceReference,
    this.notes,
  });

  final String supplierId;
  final List<Map<String, Object?>> items;
  final String condition;
  final String? paymentMethodId;
  final String? invoiceReference;
  final String? notes;
}

class _PurchaseLineDraft {
  _PurchaseLineDraft(this.product)
    : quantity = TextEditingController(text: '1'),
      unitCost = TextEditingController(text: product.price.toStringAsFixed(2)),
      factor = TextEditingController(text: '1');

  final ProductOption product;
  final TextEditingController quantity;
  final TextEditingController unitCost;
  final TextEditingController factor;

  double get total =>
      (double.tryParse(quantity.text.replaceAll(',', '.')) ?? 0) *
      (double.tryParse(unitCost.text.replaceAll(',', '.')) ?? 0);

  void dispose() {
    quantity.dispose();
    unitCost.dispose();
    factor.dispose();
  }
}

class _PurchaseFormDialog extends StatefulWidget {
  const _PurchaseFormDialog({
    required this.suppliers,
    required this.methods,
    required this.catalog,
    required this.isDemo,
  });

  final List<SupplierSummary> suppliers;
  final List<PaymentMethodOption> methods;
  final CatalogRepository catalog;
  final bool isDemo;

  @override
  State<_PurchaseFormDialog> createState() => _PurchaseFormDialogState();
}

class _PurchaseFormDialogState extends State<_PurchaseFormDialog> {
  late String _supplierId = widget.suppliers.first.id;
  String _condition = 'cash';
  late String? _methodId;
  final List<_PurchaseLineDraft> _lines = <_PurchaseLineDraft>[];
  final _invoice = TextEditingController();
  final _notes = TextEditingController();

  @override
  void initState() {
    super.initState();
    _methodId = widget.methods.isEmpty ? null : widget.methods.first.id;
  }

  @override
  void dispose() {
    for (final line in _lines) {
      line.dispose();
    }
    _invoice.dispose();
    _notes.dispose();
    super.dispose();
  }

  double get _total => _lines.fold<double>(0, (sum, line) => sum + line.total);

  Future<void> _addProduct() async {
    final product = await pickPurchasingProduct(
      context,
      repository: widget.catalog,
      isDemo: widget.isDemo,
    );
    if (product == null) return;
    setState(() => _lines.add(_PurchaseLineDraft(product)));
  }

  void _submit() {
    final items = <Map<String, Object?>>[];
    for (final line in _lines) {
      final quantity = double.tryParse(
        line.quantity.text.trim().replaceAll(',', '.'),
      );
      final unitCost = double.tryParse(
        line.unitCost.text.trim().replaceAll(',', '.'),
      );
      final factor = double.tryParse(line.factor.text.trim()) ?? 1;
      if (quantity != null && quantity > 0 && unitCost != null) {
        items.add({
          'product_id': line.product.id,
          'quantity': quantity.toString(),
          'unit_cost': unitCost.toStringAsFixed(2),
          'base_units_per_purchase_unit': factor.toString(),
        });
      }
    }

    if (items.isEmpty) {
      purchasingSnack(context, 'Agrega al menos una línea válida.');
      return;
    }
    if (_condition == 'cash' && _methodId == null) {
      purchasingSnack(context, 'Selecciona un método de pago.');
      return;
    }

    Navigator.pop(
      context,
      _PurchaseDraft(
        supplierId: _supplierId,
        items: items,
        condition: _condition,
        paymentMethodId: _condition == 'cash' ? _methodId : null,
        invoiceReference: _invoice.text,
        notes: _notes.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nueva compra'),
      content: SizedBox(
        width: 620,
        height: 560,
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              initialValue: _supplierId,
              decoration: const InputDecoration(labelText: 'Proveedor'),
              items: [
                for (final supplier in widget.suppliers)
                  DropdownMenuItem(
                    value: supplier.id,
                    child: Text(supplier.tradeName),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _supplierId = value);
              },
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${_lines.length} líneas · Total ${money(_total)}',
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
            Expanded(
              child: _lines.isEmpty
                  ? const Center(child: Text('Agrega productos a la compra.'))
                  : ListView.builder(
                      itemCount: _lines.length,
                      itemBuilder: (context, index) {
                        final line = _lines[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Expanded(child: Text(line.product.name)),
                              SizedBox(
                                width: 80,
                                child: TextField(
                                  controller: line.quantity,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: const InputDecoration(
                                    labelText: 'Cant.',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              SizedBox(
                                width: 100,
                                child: TextField(
                                  controller: line.unitCost,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: const InputDecoration(
                                    labelText: 'Costo',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              SizedBox(
                                width: 70,
                                child: TextField(
                                  controller: line.factor,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: const InputDecoration(
                                    labelText: 'Factor',
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: () {
                                  setState(() {
                                    _lines.removeAt(index);
                                    line.dispose();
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
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _condition,
                    decoration: const InputDecoration(
                      labelText: 'Condición de pago',
                    ),
                    items: const [
                      DropdownMenuItem(value: 'cash', child: Text('Contado')),
                      DropdownMenuItem(value: 'credit', child: Text('Crédito')),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _condition = value);
                    },
                  ),
                ),
                if (_condition == 'cash') ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _methodId,
                      decoration: const InputDecoration(
                        labelText: 'Método de pago',
                      ),
                      items: [
                        for (final method in widget.methods)
                          DropdownMenuItem(
                            value: method.id,
                            child: Text(method.name),
                          ),
                      ],
                      onChanged: (value) => setState(() => _methodId = value),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _invoice,
                    decoration: const InputDecoration(
                      labelText: 'Referencia de factura',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _notes,
                    decoration: const InputDecoration(labelText: 'Notas'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Registrar compra')),
      ],
    );
  }
}

class _PurchaseDetailDialog extends StatefulWidget {
  const _PurchaseDetailDialog({
    required this.viewModel,
    required this.onChange,
  });

  final PurchasesViewModel viewModel;
  final VoidCallback onChange;

  @override
  State<_PurchaseDetailDialog> createState() => _PurchaseDetailDialogState();
}

class _PurchaseDetailDialogState extends State<_PurchaseDetailDialog> {
  Future<void> _pay() async {
    final methods = widget.viewModel.methods;
    if (methods.isEmpty) {
      purchasingSnack(context, 'No hay métodos de pago disponibles.');
      return;
    }
    var methodId = methods.first.id;
    final reference = TextEditingController();

    final save = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Pagar compra'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Total: ${money(widget.viewModel.purchaseDetail!.summary.total)}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: methodId,
                  decoration: const InputDecoration(
                    labelText: 'Método de pago',
                  ),
                  items: [
                    for (final method in methods)
                      DropdownMenuItem(
                        value: method.id,
                        child: Text(method.name),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setDialogState(() => methodId = value);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reference,
                  decoration: const InputDecoration(
                    labelText: 'Referencia (opcional)',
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
              child: const Text('Pagar'),
            ),
          ],
        ),
      ),
    );

    if (save != true) return;
    final paid = await widget.viewModel.pay(
      paymentMethodId: methodId,
      reference: reference.text,
    );
    if (!mounted) return;
    if (paid) {
      widget.onChange();
    } else {
      purchasingSnack(
        context,
        widget.viewModel.error ?? 'No se pudo pagar la compra.',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final detail = widget.viewModel.purchaseDetail;
        if (detail == null) {
          return AlertDialog(
            title: const Text('Compra'),
            content: const Text('No se pudo cargar la compra.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cerrar'),
              ),
            ],
          );
        }

        final purchase = detail.summary;
        final canPay = widget.viewModel.canPayDetail;
        final busy = widget.viewModel.detailBusy;
        return AlertDialog(
          title: Text(purchase.number),
          content: SizedBox(
            width: 520,
            child: ListView(
              shrinkWrap: true,
              children: [
                Text(
                  '${purchase.supplierName} · '
                  '${purchaseConditionLabel(purchase.condition)} · '
                  '${purchasePaymentLabel(purchase.paymentStatus)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text('Fecha: ${purchasingDate(purchase.purchasedAt)}'),
                if (purchase.dueAt != null)
                  Text('Vence: ${purchasingDate(purchase.dueAt)}'),
                const Divider(height: 20),
                for (final line in detail.lines)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(line.productName),
                    subtitle: Text(
                      '${line.purchaseQuantity.toStringAsFixed(0)} × '
                      '${money(line.purchaseUnitPrice)} · '
                      'base ${line.baseQuantity.toStringAsFixed(0)}',
                    ),
                    trailing: Text(
                      money(line.subtotal),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                const Divider(height: 20),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'Total ${money(purchase.total)}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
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
            if (canPay)
              FilledButton.icon(
                onPressed: busy ? null : _pay,
                icon: const Icon(Icons.payments_rounded),
                label: const Text('Pagar compra'),
              ),
          ],
        );
      },
    );
  }
}
