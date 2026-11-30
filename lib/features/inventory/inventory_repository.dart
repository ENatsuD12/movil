import '../../core/api/api_client.dart';
import 'inventory_models.dart';

class InventoryRepository {
  InventoryRepository({required this.api, required this.token});

  final ApiClient api;
  final String? token;

  Future<List<InventoryBalance>> fetchBalances({
    String search = '',
    bool lowStock = false,
    bool outOfStock = false,
  }) async {
    final params = <String>['per_page=200'];
    if (search.trim().isNotEmpty) {
      params.add('search=${Uri.encodeQueryComponent(search.trim())}');
    }
    if (lowStock) params.add('low_stock=true');
    if (outOfStock) params.add('out_of_stock=true');
    final data = await api.getJson(
      'inventory?${params.join('&')}',
      token: token,
    );
    if (data is! List) return const <InventoryBalance>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) InventoryBalance.fromJson(item),
    ];
  }

  Future<List<InventoryMovement>> fetchMovements({String search = ''}) async {
    final term = search.trim();
    final path = term.isEmpty
        ? 'inventory/movements?per_page=100'
        : 'inventory/movements?search=${Uri.encodeQueryComponent(term)}&per_page=100';
    final data = await api.getJson(path, token: token);
    if (data is! List) return const <InventoryMovement>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) InventoryMovement.fromJson(item),
    ];
  }

  Future<void> adjust({
    required String productId,
    required String direction,
    required String quantity,
    required String reason,
    String? unitCost,
  }) async {
    await api.postJson(
      'inventory/adjustments',
      token: token,
      body: {
        'product_id': productId,
        'direction': direction,
        'quantity': quantity,
        'reason': reason,
        if (unitCost != null && unitCost.trim().isNotEmpty)
          'unit_cost': unitCost.trim(),
      },
    );
  }

  Future<void> waste({
    required String productId,
    required String quantity,
    required String reasonCode,
    required String description,
    String? photoPath,
  }) async {
    await api.postJson(
      'inventory/waste',
      token: token,
      body: {
        'product_id': productId,
        'quantity': quantity,
        'reason_code': reasonCode,
        'description': description,
        if (photoPath != null && photoPath.trim().isNotEmpty)
          'photo_path': photoPath.trim(),
      },
    );
  }

  Future<String> uploadWastePhoto({
    required List<int> bytes,
    required String filename,
  }) async {
    final result = await api.uploadFile(
      'inventory/waste/photo',
      bytes: bytes,
      filename: filename,
      token: token,
    );
    final data = result.data;
    if (data is Map<String, dynamic> && data['photo_path'] is String) {
      return data['photo_path'] as String;
    }
    throw const ApiException('No se pudo subir la foto de la merma.');
  }

  Future<List<InventoryCountSummary>> fetchCounts() async {
    final data = await api.getJson(
      'inventory/counts?per_page=50',
      token: token,
    );
    if (data is! List) return const <InventoryCountSummary>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) InventoryCountSummary.fromJson(item),
    ];
  }

  Future<InventoryCountDetail> fetchCount(String id) async {
    final data = await api.getJson('inventory/counts/$id', token: token);
    return InventoryCountDetail.fromJson(data);
  }

  Future<void> createCount({
    required List<Map<String, Object?>> items,
    String? notes,
  }) async {
    await api.postJson(
      'inventory/counts',
      token: token,
      body: {
        'items': items,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
  }

  Future<void> approveCount(String id) async {
    await api.postJson('inventory/counts/$id/approve', token: token, body: {});
  }

  Future<void> updateCountLine({
    required String countId,
    required String lineId,
    required String countedQuantity,
    required String reason,
    String? notes,
  }) async {
    await api.patchJson(
      'inventory/counts/$countId/lines/$lineId',
      token: token,
      body: {
        'counted_quantity': countedQuantity,
        'reason': reason,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
  }

  Future<void> cancelCount(String id) async {
    await api.postJson('inventory/counts/$id/cancel', token: token, body: {});
  }

  Future<List<InventoryTransferSummary>> fetchTransfers() async {
    final data = await api.getJson(
      'inventory/transfers?per_page=50',
      token: token,
    );
    if (data is! List) return const <InventoryTransferSummary>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>)
          InventoryTransferSummary.fromJson(item),
    ];
  }

  Future<InventoryTransferDetail> fetchTransfer(String id) async {
    final data = await api.getJson('inventory/transfers/$id', token: token);
    return InventoryTransferDetail.fromJson(data);
  }

  Future<void> createTransfer({
    required String toBranchId,
    required List<Map<String, Object?>> items,
    String? notes,
  }) async {
    await api.postJson(
      'inventory/transfers',
      token: token,
      body: {
        'to_branch_id': toBranchId,
        'items': items,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
  }

  Future<void> sendTransfer(String id) async {
    await api.postJson('inventory/transfers/$id/send', token: token, body: {});
  }

  Future<void> receiveTransfer(String id) async {
    await api.postJson(
      'inventory/transfers/$id/receive',
      token: token,
      body: {},
    );
  }

  Future<List<BranchOption>> fetchBranches() async {
    final data = await api.getJson('branches', token: token);
    if (data is! List) return const <BranchOption>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) BranchOption.fromJson(item),
    ];
  }
}
