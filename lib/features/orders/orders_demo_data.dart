import 'order_models.dart';

const demoOnlineOrders = <OnlineOrderSummary>[
  OnlineOrderSummary(
    id: 'demo-order-1',
    number: 'PED-DEMO-001',
    status: 'pending_approval',
    paymentTiming: 'pickup',
    total: 245,
    customerName: 'María López',
    storefrontName: 'PoSly Demo',
  ),
  OnlineOrderSummary(
    id: 'demo-order-2',
    number: 'PED-DEMO-002',
    status: 'ready_for_pickup',
    paymentTiming: 'online',
    total: 186.5,
    customerName: 'Carlos Ruiz',
    storefrontName: 'PoSly Demo',
  ),
];

const demoOnlineOrderDetail = OnlineOrderDetail(
  summary: OnlineOrderSummary(
    id: 'demo-order-1',
    number: 'PED-DEMO-001',
    status: 'pending_approval',
    paymentTiming: 'pickup',
    total: 245,
    customerName: 'María López',
  ),
  items: [
    OnlineOrderItem(
      productId: 'demo-leche',
      productName: 'Leche entera 1 L',
      quantity: 4,
      unitPrice: 28,
      total: 112,
    ),
    OnlineOrderItem(
      productId: 'demo-arroz',
      productName: 'Arroz 1 kg',
      quantity: 3,
      unitPrice: 32.5,
      total: 97.5,
    ),
  ],
  history: [
    OrderHistoryEntry(
      newStatus: 'pending_approval',
      note: 'Pedido creado por el cliente',
    ),
  ],
  customerName: 'María López',
  customerPhone: '555 010 2040',
);

const demoOrderPayments = OnlineOrderPayments(
  paidTotal: 0,
  orderTotal: 245,
  difference: -245,
);

const demoReconciliation = <OrderReconciliationRow>[
  OrderReconciliationRow(
    id: 'demo-order-3',
    number: 'PED-DEMO-003',
    status: 'delivered',
    orderTotal: 200,
    paidTotal: 150,
    difference: -50,
    needsReview: true,
  ),
];
