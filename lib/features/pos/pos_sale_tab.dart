import 'dart:async';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import '../commerce/commerce_models.dart';
import '../commerce/commerce_repository.dart';
import '../offline/offline_sync_service.dart';
import 'pos_demo_data.dart';
import 'pos_shared.dart';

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
  Timer? _debounce;

  List<ProductOption> _products = const <ProductOption>[];
  Map<String, double> _stock = const <String, double>{};
  List<PaymentMethodOption> _methods = const <PaymentMethodOption>[];
  List<CustomerSummary> _customers = const <CustomerSummary>[];
  final List<SaleCartLine> _cart = <SaleCartLine>[];
  String? _paymentMethodId;
  String? _customerId;
  bool _loading = true;
  bool _submitting = false;
  String? _error;
  String _idempotencyKey = const Uuid().v4();

  double get _subtotal =>
      _cart.fold<double>(0, (sum, line) => sum + line.subtotal);

  double get _estimatedTotal =>
      _cart.fold<double>(0, (sum, line) => sum + line.total);

  double get _estimatedTax => _estimatedTotal - _subtotal;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _receivedController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    if (widget.isDemo) {
      if (!mounted) return;
      setState(() {
        _products = demoPosProducts;
        _methods = demoPosPaymentMethods;
        _customers = demoPosCustomers;
        _paymentMethodId = demoPosPaymentMethods.first.id;
        _loading = false;
      });
      return;
    }

    try {
      final products = await widget.repository.searchProducts('');
      var stock = <String, double>{};
      try {
        stock = await widget.repository.fetchStock();
      } on ApiException {
        stock = <String, double>{};
      }

      var methods = <PaymentMethodOption>[];
      try {
        methods = await widget.repository.fetchPaymentMethods();
      } on ApiException {
        methods = <PaymentMethodOption>[];
      }

      var customers = <CustomerSummary>[];
      try {
        customers = await widget.repository.searchCustomers('');
      } on ApiException {
        customers = <CustomerSummary>[];
      }

      if (!mounted) return;
      setState(() {
        _stock = stock;
        _products = [
          for (final product in products)
            product.copyWith(stock: stock[product.id]),
        ];
        _methods = methods;
        _customers = customers;
        _paymentMethodId = methods.isEmpty ? null : methods.first.id;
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

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _search(value);
    });
  }

  Future<void> _search(String value) async {
    if (widget.isDemo) {
      final term = value.trim().toLowerCase();
      setState(() {
        _products = demoPosProducts.where((product) {
          return product.name.toLowerCase().contains(term) ||
              (product.sku?.toLowerCase().contains(term) ?? false) ||
              (product.barcode?.toLowerCase().contains(term) ?? false);
        }).toList();
      });
      return;
    }

    try {
      final products = await widget.repository.searchProducts(value);
      if (!mounted) return;
      setState(() {
        _products = [
          for (final product in products)
            product.copyWith(stock: _stock[product.id]),
        ];
      });
    } on ApiException catch (error) {
      if (mounted) posSnack(context, error.message, error: true);
    }
  }

  void _addProduct(ProductOption product) {
    final index = _cart.indexWhere((line) => line.product.id == product.id);
    final current = index < 0 ? 0.0 : _cart[index].quantity;
    final stock = product.stock;
    if (stock != null && current + 1 > stock) {
      posSnack(
        context,
        'No hay existencia suficiente de ${product.name}.',
        error: true,
      );
      return;
    }

    setState(() {
      if (index < 0) {
        _cart.add(SaleCartLine(product: product));
      } else {
        _cart[index].quantity += 1;
      }
    });
  }

  void _changeQuantity(SaleCartLine line, double delta) {
    final next = line.quantity + delta;
    if (next <= 0) {
      setState(() => _cart.remove(line));
      return;
    }
    final stock = line.product.stock;
    if (stock != null && next > stock) {
      posSnack(
        context,
        'Solo hay ${stock.toStringAsFixed(0)} disponibles de '
        '${line.product.name}.',
        error: true,
      );
      return;
    }
    setState(() => line.quantity = next);
  }

  void _removeLine(SaleCartLine line) {
    setState(() => _cart.remove(line));
  }

  Future<void> _submit() async {
    if (_cart.isEmpty) {
      posSnack(context, 'Agrega al menos un producto.');
      return;
    }
    if (_paymentMethodId == null) {
      posSnack(context, 'No hay métodos de pago disponibles.', error: true);
      return;
    }
    if (!widget.isDemo && !posCan(widget.permissions, 'sales.create')) {
      posSnack(context, 'No tienes permiso para cobrar ventas.', error: true);
      return;
    }

    final receivedText = _receivedController.text.trim().replaceAll(',', '.');
    var received = receivedText.isEmpty ? null : double.tryParse(receivedText);
    if (received != null && received < 0) {
      posSnack(context, 'El efectivo recibido no puede ser negativo.');
      return;
    }
    if (received != null && (received - _estimatedTotal).abs() < 0.01) {
      received = null;
    }

    final isCredit = received != null && received < _estimatedTotal;
    if (isCredit && _customerId == null) {
      posSnack(
        context,
        'Selecciona un cliente para dejar el saldo como fiado.',
        error: true,
      );
      return;
    }

    final isOffline = widget.offline != null && !widget.offline!.online.value;

    if (!widget.isDemo && !isOffline) {
      try {
        final session = await widget.repository.fetchCashSession();
        if (!mounted) return;
        if (!session.isOpen) {
          posSnack(
            context,
            'Abre tu caja en la pestaña Caja antes de cobrar.',
            error: true,
          );
          return;
        }
      } on ApiException catch (error) {
        if (mounted) posSnack(context, error.message, error: true);
        return;
      }
    }

    if (isOffline) {
      await _queueOfflineSale(received, isCredit);
      return;
    }

    setState(() => _submitting = true);
    try {
      final result = widget.isDemo
          ? SaleResult(
              saleId: 'demo',
              saleNumber: 'V-DEMO',
              total: _estimatedTotal,
              paidAmount: received ?? _estimatedTotal,
              creditAmount: isCredit ? _estimatedTotal - received : 0,
              receivedAmount: received ?? _estimatedTotal,
              changeAmount: received != null && received > _estimatedTotal
                  ? received - _estimatedTotal
                  : 0,
              paymentMethodName: _methodName(),
              warnings: isCredit
                  ? const ['Venta de demostración con saldo fiado.']
                  : const [],
            )
          : await widget.repository.createSale(
              lines: List<SaleCartLine>.of(_cart),
              paymentMethodId: _paymentMethodId!,
              receivedAmount: received,
              customerId: _customerId,
              idempotencyKey: _idempotencyKey,
            );

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => _SaleResultDialog(result: result),
      );
      if (!mounted) return;
      setState(() {
        _cart.clear();
        _receivedController.clear();
        _customerId = null;
        _idempotencyKey = const Uuid().v4();
      });
      widget.onSaleCompleted?.call();
    } on ApiException catch (error) {
      final networkFailure =
          error.message.contains('conectar') ||
          error.message.contains('tardó demasiado');
      if (widget.offline != null && networkFailure) {
        await _queueOfflineSale(received, isCredit);
        return;
      }
      if (mounted) posSnack(context, error.message, error: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<bool> _queueOfflineSale(double? received, bool isCredit) async {
    final offline = widget.offline;
    if (offline == null) return false;

    final operation = await offline.queueSale(
      items: [
        for (final line in _cart)
          {'product_id': line.product.id, 'quantity': line.quantity.toString()},
      ],
      paymentMethodId: _paymentMethodId!,
      receivedAmount: received,
      customerId: _customerId,
    );

    if (operation == null) {
      if (mounted) {
        posSnack(
          context,
          'No se pudo guardar la venta offline. Registra el dispositivo y '
          'una asignación de stock cuando tengas conexión.',
          error: true,
        );
      }
      return false;
    }

    final result = SaleResult(
      saleId: operation.id,
      saleNumber: 'OFF-${operation.id.substring(0, 8).toUpperCase()}',
      total: _estimatedTotal,
      paidAmount: received ?? _estimatedTotal,
      creditAmount: isCredit
          ? _estimatedTotal - (received ?? _estimatedTotal)
          : 0,
      receivedAmount: received ?? _estimatedTotal,
      changeAmount: received != null && received > _estimatedTotal
          ? received - _estimatedTotal
          : 0,
      paymentMethodName: _methodName(),
      warnings: const [
        'Venta guardada sin conexión. Se sincronizará al reconectar.',
      ],
    );

    if (!mounted) return false;
    await showDialog<void>(
      context: context,
      builder: (context) => _SaleResultDialog(result: result),
    );
    if (!mounted) return false;
    setState(() {
      _cart.clear();
      _receivedController.clear();
      _customerId = null;
      _idempotencyKey = const Uuid().v4();
    });
    widget.onSaleCompleted?.call();
    return true;
  }

  String? _methodName() {
    for (final method in _methods) {
      if (method.id == _paymentMethodId) return method.name;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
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
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _products.isEmpty
              ? const Center(child: Text('No hay productos para mostrar.'))
              : ListView.separated(
                  itemCount: _products.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final product = _products[index];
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
    final canSell = widget.isDemo || posCan(widget.permissions, 'sales.create');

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
                  'Carrito (${_cart.length})',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              if (_cart.isNotEmpty)
                TextButton(
                  onPressed: () => setState(_cart.clear),
                  child: const Text('Limpiar'),
                ),
            ],
          ),
          if (_cart.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text('Agrega productos para comenzar la venta.'),
            ),
          for (final line in _cart) _cartLine(context, line),
          const Divider(height: 24),
          _amountRow('Subtotal', _subtotal),
          _amountRow('Impuestos estimados', _estimatedTax),
          _amountRow('Total estimado', _estimatedTotal, bold: true),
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
            onPressed: _submitting || !canSell ? null : _submit,
            icon: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.point_of_sale_rounded),
            label: Text(_submitting ? 'Procesando…' : 'Cobrar'),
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
            onPressed: () => _removeLine(line),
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
    if (_methods.isEmpty) {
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
          value: _paymentMethodId,
          items: [
            for (final method in _methods)
              DropdownMenuItem(
                value: method.id,
                child: Text(
                  '${method.name}${method.isDigital ? ' · digital' : ''}',
                ),
              ),
          ],
          onChanged: (value) => setState(() => _paymentMethodId = value),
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
          value: _customerId,
          items: [
            const DropdownMenuItem<String?>(
              value: null,
              child: Text('Sin cliente'),
            ),
            for (final customer in _customers)
              DropdownMenuItem<String?>(
                value: customer.id,
                child: Text(
                  '${customer.name}${customer.creditBlocked ? ' · bloqueado' : ''}',
                ),
              ),
          ],
          onChanged: (value) => setState(() => _customerId = value),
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
