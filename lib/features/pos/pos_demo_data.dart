import '../commerce/commerce_models.dart';

const demoPosProducts = <ProductOption>[
  ProductOption(
    id: 'demo-leche',
    name: 'Leche entera 1 L',
    price: 28,
    sku: 'LEC-001',
    unit: 'PZA',
    stock: 24,
    taxRate: 0.16,
  ),
  ProductOption(
    id: 'demo-arroz',
    name: 'Arroz 1 kg',
    price: 32.5,
    sku: 'ARR-001',
    unit: 'PZA',
    stock: 18,
    taxRate: 0.16,
  ),
  ProductOption(
    id: 'demo-frijol',
    name: 'Frijol negro 1 kg',
    price: 39,
    sku: 'FRI-001',
    unit: 'PZA',
    stock: 12,
    taxRate: 0.16,
  ),
  ProductOption(
    id: 'demo-refresco',
    name: 'Refresco 600 ml',
    price: 18.5,
    sku: 'REF-600',
    unit: 'PZA',
    stock: 36,
    taxRate: 0.16,
  ),
];

const demoPosPaymentMethods = <PaymentMethodOption>[
  PaymentMethodOption(
    id: 'demo-cash',
    code: 'CASH',
    name: 'Efectivo',
    isDigital: false,
  ),
  PaymentMethodOption(
    id: 'demo-card',
    code: 'CARD',
    name: 'Tarjeta',
    isDigital: true,
  ),
];

const demoPosCustomers = <CustomerSummary>[
  CustomerSummary(
    id: 'demo-maria',
    name: 'María López',
    phone: '555 010 2040',
    balance: 320,
    creditLimit: 500,
  ),
  CustomerSummary(
    id: 'demo-carlos',
    name: 'Carlos Ruiz',
    phone: '555 010 2078',
    balance: 185,
    creditLimit: 300,
  ),
];

const demoPosSales = <SaleSummary>[
  SaleSummary(
    id: 'demo-sale-1',
    number: 'V-DEMO-1042',
    total: 186.5,
    status: 'confirmed',
  ),
  SaleSummary(
    id: 'demo-sale-2',
    number: 'V-DEMO-1041',
    total: 92,
    status: 'confirmed',
  ),
];
