import 'package:flutter_test/flutter_test.dart';
import 'package:posly/features/orders/order_models.dart';

void main() {
  group('order models', () {
    test('OnlineOrderSummary interpreta estado y total', () {
      final order = OnlineOrderSummary.fromJson({
        'id': 'o1',
        'order_number': 'PED-001',
        'status': 'pending_approval',
        'payment_timing': 'pickup',
        'total': '245.00',
        'customer_name': 'María',
        'pickup_from': '2026-11-30T10:00:00-06:00',
      });

      expect(order.number, 'PED-001');
      expect(order.status, 'pending_approval');
      expect(order.paymentTiming, 'pickup');
      expect(order.total, 245);
      expect(order.customerName, 'María');
    });

    test('OnlineOrderDetail interpreta items, historial y cliente', () {
      final detail = OnlineOrderDetail.fromJson({
        'order': {
          'id': 'o1',
          'order_number': 'PED-001',
          'status': 'approved',
          'total': '50.00',
        },
        'items': [
          {
            'product_id': 'p1',
            'product_name_snapshot': 'Leche',
            'quantity_base': '2',
            'unit_price_snapshot': '25',
            'line_total': '50',
          },
        ],
        'history': [
          {
            'old_status': 'pending_approval',
            'new_status': 'approved',
            'change_note': 'Aprobado',
          },
        ],
        'customer': {'full_name': 'María', 'phone': '555'},
      });

      expect(detail.summary.status, 'approved');
      expect(detail.items.single.productName, 'Leche');
      expect(detail.history.single.newStatus, 'approved');
      expect(detail.customerName, 'María');
    });

    test('OnlineOrderPayments interpreta totales y pagos', () {
      final payments = OnlineOrderPayments.fromJson({
        'payments': [
          {
            'id': 'pay1',
            'amount': '150.00',
            'payment_method_code': 'CARD',
            'external_reference': 'REF-1',
          },
        ],
        'totals': {
          'paid_total': '150.00',
          'order_total': '200.00',
          'difference': '-50.00',
        },
      });

      expect(payments.paidTotal, 150);
      expect(payments.orderTotal, 200);
      expect(payments.difference, -50);
      expect(payments.isPaid, isFalse);
      expect(payments.payments.single.method, 'CARD');
    });

    test('OrderActionResult interpreta la venta generada al entregar', () {
      final result = OrderActionResult.fromJson({
        'order_id': 'o1',
        'order_number': 'PED-001',
        'status': 'delivered',
        'sale': {'sale_id': 's1', 'sale_number': 'V-001', 'total': '200.00'},
      });

      expect(result.status, 'delivered');
      expect(result.saleNumber, 'V-001');
      expect(result.total, 200);
    });
  });
}
