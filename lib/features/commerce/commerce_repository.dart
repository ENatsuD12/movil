import '../../core/api/api_client.dart';
import 'commerce_models.dart';

class CommerceRepository {
  CommerceRepository({required this.api, required this.token});

  final ApiClient api;
  final String? token;

  // Caja
  Future<CashSessionState> fetchCashSession() async {
    final data = await api.getJson('cash/sessions/current', token: token);
    return CashSessionState.fromJson(data);
  }

  Future<List<CashRegister>> fetchCashRegisters() async {
    final data = await api.getJson('cash/registers', token: token);
    if (data is! List) return const <CashRegister>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) CashRegister.fromJson(item),
    ];
  }

  Future<void> openCashSession({
    required String cashRegisterId,
    required String openingAmount,
  }) async {
    await api.postJson(
      'cash/sessions',
      token: token,
      body: {
        'cash_register_id': cashRegisterId,
        'opening_amount': openingAmount,
      },
    );
  }

  Future<CashCloseResult> closeCashSession({
    required String sessionId,
    required String countedAmount,
    String? notes,
  }) async {
    final data = await api.postJson(
      'cash/sessions/$sessionId/close',
      token: token,
      body: {
        'counted_amount': countedAmount,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
    return CashCloseResult.fromJson(data);
  }

  Future<List<CashMovement>> fetchCashMovements() async {
    final data = await api.getJson('cash/movements', token: token);
    if (data is! List) return const <CashMovement>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) CashMovement.fromJson(item),
    ];
  }

  Future<void> addCashMovement({
    required String type,
    required String amount,
    required String reason,
  }) async {
    await api.postJson(
      'cash/movements',
      token: token,
      body: {'type': type, 'amount': amount, 'reason': reason},
    );
  }

  // Catálogo y ventas
  Future<List<PaymentMethodOption>> fetchPaymentMethods() async {
    final data = await api.getJson('payment-methods', token: token);
    if (data is! List) return const <PaymentMethodOption>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) PaymentMethodOption.fromJson(item),
    ];
  }

  Future<List<ProductOption>> searchProducts(String search) async {
    final term = search.trim();
    final path = term.isEmpty
        ? 'products?per_page=50'
        : 'products?search=${Uri.encodeQueryComponent(term)}&per_page=50';
    final data = await api.getJson(path, token: token);
    if (data is! List) return const <ProductOption>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) ProductOption.fromJson(item),
    ];
  }

  Future<Map<String, double>> fetchStock() async {
    final data = await api.getJson('inventory?per_page=200', token: token);
    if (data is! List) return const <String, double>{};
    return {
      for (final item in data)
        if (item is Map<String, dynamic>)
          '${item['product_id']}': asDouble(item['on_hand_quantity']),
    };
  }

  Future<List<SaleSummary>> fetchSales() async {
    final data = await api.getJson('sales?per_page=50', token: token);
    if (data is! List) return const <SaleSummary>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) SaleSummary.fromJson(item),
    ];
  }

  Future<SaleDetail> fetchSale(String id) async {
    final data = await api.getJson('sales/$id', token: token);
    if (data is! Map<String, dynamic>) {
      throw const ApiException('No se pudo cargar la venta.');
    }
    return SaleDetail.fromJson(data);
  }

  Future<ReceiptData> fetchReceipt(String saleId) async {
    final data = await api.getJson('sales/$saleId/receipt', token: token);
    return ReceiptData.fromJson(data);
  }

  Future<SaleResult> createSale({
    required List<SaleCartLine> lines,
    required String paymentMethodId,
    required String idempotencyKey,
    double? receivedAmount,
    String? customerId,
    String? notes,
  }) async {
    final body = <String, Object?>{
      'items': [
        for (final line in lines)
          {'product_id': line.product.id, 'quantity': line.quantity.toString()},
      ],
      'payment_method_id': paymentMethodId,
      'customer_id': ?customerId,
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
    };
    if (receivedAmount != null) {
      body['received_amount'] = receivedAmount.toStringAsFixed(2);
    }

    final data = await api.postJson(
      'sales',
      token: token,
      idempotencyKey: idempotencyKey,
      body: body,
    );
    return SaleResult.fromJson(data);
  }

  Future<void> cancelSale({
    required String saleId,
    required String reason,
    bool restock = false,
  }) async {
    await api.postJson(
      'sales/$saleId/cancel',
      token: token,
      body: {'reason': reason, 'restock': restock},
    );
  }

  Future<void> returnSale({
    required String saleId,
    required List<Map<String, Object?>> items,
    required String reason,
  }) async {
    await api.postJson(
      'sales/$saleId/returns',
      token: token,
      body: {'items': items, 'reason': reason},
    );
  }

  // Clientes y crédito
  Future<List<CustomerSummary>> searchCustomers(String search) async {
    final term = search.trim();
    final path = term.isEmpty
        ? 'customers?per_page=50'
        : 'customers?search=${Uri.encodeQueryComponent(term)}&per_page=50';
    final data = await api.getJson(path, token: token);
    if (data is! List) return const <CustomerSummary>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) CustomerSummary.fromJson(item),
    ];
  }

  Future<CustomerSummary> createCustomer({
    required String fullName,
    String? phone,
    String? email,
  }) async {
    final data = await api.postJson(
      'customers',
      token: token,
      body: {
        'full_name': fullName,
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      },
    );
    if (data is Map<String, dynamic>) {
      final customer = data['customer'];
      if (customer is Map<String, dynamic>) {
        return CustomerSummary.fromJson({
          ...customer,
          'credit': data['credit'],
        });
      }
    }
    throw const ApiException('No se pudo registrar el cliente.');
  }

  Future<CustomerAccount> fetchCustomerAccount(String id) async {
    final data = await api.getJson('customers/$id/account', token: token);
    return CustomerAccount.fromJson(data);
  }

  Future<CustomerPaymentResult> payCustomer({
    required String customerId,
    required String amount,
    required String paymentMethodId,
    String? reference,
  }) async {
    final data = await api.postJson(
      'customers/$customerId/payments',
      token: token,
      body: {
        'amount': amount,
        'payment_method_id': paymentMethodId,
        if (reference != null && reference.trim().isNotEmpty)
          'reference': reference.trim(),
      },
    );
    return CustomerPaymentResult.fromJson(data);
  }
}
