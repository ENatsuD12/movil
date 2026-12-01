import '../commerce/commerce_models.dart';

class SupplierSummary {
  const SupplierSummary({
    required this.id,
    required this.tradeName,
    this.legalName,
    this.taxId,
    this.email,
    this.phone,
    this.creditDays = 0,
    this.isActive = true,
  });

  final String id;
  final String tradeName;
  final String? legalName;
  final String? taxId;
  final String? email;
  final String? phone;
  final int creditDays;
  final bool isActive;

  factory SupplierSummary.fromJson(Map<String, dynamic> json) {
    return SupplierSummary(
      id: '${json['id']}',
      tradeName: asText(json['trade_name']) ?? 'Proveedor',
      legalName: asText(json['legal_name']),
      taxId: asText(json['tax_id']),
      email: asText(json['email']),
      phone: asText(json['phone']),
      creditDays: (json['default_credit_days'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] != false,
    );
  }
}

class SupplierDraft {
  const SupplierDraft({
    required this.tradeName,
    this.legalName,
    this.taxId,
    this.email,
    this.phone,
    this.creditDays = 0,
    this.notes,
    this.isActive = true,
  });

  final String tradeName;
  final String? legalName;
  final String? taxId;
  final String? email;
  final String? phone;
  final int creditDays;
  final String? notes;
  final bool isActive;

  Map<String, Object?> toJson() => {
    'trade_name': tradeName,
    'legal_name': ?legalName,
    'tax_id': ?taxId,
    'email': ?email,
    'phone': ?phone,
    'default_credit_days': creditDays,
    'notes': ?notes,
    'is_active': isActive,
  };
}

class SupplierVisitSummary {
  const SupplierVisitSummary({
    required this.id,
    required this.supplierId,
    required this.supplierName,
    required this.status,
    this.scheduledFor,
    this.notes,
  });

  final String id;
  final String supplierId;
  final String supplierName;
  final String status;
  final DateTime? scheduledFor;
  final String? notes;

  factory SupplierVisitSummary.fromJson(Map<String, dynamic> json) {
    return SupplierVisitSummary(
      id: '${json['id']}',
      supplierId: '${json['supplier_id'] ?? ''}',
      supplierName: asText(json['supplier_name']) ?? 'Proveedor',
      status: asText(json['status']) ?? 'scheduled',
      scheduledFor: asDate(json['scheduled_for']),
      notes: asText(json['notes']),
    );
  }
}

class VisitItem {
  const VisitItem({
    required this.id,
    required this.productId,
    required this.productName,
    this.offerId,
    this.offered = 0,
    this.purchased = 0,
    this.pending = 0,
    this.offeredPrice,
    this.status = 'offered',
    this.reason,
  });

  final String id;
  final String productId;
  final String productName;
  final String? offerId;
  final double offered;
  final double purchased;
  final double pending;
  final double? offeredPrice;
  final String status;
  final String? reason;

  factory VisitItem.fromJson(Map<String, dynamic> json) {
    return VisitItem(
      id: '${json['id']}',
      productId: '${json['product_id']}',
      productName: asText(json['product_name']) ?? 'Producto',
      offerId: asText(json['offer_id']),
      offered: asDouble(json['offered_quantity']),
      purchased: asDouble(json['purchased_quantity']),
      pending: asDouble(json['pending_quantity']),
      offeredPrice: json['offered_unit_price'] == null
          ? null
          : asDouble(json['offered_unit_price']),
      status: asText(json['status']) ?? 'offered',
      reason: asText(json['not_purchased_reason']),
    );
  }
}

class SupplierVisitDetail {
  const SupplierVisitDetail({
    required this.summary,
    this.items = const <VisitItem>[],
  });

  final SupplierVisitSummary summary;
  final List<VisitItem> items;

  factory SupplierVisitDetail.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    final visit = data['visit'];
    final items = data['items'];
    return SupplierVisitDetail(
      summary: visit is Map<String, dynamic>
          ? SupplierVisitSummary.fromJson(visit)
          : const SupplierVisitSummary(
              id: '',
              supplierId: '',
              supplierName: 'Proveedor',
              status: 'scheduled',
            ),
      items: items is List
          ? [
              for (final item in items)
                if (item is Map<String, dynamic>) VisitItem.fromJson(item),
            ]
          : const <VisitItem>[],
    );
  }
}

class SupplierOffer {
  const SupplierOffer({
    required this.id,
    required this.offerId,
    required this.supplierName,
    required this.productName,
    required this.price,
    required this.status,
    this.supplierId,
    this.productId,
    this.currency,
  });

  final String id;
  final String offerId;
  final String supplierName;
  final String productName;
  final double price;
  final String status;
  final String? supplierId;
  final String? productId;
  final String? currency;

