import '../purchasing/purchasing_models.dart';

const demoSuppliers = <SupplierSummary>[
  SupplierSummary(
    id: 'demo-supplier-1',
    tradeName: 'Distribuidora del Norte',
    legalName: 'Distribuidora del Norte SA de CV',
    phone: '555 100 3000',
    creditDays: 15,
  ),
  SupplierSummary(
    id: 'demo-supplier-2',
    tradeName: 'Lácteos Central',
    phone: '555 100 4050',
    creditDays: 0,
  ),
];

const demoVisits = <SupplierVisitSummary>[
  SupplierVisitSummary(
    id: 'demo-visit-1',
    supplierId: 'demo-supplier-1',
    supplierName: 'Distribuidora del Norte',
    status: 'scheduled',
    notes: 'Visita de reposición semanal',
  ),
];

const demoVisitItems = <VisitItem>[
  VisitItem(
    id: 'demo-visit-item-1',
    productId: 'demo-leche',
    productName: 'Leche entera 1 L',
    offered: 24,
    purchased: 12,
    pending: 12,
    offeredPrice: 22.5,
    status: 'offered',
  ),
];

const demoOffers = <SupplierOffer>[
  SupplierOffer(
    id: 'demo-price-1',
    offerId: 'demo-offer-1',
    supplierId: 'demo-supplier-1',
    supplierName: 'Distribuidora del Norte',
    productId: 'demo-leche',
    productName: 'Leche entera 1 L',
    price: 22.5,
    status: 'pending',
    currency: 'MXN',
  ),
];

const demoPurchases = <PurchaseSummary>[
  PurchaseSummary(
    id: 'demo-purchase-1',
    number: 'C-DEMO-001',
    supplierId: 'demo-supplier-1',
    supplierName: 'Distribuidora del Norte',
    condition: 'credit',
    paymentStatus: 'pending',
    total: 4250,
    subtotal: 4250,
  ),
];

const demoPurchaseLists = <PurchaseListSummary>[
  PurchaseListSummary(
    id: 'demo-list-1',
    number: 'LC-DEMO-001',
    type: 'recommended',
    status: 'active',
  ),
];

const demoPurchaseListItems = <PurchaseListItem>[
  PurchaseListItem(
    id: 'demo-list-item-1',
    productId: 'demo-frijol',
    productName: 'Frijol negro 1 kg',
    supplierName: 'Distribuidora del Norte',
    recommended: 6,
    planned: 6,
    estimatedUnitPrice: 32,
    estimatedTotal: 192,
    priority: 'high',
    status: 'pending',
  ),
  PurchaseListItem(
    id: 'demo-list-item-2',
    productId: 'demo-leche',
    productName: 'Leche entera 1 L',
    supplierName: 'Distribuidora del Norte',
    recommended: 12,
    planned: 12,
    estimatedUnitPrice: 22.5,
    estimatedTotal: 270,
    priority: 'medium',
    status: 'pending',
  ),
];

const demoMissing = <MissingProduct>[
  MissingProduct(
    productId: 'demo-frijol',
    name: 'Frijol negro 1 kg',
    onHand: 4,
    minimumStock: 10,
    missingQuantity: 6,
    outOfStock: false,
  ),
  MissingProduct(
    productId: 'demo-refresco',
    name: 'Refresco 600 ml',
    onHand: 0,
    minimumStock: 6,
    missingQuantity: 6,
    outOfStock: true,
  ),
];
