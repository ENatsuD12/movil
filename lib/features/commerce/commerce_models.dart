double asDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

String? asText(dynamic value) {
  if (value is! String) return null;
  final text = value.trim();
  return text.isEmpty ? null : text;
}

DateTime? asDate(dynamic value) {
  final text = asText(value);
  if (text == null) return null;
  return DateTime.tryParse(text);
}

String money(double value) => '\$${value.toStringAsFixed(2)}';

class ProductOption {
  const ProductOption({
    required this.id,
    required this.name,
    required this.price,
    this.sku,
    this.barcode,
    this.unit,
    this.stock,
    this.tracksInventory = true,
    this.taxRate = 0,
  });

  final String id;
  final String name;
  final double price;
  final String? sku;
  final String? barcode;
  final String? unit;
  final double? stock;
  final bool tracksInventory;

  /// Tasa estimada (0.16 = 16%) leída del nombre del perfil fiscal.
  /// El backend confirma el impuesto exacto al crear la venta.
  final double taxRate;

  bool get isAvailable => !tracksInventory || (stock == null || stock! > 0);

  ProductOption copyWith({double? stock}) => ProductOption(
    id: id,
    name: name,
    price: price,
    sku: sku,
    barcode: barcode,
    unit: unit,
    stock: stock ?? this.stock,
    tracksInventory: tracksInventory,
    taxRate: taxRate,
  );

  factory ProductOption.fromJson(Map<String, dynamic> json, {double? stock}) {
    final uom = json['base_uom'];
    final taxProfile = json['tax_profile'];
    final taxName = taxProfile is Map<String, dynamic>
        ? asText(taxProfile['name'])
        : null;
    final match = taxName == null
        ? null
        : RegExp(r'(\d+(?:\.\d+)?)\s*%').firstMatch(taxName);
    final taxRate = match == null
        ? 0.0
        : (double.tryParse(match.group(1)!) ?? 0) / 100;

    return ProductOption(
      id: '${json['id']}',
      name: asText(json['name']) ?? 'Producto',
      price: asDouble(json['current_price']),
      sku: asText(json['sku']),
      barcode: asText(json['barcode']),
      unit: uom is Map<String, dynamic> ? asText(uom['symbol']) : null,
      stock: stock,
      tracksInventory: json['tracks_inventory'] != false,
      taxRate: taxRate,
    );
  }
}

class PaymentMethodOption {
  const PaymentMethodOption({
    required this.id,
    required this.code,
    required this.name,
    required this.isDigital,
  });

  final String id;
  final String code;
  final String name;
  final bool isDigital;

  factory PaymentMethodOption.fromJson(Map<String, dynamic> json) {
    return PaymentMethodOption(
      id: '${json['id']}',
      code: asText(json['code']) ?? '',
      name: asText(json['name']) ?? 'Método de pago',
      isDigital: json['is_digital'] == true,
    );
  }
}

class CashRegister {
  const CashRegister({required this.id, required this.name, this.code});

  final String id;
  final String name;
  final String? code;

  factory CashRegister.fromJson(Map<String, dynamic> json) {
    return CashRegister(
      id: '${json['id']}',
      name: asText(json['name']) ?? 'Caja',
      code: asText(json['code']),
    );
  }
}

class CashSessionState {
  const CashSessionState({
    this.sessionId,
    this.shiftId,
    this.registerName,
    this.openingAmount = 0,
    this.expectedAmount = 0,
    this.openedAt,
  });

  final String? sessionId;
  final String? shiftId;
  final String? registerName;
  final double openingAmount;
  final double expectedAmount;
  final DateTime? openedAt;

  bool get isOpen => sessionId != null;

