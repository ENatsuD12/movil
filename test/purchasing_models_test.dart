import 'package:flutter_test/flutter_test.dart';
import 'package:posly/features/purchasing/purchasing_models.dart';

void main() {
  group('purchasing models', () {
    test('SupplierSummary y SupplierDraft usan los campos de Laravel', () {
      final supplier = SupplierSummary.fromJson({
        'id': 's1',
        'trade_name': 'Distribuidora del Norte',
        'phone': '5551003000',
        'default_credit_days': 15,
        'is_active': true,
      });
      const draft = SupplierDraft(
        tradeName: 'Distribuidora del Norte',
        phone: '5551003000',
        creditDays: 15,
      );

      expect(supplier.tradeName, 'Distribuidora del Norte');
      expect(supplier.creditDays, 15);
      expect(draft.toJson()['trade_name'], 'Distribuidora del Norte');
      expect(draft.toJson()['default_credit_days'], 15);
    });

    test('PurchaseSummary interpreta condición y estado de pago', () {
      final purchase = PurchaseSummary.fromJson({
        'id': 'p1',
        'purchase_number': 'C-001',
        'supplier_name': 'Distribuidora',
        'payment_condition': 'credit',
        'payment_status': 'pending',
        'subtotal': '100.00',
        'tax_total': '0.00',
        'total': '100.00',
        'purchased_at': '2026-11-29T10:00:00-06:00',
      });

      expect(purchase.number, 'C-001');
      expect(purchase.condition, 'credit');
      expect(purchase.paymentStatus, 'pending');
      expect(purchase.isPending, isTrue);
      expect(purchase.total, 100);
    });

    test('PurchaseDetail interpreta líneas de compra', () {
      final detail = PurchaseDetail.fromJson({
        'purchase': {
          'id': 'p1',
          'purchase_number': 'C-001',
          'supplier_name': 'Distribuidora',
          'payment_condition': 'cash',
          'payment_status': 'paid',
          'total': '232.00',
        },
        'lines': [
          {
            'id': 'l1',
            'product_id': 'prod-1',
            'product_name': 'Refresco',
            'purchase_quantity': '2',
            'base_units_per_purchase_unit': '12',
            'base_quantity': '24',
            'purchase_unit_price': '100',
            'base_unit_cost': '8.3333',
            'line_subtotal': '200',
          },
        ],
      });

      expect(detail.summary.paymentStatus, 'paid');
      expect(detail.lines.single.productName, 'Refresco');
      expect(detail.lines.single.baseQuantity, 24);
    });

    test('PurchaseListDetail interpreta prioridad y estado', () {
      final detail = PurchaseListDetail.fromJson({
        'list': {
          'id': 'l1',
          'list_number': 'LC-001',
          'list_type': 'recommended',
          'status': 'active',
        },
        'items': [
          {
            'id': 'i1',
            'product_id': 'p1',
            'product_name': 'Frijol',
            'recommended_quantity': '6',
            'planned_quantity': '6',
            'priority': 'high',
            'status': 'pending',
          },
        ],
      });

      expect(detail.summary.number, 'LC-001');
      expect(detail.items.single.priority, 'high');
      expect(detail.items.single.recommended, 6);
    });

    test('RecommendationResult interpreta corrida y lista generada', () {
      final result = RecommendationResult.fromJson({
        'run_id': 'r1',
        'purchase_list_id': 'l1',
        'list_number': 'LC-001',
        'analysis_days': 30,
        'coverage_days': 7,
        'available_cash': '1500.00',
        'items': [
          {'product_id': 'p1'},
          {'product_id': 'p2'},
        ],
      });

      expect(result.runId, 'r1');
      expect(result.listId, 'l1');
      expect(result.itemsCount, 2);
      expect(result.availableCash, 1500);
    });
  });
}