  factory SupplierOffer.fromJson(Map<String, dynamic> json) {
    return SupplierOffer(
      id: '${json['id']}',
      offerId: '${json['offer_id'] ?? json['id']}',
      supplierId: asText(json['supplier_id']),
      supplierName: asText(json['supplier_name']) ?? 'Proveedor',
      productId: asText(json['product_id']),
      productName: asText(json['product_name']) ?? 'Producto',
      price: asDouble(json['offered_price'] ?? json['current_price']),
      status: asText(json['approval_status']) ?? 'pending',
      currency: asText(json['currency']),
    );
  }
}

class PurchaseSummary {
  const PurchaseSummary({
    required this.id,
    required this.number,
    required this.supplierName,
    required this.condition,
    required this.paymentStatus,
    required this.total,
    this.supplierId,
    this.subtotal = 0,
    this.taxTotal = 0,
    this.purchasedAt,
    this.dueAt,
    this.invoiceReference,
  });

  final String id;
  final String number;
  final String supplierName;
  final String condition;
  final String paymentStatus;
  final double total;
  final String? supplierId;
  final double subtotal;
  final double taxTotal;
  final DateTime? purchasedAt;
  final DateTime? dueAt;
  final String? invoiceReference;

  bool get isPending => paymentStatus == 'pending';

  factory PurchaseSummary.fromJson(Map<String, dynamic> json) {
    return PurchaseSummary(
      id: '${json['id']}',
      number: asText(json['purchase_number']) ?? 'Compra',
      supplierId: asText(json['supplier_id']),
      supplierName: asText(json['supplier_name']) ?? 'Proveedor',
      condition: asText(json['payment_condition']) ?? 'cash',
      paymentStatus: asText(json['payment_status']) ?? 'pending',
      subtotal: asDouble(json['subtotal']),
      taxTotal: asDouble(json['tax_total']),
      total: asDouble(json['total']),
      purchasedAt: asDate(json['purchased_at']),
      dueAt: asDate(json['payment_due_at']),
      invoiceReference: asText(json['invoice_reference']),
    );
  }
}

class PurchaseLine {
  const PurchaseLine({
    required this.id,
    required this.productName,
    required this.purchaseQuantity,
    required this.factor,
    required this.baseQuantity,
    required this.purchaseUnitPrice,
    required this.baseUnitCost,
    required this.subtotal,
    this.productId,
  });

  final String id;
  final String productName;
  final double purchaseQuantity;
  final double factor;
  final double baseQuantity;
  final double purchaseUnitPrice;
  final double baseUnitCost;
  final double subtotal;
  final String? productId;

  factory PurchaseLine.fromJson(Map<String, dynamic> json) {
    return PurchaseLine(
      id: '${json['id']}',
      productId: asText(json['product_id']),
      productName: asText(json['product_name']) ?? 'Producto',
      purchaseQuantity: asDouble(json['purchase_quantity']),
      factor: asDouble(json['base_units_per_purchase_unit']),
      baseQuantity: asDouble(json['base_quantity']),
      purchaseUnitPrice: asDouble(json['purchase_unit_price']),
      baseUnitCost: asDouble(json['base_unit_cost']),
      subtotal: asDouble(json['line_subtotal']),
    );
  }
}

class PurchaseDetail {
  const PurchaseDetail({
    required this.summary,
    this.lines = const <PurchaseLine>[],
  });

  final PurchaseSummary summary;
  final List<PurchaseLine> lines;

  factory PurchaseDetail.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    final purchase = data['purchase'];
    final lines = data['lines'];
    return PurchaseDetail(
      summary: purchase is Map<String, dynamic>
          ? PurchaseSummary.fromJson(purchase)
          : const PurchaseSummary(
              id: '',
              number: 'Compra',
              supplierName: 'Proveedor',
              condition: 'cash',
              paymentStatus: 'pending',
              total: 0,
            ),
      lines: lines is List
          ? [
              for (final line in lines)
                if (line is Map<String, dynamic>) PurchaseLine.fromJson(line),
            ]
          : const <PurchaseLine>[],
    );
  }
}

class PurchaseResult {
  const PurchaseResult({
    required this.purchaseId,
    required this.number,
    required this.total,
    required this.condition,
    required this.paymentStatus,
  });

  final String purchaseId;
  final String number;
  final double total;
  final String condition;
  final String paymentStatus;

  factory PurchaseResult.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    return PurchaseResult(
      purchaseId: '${data['purchase_id']}',
      number: asText(data['purchase_number']) ?? 'Compra',
      total: asDouble(data['total']),
      condition: asText(data['payment_condition']) ?? 'cash',
      paymentStatus: asText(data['payment_status']) ?? 'paid',
    );
  }
}