  factory CashSessionState.fromJson(dynamic json) {
    if (json is! Map<String, dynamic>) return const CashSessionState();
    final session = json['session'];
    if (session is! Map<String, dynamic>) return const CashSessionState();

    final shift = json['shift'];
    final register = shift is Map<String, dynamic>
        ? shift['cash_register']
        : null;

    return CashSessionState(
      sessionId: asText(session['id']),
      shiftId: asText(session['shift_id']),
      registerName: register is Map<String, dynamic>
          ? asText(register['name'])
          : null,
      openingAmount: asDouble(session['opening_amount']),
      expectedAmount: asDouble(
        json['expected_amount'] ??
            (shift is Map<String, dynamic> ? shift['expected_amount'] : null),
      ),
      openedAt: asDate(session['opened_at']),
    );
  }
}

class CashMovement {
  const CashMovement({
    required this.id,
    required this.type,
    required this.amount,
    this.reason,
    this.performedBy,
    this.occurredAt,
  });

  final String id;
  final String type;
  final double amount;
  final String? reason;
  final String? performedBy;
  final DateTime? occurredAt;

  factory CashMovement.fromJson(Map<String, dynamic> json) {
    return CashMovement(
      id: '${json['id']}',
      type: asText(json['movement_type']) ?? '',
      amount: asDouble(json['amount_delta']),
      reason: asText(json['reason']),
      performedBy: asText(json['performed_by']),
      occurredAt: asDate(json['occurred_at']),
    );
  }
}

class CashCloseResult {
  const CashCloseResult({
    required this.expectedAmount,
    required this.countedAmount,
    required this.differenceAmount,
  });

  final double expectedAmount;
  final double countedAmount;
  final double differenceAmount;

  factory CashCloseResult.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    return CashCloseResult(
      expectedAmount: asDouble(data['expected_amount']),
      countedAmount: asDouble(data['counted_amount']),
      differenceAmount: asDouble(data['difference_amount']),
    );
  }
}

class SaleCartLine {
  SaleCartLine({required this.product, this.quantity = 1});

  final ProductOption product;
  double quantity;

  double get subtotal => product.price * quantity;

  double get total => subtotal * (1 + product.taxRate);
}

class SaleSummary {
  const SaleSummary({
    required this.id,
    required this.number,
    required this.total,
    required this.status,
    this.soldAt,
    this.paidAmount = 0,
    this.creditAmount = 0,
    this.customerId,
  });

  final String id;
  final String number;
  final double total;
  final String status;
  final DateTime? soldAt;
  final double paidAmount;
  final double creditAmount;
  final String? customerId;

  factory SaleSummary.fromJson(Map<String, dynamic> json) {
    return SaleSummary(
      id: '${json['id']}',
      number: asText(json['sale_number']) ?? 'Venta',
      total: asDouble(json['total']),
      status: asText(json['status']) ?? 'unknown',
      soldAt: asDate(json['sold_at']),
      paidAmount: asDouble(json['paid_amount']),
      creditAmount: asDouble(json['credit_amount']),
      customerId: asText(json['customer_id']),
    );
  }
}

class SaleLine {
  const SaleLine({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.total,
    this.sku,
  });

  final String id;
  final String name;
  final double quantity;
  final double unitPrice;
  final double total;
  final String? sku;

  factory SaleLine.fromJson(Map<String, dynamic> json) {
    return SaleLine(
      id: '${json['id']}',
      name: asText(json['product_name_snapshot']) ?? 'Producto',
      quantity: asDouble(json['quantity_base']),
      unitPrice: asDouble(json['unit_price_snapshot']),
      total: asDouble(json['total']),
      sku: asText(json['sku_snapshot']),
    );
  }
}

class SaleDetail {
  const SaleDetail({
    required this.summary,
    required this.items,
    this.customerName,
    this.paymentMethodName,
  });

  final SaleSummary summary;
  final List<SaleLine> items;
  final String? customerName;
  final String? paymentMethodName;

  factory SaleDetail.fromJson(Map<String, dynamic> json) {
    final items = json['items'];
    final payment = json['payment'];
    return SaleDetail(
      summary: SaleSummary.fromJson(json),
      items: items is List
          ? [
              for (final item in items)
                if (item is Map<String, dynamic>) SaleLine.fromJson(item),
            ]
          : const <SaleLine>[],
      paymentMethodName: payment is Map<String, dynamic>
          ? asText(payment['payment_method_id'])
          : null,
      customerName: asText(json['customer_name']),
    );
  }
}

