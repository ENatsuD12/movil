import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../../core/api/api_client.dart';
import '../../../core/mvvm/posly_view_model.dart';
import '../../commerce/commerce_models.dart';
import '../../commerce/commerce_repository.dart';
import '../../offline/offline_sync_service.dart';
import '../pos_demo_data.dart';
import '../pos_shared.dart';
import 'pos_view_model.dart';

/// Estado y lógica de la pestaña Venta del POS.
///
/// Mantiene catálogo, existencias, métodos de pago, clientes, carrito,
/// totales estimados y el cobro (incluido el modo offline). La vista solo
/// conserva controladores de texto y diálogos.
class PosSaleViewModel extends PoslyViewModel {
  PosSaleViewModel({
    required this.repository,
    required this.isDemo,
    required this.permissions,
    this.offline,
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid(),
       super(initialLoading: true);

  final CommerceRepository repository;
  final bool isDemo;
  final Set<String> permissions;
  final OfflineSyncService? offline;
  final Uuid _uuid;

  Timer? _debounce;
  List<ProductOption> _products = const <ProductOption>[];
  Map<String, double> _stock = const <String, double>{};
  List<PaymentMethodOption> _methods = const <PaymentMethodOption>[];
  List<CustomerSummary> _customers = const <CustomerSummary>[];
  final List<SaleCartLine> _cart = <SaleCartLine>[];
  String? _paymentMethodId;
  String? _customerId;
  bool _submitting = false;
  String _search = '';
  String _idempotencyKey = const Uuid().v4();
  String? _pendingMessage;

  List<ProductOption> get products => _products;

  List<PaymentMethodOption> get methods => _methods;

  List<CustomerSummary> get customers => _customers;

  List<SaleCartLine> get cart => _cart;

  String? get paymentMethodId => _paymentMethodId;

  String? get customerId => _customerId;

  bool get submitting => _submitting;

  String get searchTerm => _search;

  bool get canSell => isDemo || posCan(permissions, 'sales.create');

  double get subtotal =>
      _cart.fold<double>(0, (sum, line) => sum + line.subtotal);

  double get estimatedTotal =>
      _cart.fold<double>(0, (sum, line) => sum + line.total);

  double get estimatedTax => estimatedTotal - subtotal;

  /// Mensaje pendiente de mostrar como snack (por ejemplo, un fallo de red al
  /// buscar). La vista lo consume con [takePendingMessage].
  String? takePendingMessage() {
    final message = _pendingMessage;
    _pendingMessage = null;
    return message;
  }

  Future<void> load() async {
    _debounce?.cancel();
    _search = '';
    setLoading(true);
    setError(null);

    if (isDemo) {
      _products = demoPosProducts;
      _methods = demoPosPaymentMethods;
      _customers = demoPosCustomers;
      _paymentMethodId = demoPosPaymentMethods.isEmpty
          ? null
          : demoPosPaymentMethods.first.id;
      setLoading(false);
      notify();
      return;
    }

    try {
      final products = await repository.searchProducts('');
      var stock = <String, double>{};
      try {
        stock = await repository.fetchStock();
      } on ApiException {
        stock = <String, double>{};
      }

      var methods = <PaymentMethodOption>[];
      try {
        methods = await repository.fetchPaymentMethods();
      } on ApiException {
        methods = <PaymentMethodOption>[];
      }

      var customers = <CustomerSummary>[];
      try {
        customers = await repository.searchCustomers('');
      } on ApiException {
        customers = <CustomerSummary>[];
      }

      if (isDisposed) return;
      _stock = stock;
      _products = [
        for (final product in products)
          product.copyWith(stock: stock[product.id]),
      ];
      _methods = methods;
      _customers = customers;
      _paymentMethodId = methods.isEmpty ? null : methods.first.id;
      setError(null);
    } on ApiException catch (error) {
      setError(error.message);
    } finally {
      setLoading(false);
      notify();
    }
  }

  void onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      search(value);
    });
  }

  Future<void> search(String value) async {
    _search = value;

    if (isDemo) {
      final term = value.trim().toLowerCase();
      _products = demoPosProducts.where((product) {
        return product.name.toLowerCase().contains(term) ||
            (product.sku?.toLowerCase().contains(term) ?? false) ||
            (product.barcode?.toLowerCase().contains(term) ?? false);
      }).toList();
      notify();
      return;
    }

    try {
      final products = await repository.searchProducts(value);
      if (isDisposed) return;
      _products = [
        for (final product in products)
          product.copyWith(stock: _stock[product.id]),
      ];
      notify();
    } on ApiException catch (error) {
      if (isDisposed) return;
      _pendingMessage = error.message;
      notify();
    }
  }

  /// Agrega una unidad del producto. Devuelve el mensaje de error o `null`.
  String? addProduct(ProductOption product) {
    final index = _cart.indexWhere((line) => line.product.id == product.id);
    final current = index < 0 ? 0.0 : _cart[index].quantity;
    final stock = product.stock;
    if (stock != null && current + 1 > stock) {
      return 'No hay existencia suficiente de ${product.name}.';
    }

    if (index < 0) {
      _cart.add(SaleCartLine(product: product));
    } else {
      _cart[index].quantity += 1;
    }
    notify();
    return null;
  }

  /// Ajusta la cantidad de una línea. Devuelve el mensaje de error o `null`.
  String? changeQuantity(SaleCartLine line, double delta) {
    final next = line.quantity + delta;
    if (next <= 0) {
      _cart.remove(line);
      notify();
      return null;
    }
    final stock = line.product.stock;
    if (stock != null && next > stock) {
      return 'Solo hay ${stock.toStringAsFixed(0)} disponibles de '
          '${line.product.name}.';
    }
    line.quantity = next;
    notify();
    return null;
  }

  void removeLine(SaleCartLine line) {
    if (_cart.remove(line)) notify();
  }

  void clearCart() {
    if (_cart.isEmpty) return;
    _cart.clear();
    notify();
  }

  void setPaymentMethod(String? id) {
    if (_paymentMethodId == id) return;
    _paymentMethodId = id;
    notify();
  }

  void setCustomer(String? id) {
    if (_customerId == id) return;
    _customerId = id;
    notify();
  }

  /// Cobra el carrito actual. No muestra diálogos: la vista pinta el resultado
  /// o el mensaje de error devuelto.
  Future<PosActionResult<SaleResult>> checkout({
    required String receivedText,
  }) async {
    if (_cart.isEmpty) {
      return const PosActionResult.failure(
        'Agrega al menos un producto.',
        isWarning: true,
      );
    }
    if (_paymentMethodId == null) {
      return const PosActionResult.failure(
        'No hay métodos de pago disponibles.',
      );
    }
    if (!canSell) {
      return const PosActionResult.failure(
        'No tienes permiso para cobrar ventas.',
      );
    }

    final receivedRaw = receivedText.trim().replaceAll(',', '.');
    var received = receivedRaw.isEmpty ? null : double.tryParse(receivedRaw);
    if (received != null && received < 0) {
      return const PosActionResult.failure(
        'El efectivo recibido no puede ser negativo.',
        isWarning: true,
      );
    }

    final total = estimatedTotal;
    if (received != null && (received - total).abs() < 0.01) {
      received = null;
    }

    final isCredit = received != null && received < total;
    if (isCredit && _customerId == null) {
      return const PosActionResult.failure(
        'Selecciona un cliente para dejar el saldo como fiado.',
      );
    }

    final isOffline = offline != null && !offline!.online.value;

    if (!isDemo && !isOffline) {
      try {
        final session = await repository.fetchCashSession();
        if (isDisposed) {
          return const PosActionResult.failure('Operación cancelada.');
        }
        if (!session.isOpen) {
          return const PosActionResult.failure(
            'Abre tu caja en la pestaña Caja antes de cobrar.',
          );
        }
      } on ApiException catch (error) {
        return PosActionResult.failure(error.message);
      }
    }

    if (isOffline) {
      return _queueOfflineSale(received, isCredit);
    }

    _submitting = true;
    notify();
    try {
      final result = isDemo
          ? SaleResult(
              saleId: 'demo',
              saleNumber: 'V-DEMO',
              total: total,
              paidAmount: received ?? total,
              creditAmount: isCredit ? total - received : 0,
              receivedAmount: received ?? total,
              changeAmount: received != null && received > total
                  ? received - total
                  : 0,
              paymentMethodName: _methodName(),
              warnings: isCredit
                  ? const ['Venta de demostración con saldo fiado.']
                  : const [],
            )
          : await repository.createSale(
              lines: List<SaleCartLine>.of(_cart),
              paymentMethodId: _paymentMethodId!,
              receivedAmount: received,
              customerId: _customerId,
              idempotencyKey: _idempotencyKey,
            );

      _resetForNextSale();
      return PosActionResult.success(result);
    } on ApiException catch (error) {
      final networkFailure =
          error.message.contains('conectar') ||
          error.message.contains('tardó demasiado');
      if (offline != null && networkFailure) {
        return _queueOfflineSale(received, isCredit);
      }
      return PosActionResult.failure(error.message);
    } finally {
      _submitting = false;
      notify();
    }
  }

  Future<PosActionResult<SaleResult>> _queueOfflineSale(
    double? received,
    bool isCredit,
  ) async {
    final service = offline;
    if (service == null) {
      return const PosActionResult.failure(
        'No hay conexión disponible para cobrar la venta.',
      );
    }

    final total = estimatedTotal;
    final paymentMethodName = _methodName();
    final operation = await service.queueSale(
      items: [
        for (final line in _cart)
          {'product_id': line.product.id, 'quantity': line.quantity.toString()},
      ],
      paymentMethodId: _paymentMethodId!,
      receivedAmount: received,
      customerId: _customerId,
    );

    if (operation == null) {
      return const PosActionResult.failure(
        'No se pudo guardar la venta offline. Registra el dispositivo y '
        'una asignación de stock cuando tengas conexión.',
      );
    }

    final result = SaleResult(
      saleId: operation.id,
      saleNumber: 'OFF-${operation.id.substring(0, 8).toUpperCase()}',
      total: total,
      paidAmount: received ?? total,
      creditAmount: isCredit ? total - (received ?? total) : 0,
      receivedAmount: received ?? total,
      changeAmount: received != null && received > total ? received - total : 0,
      paymentMethodName: paymentMethodName,
      warnings: const [
        'Venta guardada sin conexión. Se sincronizará al reconectar.',
      ],
    );

    _resetForNextSale();
    return PosActionResult.success(result);
  }

  String? _methodName() {
    for (final method in _methods) {
      if (method.id == _paymentMethodId) return method.name;
    }
    return null;
  }

  void _resetForNextSale() {
    _cart.clear();
    _customerId = null;
    _idempotencyKey = _uuid.v4();
    notify();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