class PurchaseListSummary {
  const PurchaseListSummary({
    required this.id,
    required this.number,
    required this.type,
    required this.status,
    this.targetDate,
    this.createdAt,
  });

  final String id;
  final String number;
  final String type;
  final String status;
  final DateTime? targetDate;
  final DateTime? createdAt;

  factory PurchaseListSummary.fromJson(Map<String, dynamic> json) {
    return PurchaseListSummary(
      id: '${json['id']}',
      number: asText(json['list_number']) ?? 'Lista',
      type: asText(json['list_type']) ?? 'recommended',
      status: asText(json['status']) ?? 'active',
      targetDate: asDate(json['target_purchase_date']),
      createdAt: asDate(json['created_at']),
    );
  }
}

class PurchaseListItem {
  const PurchaseListItem({
    required this.id,
    required this.productName,
    required this.status,
    required this.priority,
    this.productId = '',
    this.supplierName,
    this.recommended = 0,
    this.planned = 0,
    this.purchased = 0,
    this.estimatedUnitPrice,
    this.estimatedTotal,
    this.reason,
    this.desiredDate,
  });

  final String id;
  final String productId;
  final String productName;
  final String? supplierName;
  final double recommended;
  final double planned;
  final double purchased;
  final double? estimatedUnitPrice;
  final double? estimatedTotal;
  final String priority;
  final String status;
  final String? reason;
  final DateTime? desiredDate;

  factory PurchaseListItem.fromJson(Map<String, dynamic> json) {
    return PurchaseListItem(
      id: '${json['id']}',
      productId: '${json['product_id']}',
      productName: asText(json['product_name']) ?? 'Producto',
      supplierName: asText(json['supplier_name']),
      recommended: asDouble(json['recommended_quantity']),
      planned: asDouble(json['planned_quantity']),
      purchased: asDouble(json['purchased_quantity']),
      estimatedUnitPrice: json['estimated_unit_price'] == null
          ? null
          : asDouble(json['estimated_unit_price']),
      estimatedTotal: json['estimated_total'] == null
          ? null
          : asDouble(json['estimated_total']),
      priority: asText(json['priority']) ?? 'medium',
      status: asText(json['status']) ?? 'pending',
      reason: asText(json['reason']),
      desiredDate: asDate(json['desired_purchase_date']),
    );
  }
}

class PurchaseListDetail {
  const PurchaseListDetail({
    required this.summary,
    this.items = const <PurchaseListItem>[],
  });

  final PurchaseListSummary summary;
  final List<PurchaseListItem> items;

  factory PurchaseListDetail.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    final list = data['list'];
    final items = data['items'];
    return PurchaseListDetail(
      summary: list is Map<String, dynamic>
          ? PurchaseListSummary.fromJson(list)
          : const PurchaseListSummary(
              id: '',
              number: 'Lista',
              type: 'recommended',
              status: 'active',
            ),
      items: items is List
          ? [
              for (final item in items)
                if (item is Map<String, dynamic>)
                  PurchaseListItem.fromJson(item),
            ]
          : const <PurchaseListItem>[],
    );
  }
}

class MissingProduct {
  const MissingProduct({
    required this.productId,
    required this.name,
    this.onHand = 0,
    this.minimumStock = 0,
    this.missingQuantity = 0,
    this.outOfStock = false,
  });

  final String productId;
  final String name;
  final double onHand;
  final double minimumStock;
  final double missingQuantity;
  final bool outOfStock;

  factory MissingProduct.fromJson(Map<String, dynamic> json) {
    return MissingProduct(
      productId: '${json['product_id']}',
      name: asText(json['name']) ?? 'Producto',
      onHand: asDouble(json['on_hand_quantity']),
      minimumStock: asDouble(json['minimum_stock']),
      missingQuantity: asDouble(json['missing_quantity']),
      outOfStock: json['out_of_stock'] == true,
    );
  }
}

class RecommendationResult {
  const RecommendationResult({
    required this.runId,
    required this.listId,
    required this.listNumber,
    required this.analysisDays,
    required this.coverageDays,
    required this.availableCash,
    required this.itemsCount,
  });

  final String runId;
  final String listId;
  final String listNumber;
  final int analysisDays;
  final int coverageDays;
  final double availableCash;
  final int itemsCount;

  factory RecommendationResult.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    final items = data['items'];
    return RecommendationResult(
      runId: '${data['run_id']}',
      listId: '${data['purchase_list_id']}',
      listNumber: asText(data['list_number']) ?? 'Lista',
      analysisDays: (data['analysis_days'] as num?)?.toInt() ?? 30,
      coverageDays: (data['coverage_days'] as num?)?.toInt() ?? 7,
      availableCash: asDouble(data['available_cash']),
      itemsCount: items is List ? items.length : 0,
    );
  }
}