class SaleResult {
  const SaleResult({
    required this.saleId,
    required this.saleNumber,
    required this.total,
    required this.paidAmount,
    required this.creditAmount,
    required this.receivedAmount,
    required this.changeAmount,
    this.customerBalance,
    this.warnings = const <String>[],
    this.paymentMethodName,
  });
  final String saleId;
  final String saleNumber;
  final double total;
  final double paidAmount;
  final double creditAmount;
  final double receivedAmount;
  final double changeAmount;
  final double? customerBalance;
  final List<String> warnings;
  final String? paymentMethodName;

  factory SaleResult.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    final payment = data['payment_method'];
    final warnings = data['warnings'];
    return SaleResult(
      saleId: '${data['sale_id']}',
      saleNumber: asText(data['sale_number']) ?? 'Venta',
      total: asDouble(data['total']),
      paidAmount: asDouble(data['paid_amount']),
      creditAmount: asDouble(data['credit_amount']),
      receivedAmount: asDouble(data['received_amount']),
      changeAmount: asDouble(data['change_amount']),
      customerBalance: data['customer_balance'] == null
          ? null
          : asDouble(data['customer_balance']),
      warnings: warnings is List
          ? [
              for (final warning in warnings)
                if (warning is String) warning,
            ]
          : const <String>[],
      paymentMethodName: payment is Map<String, dynamic>
          ? asText(payment['name'])
          : null,
    );
  }
}

class CustomerSummary {
  const CustomerSummary({
    required this.id,
    required this.name,
    this.phone,
    this.email,
    this.balance = 0,
    this.creditLimit = 0,
    this.creditBlocked = false,
  });

  final String id;
  final String name;
  final String? phone;
  final String? email;
  final double balance;
  final double creditLimit;
  final bool creditBlocked;

  factory CustomerSummary.fromJson(Map<String, dynamic> json) {
    final credit = json['credit'];
    final creditMap = credit is Map<String, dynamic> ? credit : null;
    return CustomerSummary(
      id: '${json['id']}',
      name: asText(json['full_name']) ?? 'Cliente',
      phone: asText(json['phone']),
      email: asText(json['email']),
      balance: asDouble(creditMap?['current_balance']),
      creditLimit: asDouble(creditMap?['credit_limit']),
      creditBlocked: creditMap?['credit_blocked'] == true,
    );
  }
}

class CreditEntry {
  const CreditEntry({
    required this.type,
    required this.amount,
    this.description,
    this.occurredAt,
  });

  final String type;
  final double amount;
  final String? description;
  final DateTime? occurredAt;

  factory CreditEntry.fromJson(Map<String, dynamic> json) {
    return CreditEntry(
      type: asText(json['entry_type']) ?? '',
      amount: asDouble(json['amount_delta']),
      description: asText(json['description']),
      occurredAt: asDate(json['occurred_at']),
    );
  }
}

class CustomerAccount {
  const CustomerAccount({
    required this.customer,
    this.balance = 0,
    this.creditLimit = 0,
    this.creditBlocked = false,
    this.entries = const <CreditEntry>[],
  });

  final CustomerSummary customer;
  final double balance;
  final double creditLimit;
  final bool creditBlocked;
  final List<CreditEntry> entries;

  factory CustomerAccount.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    final customer = data['customer'];
    final credit = data['credit'];
    final creditMap = credit is Map<String, dynamic> ? credit : null;
    final entries = data['entries'];
    return CustomerAccount(
      customer: customer is Map<String, dynamic>
          ? CustomerSummary.fromJson(customer)
          : const CustomerSummary(id: '', name: 'Cliente'),
      balance: asDouble(creditMap?['current_balance']),
      creditLimit: asDouble(creditMap?['credit_limit']),
      creditBlocked: creditMap?['credit_blocked'] == true,
      entries: entries is List
          ? [
              for (final entry in entries)
                if (entry is Map<String, dynamic>) CreditEntry.fromJson(entry),
            ]
          : const <CreditEntry>[],
    );
  }
}

