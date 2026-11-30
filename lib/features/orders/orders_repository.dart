import '../../core/api/api_client.dart';
import 'order_models.dart';

class OrdersRepository {
  OrdersRepository({required this.api, required this.token});

  final ApiClient api;
  final String? token;

  Future<List<OnlineOrderSummary>> fetchOrders({String? status}) async {
    final params = <String>['per_page=100'];
    if (status != null && status.isNotEmpty) params.add('status=$status');
    final data = await api.getJson(
      'online-orders?${params.join('&')}',
      token: token,
    );
    if (data is! List) return const <OnlineOrderSummary>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) OnlineOrderSummary.fromJson(item),
    ];
  }

  Future<OnlineOrderDetail> fetchOrder(String id) async {
    final data = await api.getJson('online-orders/$id', token: token);
    return OnlineOrderDetail.fromJson(data);
  }

  Future<void> approve(String id) async {
    await api.postJson('online-orders/$id/approve', token: token, body: {});
  }

  Future<void> reject(String id, {String? note}) async {
    await api.postJson(
      'online-orders/$id/reject',
      token: token,
      body: {if (note != null && note.trim().isNotEmpty) 'note': note.trim()},
    );
  }

  Future<void> prepare(String id) async {
    await api.postJson('online-orders/$id/prepare', token: token, body: {});
  }

  Future<void> ready(String id) async {
    await api.postJson('online-orders/$id/ready', token: token, body: {});
  }

  Future<void> cancel(String id, {String? note}) async {
    await api.postJson(
      'online-orders/$id/cancel',
      token: token,
      body: {if (note != null && note.trim().isNotEmpty) 'note': note.trim()},
    );
  }

  Future<OrderActionResult> deliver(
    String id, {
    String? paymentMethodId,
    double? receivedAmount,
  }) async {
    final data = await api.postJson(
      'online-orders/$id/deliver',
      token: token,
      body: {
        'payment_method_id': ?paymentMethodId,
        if (receivedAmount != null)
          'received_amount': receivedAmount.toStringAsFixed(2),
      },
    );
    return OrderActionResult.fromJson(data);
  }

  Future<OnlineOrderPayments> fetchPayments(String id) async {
    final data = await api.getJson('online-orders/$id/payments', token: token);
    return OnlineOrderPayments.fromJson(data);
  }

  Future<void> recordPayment(
    String id, {
    required String amount,
    String? paymentMethodId,
    String? reference,
  }) async {
    await api.postJson(
      'online-orders/$id/payments',
      token: token,
      body: {
        'amount': amount,
        'payment_method_id': ?paymentMethodId,
        if (reference != null && reference.trim().isNotEmpty)
          'external_reference': reference.trim(),
      },
    );
  }

  Future<List<OrderReconciliationRow>> fetchReconciliation({
    bool onlyReview = false,
  }) async {
    final path = onlyReview
        ? 'online-orders/reconciliation?only_review=true&per_page=100'
        : 'online-orders/reconciliation?per_page=100';
    final data = await api.getJson(path, token: token);
    if (data is! List) return const <OrderReconciliationRow>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) OrderReconciliationRow.fromJson(item),
    ];
  }
}
