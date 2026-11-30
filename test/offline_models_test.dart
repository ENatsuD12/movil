import 'package:flutter_test/flutter_test.dart';
import 'package:posly/features/offline/offline_models.dart';

void main() {
  group('offline models', () {
    test('OfflineOperation serializa y restaura payload', () {
      final operation = OfflineOperation(
        id: 'op-1',
        type: 'sale.create',
        payload: const {
          'items': [
            {'product_id': 'p1', 'quantity': '2'},
          ],
          'payment_method_id': 'm1',
        },
        createdAt: DateTime(2026, 11, 30, 10),
      );

      final restored = OfflineOperation.fromMap(operation.toMap());

      expect(restored.id, 'op-1');
      expect(restored.type, 'sale.create');
      expect(restored.payload['payment_method_id'], 'm1');
      expect(restored.status, 'pending');
      expect(restored.isPending, isTrue);
    });

    test('OfflineAllocation calcula disponible', () {
      final allocation = OfflineAllocation(
        id: 'a1',
        validUntil: DateTime(2026, 12, 1),
        items: const [
          AllocationItem(
            productId: 'p1',
            name: 'Leche',
            allocated: 10,
            consumed: 3,
          ),
        ],
      );

      expect(allocation.items.single.available, 7);
    });

    test('SyncConflict interpreta details JSON', () {
      final conflict = SyncConflict.fromJson({
        'id': 'c1',
        'sync_operation_id': 'op-1',
        'conflict_type': 'insufficient_stock',
        'status': 'open',
        'details': '{"message":"Sin stock"}',
      });

      expect(conflict.id, 'c1');
      expect(conflict.type, 'insufficient_stock');
      expect(conflict.details['message'], 'Sin stock');
    });
  });
}
