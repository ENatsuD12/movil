import '../../core/api/api_client.dart';
import 'purchasing_models.dart';

class PurchasingRepository {
  PurchasingRepository({required this.api, required this.token});

  final ApiClient api;
  final String? token;

  // Proveedores
  Future<List<SupplierSummary>> fetchSuppliers({String search = ''}) async {
    final term = search.trim();
    final path = term.isEmpty
        ? 'suppliers?per_page=100'
        : 'suppliers?search=${Uri.encodeQueryComponent(term)}&per_page=100';
    final data = await api.getJson(path, token: token);
    if (data is! List) return const <SupplierSummary>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) SupplierSummary.fromJson(item),
    ];
  }

  Future<SupplierSummary> createSupplier(SupplierDraft draft) async {
    final data = await api.postJson(
      'suppliers',
      token: token,
      body: draft.toJson(),
    );
    if (data is Map<String, dynamic>) return SupplierSummary.fromJson(data);
    throw const ApiException('No se pudo crear el proveedor.');
  }

  Future<SupplierSummary> updateSupplier(String id, SupplierDraft draft) async {
    final data = await api.patchJson(
      'suppliers/$id',
      token: token,
      body: draft.toJson(),
    );
    if (data is Map<String, dynamic>) return SupplierSummary.fromJson(data);
    throw const ApiException('No se pudo actualizar el proveedor.');
  }

  // Visitas
  Future<List<SupplierVisitSummary>> fetchVisits() async {
    final data = await api.getJson(
      'supplier-visits?per_page=100',
      token: token,
    );
    if (data is! List) return const <SupplierVisitSummary>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) SupplierVisitSummary.fromJson(item),
    ];
  }

  Future<SupplierVisitDetail> fetchVisit(String id) async {
    final data = await api.getJson('supplier-visits/$id', token: token);
    return SupplierVisitDetail.fromJson(data);
  }

  Future<void> createVisit({
    required String supplierId,
    DateTime? scheduledFor,
    String? notes,
  }) async {
    await api.postJson(
      'supplier-visits',
      token: token,
      body: {
        'supplier_id': supplierId,
        if (scheduledFor != null)
          'scheduled_for': scheduledFor.toIso8601String(),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
  }

  Future<void> updateVisit(
    String id, {
    String? status,
    String? notes,
    DateTime? scheduledFor,
  }) async {
    await api.patchJson(
      'supplier-visits/$id',
      token: token,
      body: {
        'status': ?status,
        'notes': ?notes,
        if (scheduledFor != null)
          'scheduled_for': scheduledFor.toIso8601String(),
      },
    );
  }

  Future<void> addVisitItem({
    required String visitId,
    required String productId,
    double offered = 0,
    double purchased = 0,
    double pending = 0,
    double? offeredPrice,
    String status = 'offered',
    String? reason,
    DateTime? reconsiderOn,
  }) async {
    await api.postJson(
      'supplier-visits/$visitId/items',
      token: token,
      body: {
        'product_id': productId,
        'offered_quantity': offered.toString(),
        'purchased_quantity': purchased.toString(),
        'pending_quantity': pending.toString(),
        if (offeredPrice != null)
          'offered_unit_price': offeredPrice.toStringAsFixed(2),
        'status': status,
        if (reason != null && reason.trim().isNotEmpty)
          'not_purchased_reason': reason.trim(),
        if (reconsiderOn != null)
          'reconsider_on': reconsiderOn.toIso8601String().substring(0, 10),
      },
    );
  }

  // Ofertas
  Future<List<SupplierOffer>> fetchOffers({String status = 'pending'}) async {
    final data = await api.getJson(
      'supplier-offers?status=$status&per_page=100',
      token: token,
    );
    if (data is! List) return const <SupplierOffer>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) SupplierOffer.fromJson(item),
    ];
  }

  Future<void> createOffer({
    required String supplierId,
    required String productId,
    required String price,
    String factor = '1',
    String? notes,
  }) async {
    await api.postJson(
      'supplier-offers',
      token: token,
      body: {
        'supplier_id': supplierId,
        'product_id': productId,
        'price': price,
        'base_units_per_purchase_unit': factor,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
  }

  Future<void> approveOffer(String priceId) async {
    await api.postJson(
      'supplier-offers/$priceId/approve',
      token: token,
      body: {},
    );
  }

  Future<void> rejectOffer(String priceId) async {
    await api.postJson(
      'supplier-offers/$priceId/reject',
      token: token,
      body: {},
    );
  }

  // Compras
  Future<List<PurchaseSummary>> fetchPurchases() async {
    final data = await api.getJson('purchases?per_page=100', token: token);
    if (data is! List) return const <PurchaseSummary>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) PurchaseSummary.fromJson(item),
    ];
  }

  Future<PurchaseDetail> fetchPurchase(String id) async {
    final data = await api.getJson('purchases/$id', token: token);
    return PurchaseDetail.fromJson(data);
  }

  Future<PurchaseResult> createPurchase({
    required String supplierId,
    required List<Map<String, Object?>> items,
    required String condition,
    String? paymentMethodId,
    String? invoiceReference,
    String? notes,
  }) async {
    final data = await api.postJson(
      'purchases',
      token: token,
      body: {
        'supplier_id': supplierId,
        'items': items,
        'payment_condition': condition,
        'payment_method_id': ?paymentMethodId,
        if (invoiceReference != null && invoiceReference.trim().isNotEmpty)
          'invoice_reference': invoiceReference.trim(),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
    return PurchaseResult.fromJson(data);
  }

  Future<void> payPurchase({
    required String purchaseId,
    required String paymentMethodId,
    String? reference,
  }) async {
    await api.postJson(
      'purchases/$purchaseId/pay',
      token: token,
      body: {
        'payment_method_id': paymentMethodId,
        if (reference != null && reference.trim().isNotEmpty)
          'reference': reference.trim(),
      },
    );
  }

  // Reposición
  Future<RecommendationResult> generateRecommendations({
    int analysisDays = 30,
    int coverageDays = 7,
    DateTime? targetDate,
    String? notes,
  }) async {
    final data = await api.postJson(
      'purchase-recommendations/generate',
      token: token,
      body: {
        'analysis_days': analysisDays,
        'coverage_days': coverageDays,
        if (targetDate != null)
          'target_purchase_date': targetDate.toIso8601String().substring(0, 10),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
    return RecommendationResult.fromJson(data);
  }

  Future<List<MissingProduct>> fetchMissing() async {
    final data = await api.getJson(
      'purchase-recommendations/missing',
      token: token,
    );
    if (data is! List) return const <MissingProduct>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) MissingProduct.fromJson(item),
    ];
  }

  Future<List<PurchaseListSummary>> fetchPurchaseLists() async {
    final data = await api.getJson('purchase-lists?per_page=100', token: token);
    if (data is! List) return const <PurchaseListSummary>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) PurchaseListSummary.fromJson(item),
    ];
  }

  Future<PurchaseListDetail> fetchPurchaseList(String id) async {
    final data = await api.getJson('purchase-lists/$id', token: token);
    return PurchaseListDetail.fromJson(data);
  }

  Future<void> decideListItem({
    required String listId,
    required String itemId,
    required String status,
    double? plannedQuantity,
    double? purchasedQuantity,
    String? reason,
    DateTime? desiredDate,
  }) async {
    await api.patchJson(
      'purchase-lists/$listId/items/$itemId',
      token: token,
      body: {
        'status': status,
        if (plannedQuantity != null)
          'planned_quantity': plannedQuantity.toString(),
        if (purchasedQuantity != null)
          'purchased_quantity': purchasedQuantity.toString(),
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
        if (desiredDate != null)
          'desired_purchase_date': desiredDate.toIso8601String().substring(
            0,
            10,
          ),
      },
    );
  }
}
