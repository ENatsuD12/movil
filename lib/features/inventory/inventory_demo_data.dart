import 'inventory_models.dart';

const demoInventoryBalances = <InventoryBalance>[
  InventoryBalance(
    productId: 'demo-leche',
    name: 'Leche entera 1 L',
    sku: 'LEC-001',
    barcode: '7501000000017',
    onHand: 24,
    minimumStock: 10,
  ),
  InventoryBalance(
    productId: 'demo-arroz',
    name: 'Arroz 1 kg',
    sku: 'ARR-001',
    barcode: '7501000000024',
    onHand: 18,
    minimumStock: 8,
  ),
  InventoryBalance(
    productId: 'demo-frijol',
    name: 'Frijol negro 1 kg',
    sku: 'FRI-001',
    onHand: 4,
    minimumStock: 10,
    isLow: true,
  ),
  InventoryBalance(
    productId: 'demo-refresco',
    name: 'Refresco 600 ml',
    sku: 'REF-600',
    onHand: 0,
    minimumStock: 6,
    isLow: true,
    isOut: true,
  ),
];

const demoInventoryMovements = <InventoryMovement>[
  InventoryMovement(
    id: 'demo-mov-1',
    productName: 'Leche entera 1 L',
    type: 'sale_out',
    delta: -2,
    balanceAfter: 24,
    notes: 'Venta V-DEMO-1042',
    performedBy: 'Propietario Demo',
  ),
  InventoryMovement(
    id: 'demo-mov-2',
    productName: 'Arroz 1 kg',
    type: 'purchase_in',
    delta: 18,
    balanceAfter: 18,
    notes: 'Compra C-DEMO-01',
    performedBy: 'Propietario Demo',
  ),
];

const demoCounts = <InventoryCountSummary>[
  InventoryCountSummary(
    id: 'demo-count-1',
    number: 'CON-DEMO-001',
    status: 'draft',
    notes: 'Conteo de ejemplo',
  ),
];

const demoTransfers = <InventoryTransferSummary>[
  InventoryTransferSummary(
    id: 'demo-transfer-1',
    number: 'TR-DEMO-001',
    status: 'sent',
    fromBranch: 'Sucursal Centro',
    toBranch: 'Sucursal Norte',
  ),
];
