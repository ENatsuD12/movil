import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../commerce/commerce_models.dart';
import '../commerce/commerce_repository.dart';
import '../offline/offline_sync_service.dart';
import 'pos_shared.dart';
import 'viewmodels/pos_sale_view_model.dart';

class PosSaleTab extends StatefulWidget {
  const PosSaleTab({
    required this.repository,
    required this.isDemo,
    required this.permissions,
    this.offline,
    this.onSaleCompleted,
    super.key,
  });

  final CommerceRepository repository;
  final bool isDemo;
  final Set<String> permissions;
  final OfflineSyncService? offline;
  final VoidCallback? onSaleCompleted;

  @override
  State<PosSaleTab> createState() => _PosSaleTabState();
}

class _PosSaleTabState extends State<PosSaleTab> {
  final _searchController = TextEditingController();
  final _receivedController = TextEditingController();
  late final PosSaleViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = PosSaleViewModel(
      repository: widget.repository,
      isDemo: widget.isDemo,
      permissions: widget.permissions,
      offline: widget.offline,
    );
    _vm.addListener(_onViewModelChanged);
    _vm.load();
  }

  @override
  void dispose() {
    _vm.removeListener(_onViewModelChanged);
    _searchController.dispose();
    _receivedController.dispose();
    _vm.dispose();
    super.dispose();
  }

  void _onViewModelChanged() {
    final message = _vm.takePendingMessage();
    if (message == null || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) posSnack(context, message, error: true);
    });
  }

  void _onSearchChanged(String value) {
    _vm.onSearchChanged(value);
  }

  void _addProduct(ProductOption product) {
    final error = _vm.addProduct(product);
    if (error != null) posSnack(context, error, error: true);
  }

  void _changeQuantity(SaleCartLine line, double delta) {
    final error = _vm.changeQuantity(line, delta);
    if (error != null) posSnack(context, error, error: true);
  }

  Future<void> _submit() async {
    final outcome = await _vm.checkout(receivedText: _receivedController.text);
    if (!mounted) return;
    if (!outcome.isSuccess) {
      posSnack(context, outcome.message!, error: outcome.isError);
      return;
    }

    _receivedController.clear();
    await showDialog<void>(
      context: context,
      builder: (context) => _SaleResultDialog(result: outcome.value!),
    );
    if (!mounted) return;
    widget.onSaleCompleted?.call();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (_vm.loading) {
      return const Center(child: CircularProgressIndicator());
    }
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
                  onPressed: () => _vm.load(),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 980;
        final products = _productPanel(context);
        final cart = _cartPanel(context);
        if (wide) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: products),
                const SizedBox(width: 16),
                SizedBox(width: 420, child: cart),
              ],
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Expanded(flex: 3, child: products),
              const SizedBox(height: 12),
              Expanded(flex: 2, child: cart),
            ],
          ),
        );
      },
    );
  }

  Widget _productPanel(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  labelText: 'Buscar producto',
                  hintText: 'Nombre, SKU o código de barras',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: 'Actualizar catálogo',
              onPressed: () => _vm.load(),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _vm.products.isEmpty
              ? const Center(child: Text('No hay productos para mostrar.'))
              : ListView.separated(
                  itemCount: _vm.products.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final product = _vm.products[index];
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
                          product.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          [
                            if (product.sku != null) product.sku!,
                            if (product.unit != null) product.unit!,
                            'Existencia: ${product.stock?.toStringAsFixed(0) ?? '—'}',
                          ].join(' · '),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              money(product.price),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                              tooltip: 'Agregar',
                              onPressed: product.isAvailable
                                  ? () => _addProduct(product)
                                  : null,
                              icon: const Icon(Icons.add_rounded),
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

  Widget _cartPanel(BuildContext context) {
    final canSell = _vm.canSell;

    return Card(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              const Icon(
                Icons.shopping_cart_outlined,
                color: PoslyColors.turquoise,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Carrito (${_vm.cart.length})',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              if (_vm.cart.isNotEmpty)
                TextButton(
                  onPressed: _vm.clearCart,
                  child: const Text('Limpiar'),
                ),
            ],
          ),
          if (_vm.cart.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text('Agrega productos para comenzar la venta.'),
            ),
          for (final line in _vm.cart) _cartLine(context, line),
          const Divider(height: 24),
          _amountRow('Subtotal', _vm.subtotal),
          _amountRow('Impuestos estimados', _vm.estimatedTax),
          _amountRow('Total estimado', _vm.estimatedTotal, bold: true),
          Text(
            'El servidor confirma el total y los impuestos al cobrar.',
            style: Theme.of(context).textTheme.labelSmall,
          ),
          const SizedBox(height: 14),
          _paymentSelector(context),
          const SizedBox(height: 12),
          TextField(
            controller: _receivedController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Efectivo recibido',
              hintText: 'Vacío = pago exacto',
              prefixText: '\$ ',
            ),
          ),
          const SizedBox(height: 12),
          _customerSelector(context),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _vm.submitting || !canSell ? null : _submit,
            icon: _vm.submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.point_of_sale_rounded),
            label: Text(_vm.submitting ? 'Procesando…' : 'Cobrar'),
          ),
          if (!canSell)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'No tienes permiso para crear ventas.',
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }

  Widget _cartLine(BuildContext context, SaleCartLine line) {
    final quantity = line.quantity;
    final label = quantity == quantity.roundToDouble()
        ? quantity.toStringAsFixed(0)
        : quantity.toStringAsFixed(2);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line.product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${money(line.product.price)} c/u',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Quitar uno',
            onPressed: () => _changeQuantity(line, -1),
            icon: const Icon(Icons.remove_circle_outline_rounded),
          ),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          IconButton(
            tooltip: 'Agregar uno',
            onPressed: () => _changeQuantity(line, 1),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
          SizedBox(
            width: 82,
            child: Text(
              money(line.total),
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          IconButton(
            tooltip: 'Eliminar',
            onPressed: () => _vm.removeLine(line),
            icon: const Icon(Icons.close_rounded, size: 18),
          ),
        ],
      ),
    );
  }

  Widget _amountRow(String label, double value, {bool bold = false}) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      fontSize: bold ? 18 : 13,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(money(value), style: style),
        ],
      ),
    );
  }

  Widget _paymentSelector(BuildContext context) {
    if (_vm.methods.isEmpty) {
      return const Text('No hay métodos de pago disponibles.');
    }
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Método de pago',
        prefixIcon: Icon(Icons.payments_outlined),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: _vm.paymentMethodId,
          items: [
            for (final method in _vm.methods)
              DropdownMenuItem(
                value: method.id,
                child: Text(
                  '${method.name}${method.isDigital ? ' · digital' : ''}',
                ),
              ),
          ],
          onChanged: _vm.setPaymentMethod,
        ),
      ),
    );
  }

  Widget _customerSelector(BuildContext context) {
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Cliente (opcional, obligatorio si hay fiado)',
        prefixIcon: Icon(Icons.person_outline_rounded),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          isExpanded: true,
          value: _vm.customerId,
          items: [
            const DropdownMenuItem<String?>(
              value: null,
              child: Text('Sin cliente'),
            ),
            for (final customer in _vm.customers)
              DropdownMenuItem<String?>(
                value: customer.id,
                child: Text(
                  '${customer.name}${customer.creditBlocked ? ' · bloqueado' : ''}',
                ),
              ),
          ],
          onChanged: _vm.setCustomer,
        ),
      ),
    );
  }
}

class _SaleResultDialog extends StatelessWidget {
  const _SaleResultDialog({required this.result});

  final SaleResult result;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(
        Icons.check_circle_rounded,
        color: PoslyColors.turquoise,
        size: 46,
      ),
      title: Text(result.saleNumber),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _row('Total', money(result.total), bold: true),
            _row('Pagado', money(result.paidAmount)),
            if (result.creditAmount > 0)
              _row('Fiado', money(result.creditAmount)),
            if (result.changeAmount > 0)
              _row('Cambio', money(result.changeAmount)),
            if (result.paymentMethodName != null)
              _row('Método', result.paymentMethodName!),
            if (result.warnings.isNotEmpty) ...[
              const SizedBox(height: 10),
              for (final warning in result.warnings)
                Text(
                  warning,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Nueva venta'),
        ),
      ],
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      fontSize: bold ? 20 : 14,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}
