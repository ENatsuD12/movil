import 'offline_models.dart';

final demoOfflineOperations = <OfflineOperation>[
  OfflineOperation(
    id: 'demo-offline-1',
    type: 'sale.create',
    payload: const {
      'items': [
        {'product_id': 'demo-leche', 'quantity': '2'},
      ],
    },
    createdAt: DateTime.now().subtract(const Duration(minutes: 12)),
    error: 'Sin conexión',
  ),
];

final demoOfflineAllocation = OfflineAllocation(
  id: 'demo-allocation-1',
  validUntil: DateTime.now().add(const Duration(hours: 1)),
  items: const [
    AllocationItem(
      productId: 'demo-leche',
      name: 'Leche entera 1 L',
      allocated: 24,
    ),
    AllocationItem(productId: 'demo-arroz', name: 'Arroz 1 kg', allocated: 18),
  ],
);

const demoOfflineConflicts = <SyncConflict>[
  SyncConflict(
    id: 'demo-conflict-1',
    operationId: 'demo-operation-1',
    type: 'insufficient_stock',
    status: 'open',
    details: {'message': 'No hay existencia suficiente para sincronizar.'},
  ),
];
