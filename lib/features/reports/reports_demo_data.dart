import 'reports_models.dart';

const demoDashboardSummary = DashboardSummary(
  todaySalesCount: 36,
  todaySalesTotal: 8450,
  monthSalesCount: 412,
  monthSalesTotal: 98240,
  inventoryItems: 128,
  inventoryValue: 42800,
  lowStock: 5,
  outOfStock: 2,
  receivablesCustomers: 7,
  receivablesTotal: 2140,
  pendingPurchasesCount: 3,
  pendingPurchasesTotal: 12500,
  cashOpen: true,
);

const demoSalesSummary = SalesSummaryReport(
  salesCount: 36,
  subtotal: 7284.48,
  taxTotal: 1165.52,
  total: 8450,
  averageTicket: 234.72,
  returnsTotal: 120,
  netSales: 8330,
  costOfGoodsSold: 6100,
  grossProfit: 1184.48,
  grossMarginPercent: 16.26,
);

const demoProductReport = <ProductReportRow>[
  ProductReportRow(
    productId: 'demo-leche',
    productName: 'Leche entera 1 L',
    units: 80,
    revenue: 2240,
    cost: 1800,
    margin: 440,
    marginPercent: 19.64,
  ),
  ProductReportRow(
    productId: 'demo-arroz',
    productName: 'Arroz 1 kg',
    units: 50,
    revenue: 1625,
    cost: 1300,
    margin: 325,
    marginPercent: 20,
  ),
];

const demoInventoryReport = InventoryReport(
  items: 128,
  inventoryValue: 42800,
  lowStock: 5,
  outOfStock: 2,
);

const demoCashReport = CashReport(
  sessions: 12,
  openingTotal: 12000,
  expectedTotal: 18250,
  countedTotal: 18120,
  differenceTotal: -130,
);

const demoReceivablesReport = ReceivablesReport(
  customersWithBalance: 7,
  totalReceivable: 2140,
);

const demoPurchasesReport = PurchasesReport(
  count: 5,
  total: 18100,
  pendingTotal: 12500,
);

const demoNotifications = <NotificationItem>[
  NotificationItem(
    id: 'demo-not-1',
    type: 'stock_low',
    title: 'Existencia baja',
    message: 'Frijol negro 1 kg está por debajo del mínimo.',
    severity: 'warning',
  ),
  NotificationItem(
    id: 'demo-not-2',
    type: 'order_new',
    title: 'Pedido nuevo',
    message: 'Hay un pedido Pick Up pendiente de aprobación.',
    severity: 'info',
  ),
];
