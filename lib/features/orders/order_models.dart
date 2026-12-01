import '../commerce/commerce_models.dart';

class OnlineOrderSummary {
  const OnlineOrderSummary({
    required this.id,
    required this.number,
    required this.status,
    this.pickupFrom,
    this.pickupUntil,
    this.paymentTiming,
    this.total = 0,
    this.createdAt,
    this.storefrontName,
    this.customerName,
  });

  final String id;
  final String number;
  final String status;
  final DateTime? pickupFrom;
  final DateTime? pickupUntil;
  final String? paymentTiming;
  final double total;
  final DateTime? createdAt;
  final String? storefrontName;
  final String? customerName;

  factory OnlineOrderSummary.fromJson(Map<String, dynamic> json) {
    return OnlineOrderSummary(
      id: '${json['id']}',
      number: asText(json['order_number']) ?? 'Pedido',
      status: asText(json['status']) ?? 'pending_approval',
      pickupFrom: asDate(json['pickup_from']),
      pickupUntil: asDate(json['pickup_until']),
      paymentTiming: asText(json['payment_timing']),
      total: asDouble(json['total']),
      createdAt: asDate(json['created_at']),
      storefrontName: asText(json['storefront_name']),
      customerName: asText(json['customer_name']),
    );
  }
}

class OnlineOrderItem {
  const OnlineOrderItem({
    required this.productName,
    this.productId = '',
    this.quantity = 0,
    this.unitPrice = 0,
    this.tax = 0,
    this.total = 0,
  });

  final String productId;
  final String productName;
  final double quantity;
  final double unitPrice;
  final double tax;
  final double total;

  factory OnlineOrderItem.fromJson(Map<String, dynamic> json) {
    return OnlineOrderItem(
      productId: '${json['product_id']}',
      productName: asText(json['product_name_snapshot']) ?? 'Producto',
      quantity: asDouble(json['quantity_base']),
      unitPrice: asDouble(json['unit_price_snapshot']),
      tax: asDouble(json['tax_amount']),
      total: asDouble(json['line_total']),
    );
  }
}

class OrderHistoryEntry {
  const OrderHistoryEntry({
    this.oldStatus,
    this.newStatus,
    this.note,
    this.changedAt,
  });

  final String? oldStatus;
  final String? newStatus;
  final String? note;
  final DateTime? changedAt;

  factory OrderHistoryEntry.fromJson(Map<String, dynamic> json) {
    return OrderHistoryEntry(
      oldStatus: asText(json['old_status']),
      newStatus: asText(json['new_status']),
      note: asText(json['change_note']),
      changedAt: asDate(json['changed_at']),
    );
  }
}

class OnlineOrderDetail {
  const OnlineOrderDetail({
    required this.summary,
    this.items = const <OnlineOrderItem>[],
    this.history = const <OrderHistoryEntry>[],
    this.customerName,
    this.customerPhone,
    this.customerEmail,
  });

  final OnlineOrderSummary summary;
  final List<OnlineOrderItem> items;
  final List<OrderHistoryEntry> history;
  final String? customerName;
  final String? customerPhone;
  final String? customerEmail;

  factory OnlineOrderDetail.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    final order = data['order'];
    final items = data['items'];
    final history = data['history'];
    final customer = data['customer'];
    final customerMap = customer is Map<String, dynamic> ? customer : const {};
    return OnlineOrderDetail(
      summary: order is Map<String, dynamic>
          ? OnlineOrderSummary.fromJson({
              ...order,
              'customer_name': customerMap['full_name'],
            })
          : const OnlineOrderSummary(
              id: '',
              number: 'Pedido',
              status: 'pending_approval',
            ),
      items: items is List
          ? [
              for (final item in items)
                if (item is Map<String, dynamic>)
                  OnlineOrderItem.fromJson(item),
            ]
          : const <OnlineOrderItem>[],
      history: history is List
          ? [
              for (final entry in history)
                if (entry is Map<String, dynamic>)
                  OrderHistoryEntry.fromJson(entry),
            ]
          : const <OrderHistoryEntry>[],
      customerName: asText(customerMap['full_name']),
      customerPhone: asText(customerMap['phone']),
      customerEmail: asText(customerMap['email']),
    );
  }
}

class OnlinePaymentEntry {
  const OnlinePaymentEntry({
    required this.id,
    required this.amount,
    this.method,
    this.reference,
    this.paidAt,
  });

  final String id;
  final double amount;
  final String? method;
  final String? reference;
  final DateTime? paidAt;

  factory OnlinePaymentEntry.fromJson(Map<String, dynamic> json) {
    return OnlinePaymentEntry(
      id: '${json['id']}',
      amount: asDouble(json['amount']),
      method:
          asText(json['payment_method_code']) ??
          asText(json['payment_method_id']),
      reference: asText(json['external_reference']),
      paidAt: asDate(json['paid_at']),
    );
  }
}

class OnlineOrderPayments {
  const OnlineOrderPayments({
    this.paidTotal = 0,
    this.orderTotal = 0,
    this.difference = 0,
    this.payments = const <OnlinePaymentEntry>[],
  });

  final double paidTotal;
  final double orderTotal;
  final double difference;
  final List<OnlinePaymentEntry> payments;

  bool get isPaid => paidTotal + 0.005 >= orderTotal;

  factory OnlineOrderPayments.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    final totals = data['totals'];
    final totalsMap = totals is Map<String, dynamic> ? totals : const {};
    final payments = data['payments'];
    return OnlineOrderPayments(
      paidTotal: asDouble(totalsMap['paid_total']),
      orderTotal: asDouble(totalsMap['order_total']),
      difference: asDouble(totalsMap['difference']),
      payments: payments is List
          ? [
              for (final payment in payments)
                if (payment is Map<String, dynamic>)
                  OnlinePaymentEntry.fromJson(payment),
            ]
          : const <OnlinePaymentEntry>[],
    );
  }
}

class OrderReconciliationRow {
  const OrderReconciliationRow({
    required this.id,
    required this.number,
    required this.status,
    this.orderTotal = 0,
    this.paidTotal = 0,
    this.difference = 0,
    this.needsReview = false,
  });

  final String id;
  final String number;
  final String status;
  final double orderTotal;
  final double paidTotal;
  final double difference;
  final bool needsReview;

  factory OrderReconciliationRow.fromJson(Map<String, dynamic> json) {
    return OrderReconciliationRow(
      id: '${json['id']}',
      number: asText(json['order_number']) ?? 'Pedido',
      status: asText(json['status']) ?? '',
      orderTotal: asDouble(json['order_total']),
      paidTotal: asDouble(json['paid_total']),
      difference: asDouble(json['difference']),
      needsReview: json['needs_review'] == true,
    );
  }
}

class OrderActionResult {
  const OrderActionResult({
    required this.orderId,
    required this.number,
    required this.status,
    this.saleId,
    this.saleNumber,
    this.total,
  });

  final String orderId;
  final String number;
  final String status;
  final String? saleId;
  final String? saleNumber;
  final double? total;

  factory OrderActionResult.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    final sale = data['sale'];
    final saleMap = sale is Map<String, dynamic> ? sale : const {};
    return OrderActionResult(
      orderId: '${data['order_id'] ?? data['id'] ?? ''}',
      number: asText(data['order_number']) ?? 'Pedido',
      status: asText(data['status']) ?? '',
      saleId: asText(saleMap['sale_id']),
      saleNumber: asText(saleMap['sale_number']),
      total: saleMap['total'] == null ? null : asDouble(saleMap['total']),
    );
  }
}
