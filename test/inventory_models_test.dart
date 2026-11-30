import 'package:flutter_test/flutter_test.dart';
import 'package:posly/features/inventory/inventory_models.dart';

void main() {
  group('inventory models', () {
    test('InventoryBalance calcula bajo y agotado', () {
      final low = InventoryBalance.fromJson({
        'product_id': 'p1',
        'name': 'Frijol',
        'on_hand_quantity': '4.0000',
        'minimum_stock': '10.0000',
      });
      final out = InventoryBalance.fromJson({
        'product_id': 'p2',
        'name': 'Refresco',
        'on_hand_quantity': '0',
        'minimum_stock': '6',
      });

      expect(low.isLow, isTrue);
      expect(low.isOut, isFalse);
      expect(out.isOut, isTrue);
    });

    test('InventoryMovement interpreta delta y saldo', () {
      final movement = InventoryMovement.fromJson({
        'id': 'm1',
        'product_name': 'Leche',
        'movement_type': 'sale_out',
        'quantity_delta': '-2.0000',
        'balance_after': '24.0000',
        'occurred_at': '2026-11-29T10:00:00-06:00',
        'performed_by_name': 'Ana',
      });

      expect(movement.delta, -2);
      expect(movement.balanceAfter, 24);
      expect(movement.performedBy, 'Ana');
      expect(movement.type, 'sale_out');
    });

    test('InventoryCountDetail interpreta encabezado y líneas', () {
      final detail = InventoryCountDetail.fromJson({
        'count': {'id': 'c1', 'count_number': 'CON-001', 'status': 'draft'},
        'lines': [
          {
            'id': 'l1',
            'product_id': 'p1',
            'product_name': 'Leche',
            'expected_quantity': '24',
            'counted_quantity': '22',
            'difference_quantity': '-2',
          },
        ],
      });

      expect(detail.summary.number, 'CON-001');
      expect(detail.lines.single.productName, 'Leche');
      expect(detail.lines.single.difference, -2);
    });

    test('InventoryTransferDetail interpreta origen, destino y líneas', () {
      final detail = InventoryTransferDetail.fromJson({
        'transfer': {
          'id': 't1',
          'transfer_number': 'TR-001',
          'status': 'sent',
          'from_branch_name': 'Centro',
          'to_branch_name': 'Norte',
        },
        'lines': [
          {
            'id': 'l1',
            'product_id': 'p1',
            'product_name': 'Leche',
            'requested_quantity': '5',
            'sent_quantity': '5',
          },
        ],
      });

      expect(detail.summary.fromBranch, 'Centro');
      expect(detail.summary.toBranch, 'Norte');
      expect(detail.lines.single.sent, 5);
    });
  });
}