class CustomerPaymentResult {
  const CustomerPaymentResult({
    required this.amount,
    required this.balanceBefore,
    required this.balanceAfter,
  });

  final double amount;
  final double balanceBefore;
  final double balanceAfter;

  factory CustomerPaymentResult.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    return CustomerPaymentResult(
      amount: asDouble(data['amount']),
      balanceBefore: asDouble(data['balance_before']),
      balanceAfter: asDouble(data['balance_after']),
    );
  }
}

class ReceiptLine {
  const ReceiptLine({
    required this.name,
    required this.quantity,
    this.unit,
    this.unitPrice = 0,
    this.tax = 0,
    this.total = 0,
  });

  final String name;
  final double quantity;
  final String? unit;
  final double unitPrice;
  final double tax;
  final double total;

  factory ReceiptLine.fromJson(Map<String, dynamic> json) {
    return ReceiptLine(
      name: asText(json['name']) ?? 'Producto',
      quantity: asDouble(json['quantity']),
      unit: asText(json['unit']),
      unitPrice: asDouble(json['unit_price']),
      tax: asDouble(json['tax']),
      total: asDouble(json['total']),
    );
  }
}

class ReceiptData {
  const ReceiptData({
    required this.reprint,
    required this.saleNumber,
    this.status,
    this.date,
    this.businessName,
    this.branchName,
    this.cashierName,
    this.customerName,
    this.items = const <ReceiptLine>[],
    this.subtotal = 0,
    this.discountTotal = 0,
    this.taxTotal = 0,
    this.total = 0,
    this.paidAmount = 0,
    this.creditAmount = 0,
    this.paymentMethod,
    this.paymentAmount = 0,
  });

  final bool reprint;
  final String saleNumber;
  final String? status;
  final String? date;
  final String? businessName;
  final String? branchName;
  final String? cashierName;
  final String? customerName;
  final List<ReceiptLine> items;
  final double subtotal;
  final double discountTotal;
  final double taxTotal;
  final double total;
  final double paidAmount;
  final double creditAmount;
  final String? paymentMethod;
  final double paymentAmount;

  factory ReceiptData.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    final receipt = data['receipt'];
    final map = receipt is Map<String, dynamic> ? receipt : const {};
    final business = map['business'];
    final branch = map['branch'];
    final cashier = map['cashier'];
    final customer = map['customer'];
    final items = map['items'];
    final totals = map['totals'];
    final totalsMap = totals is Map<String, dynamic> ? totals : const {};
    final payment = map['payment'];
    final paymentMap = payment is Map<String, dynamic> ? payment : const {};

    return ReceiptData(
      reprint: data['reprint'] == true,
      saleNumber: asText(map['sale_number']) ?? 'Venta',
      status: asText(map['status']),
      date: asText(map['date']),
      businessName: business is Map<String, dynamic>
          ? asText(business['name'])
          : null,
      branchName: branch is Map<String, dynamic>
          ? asText(branch['name'])
          : null,
      cashierName: cashier is Map<String, dynamic>
          ? asText(cashier['name'])
          : null,
      customerName: customer is Map<String, dynamic>
          ? asText(customer['name'])
          : null,
      items: items is List
          ? [
              for (final item in items)
                if (item is Map<String, dynamic>) ReceiptLine.fromJson(item),
            ]
          : const <ReceiptLine>[],
      subtotal: asDouble(totalsMap['subtotal']),
      discountTotal: asDouble(totalsMap['discount_total']),
      taxTotal: asDouble(totalsMap['tax_total']),
      total: asDouble(totalsMap['total']),
      paidAmount: asDouble(totalsMap['paid_amount']),
      creditAmount: asDouble(totalsMap['credit_amount']),
      paymentMethod: paymentMap['method'] is String
          ? paymentMap['method'] as String
          : null,
      paymentAmount: asDouble(paymentMap['amount']),
    );
  }
}
