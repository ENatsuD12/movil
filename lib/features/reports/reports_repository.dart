import '../../core/api/api_client.dart';
import 'reports_models.dart';

class ReportsRepository {
  ReportsRepository({required this.api, required this.token});

  final ApiClient api;
  final String? token;

  String _rangeQuery(DateTime from, DateTime to) {
    final fromText =
        '${from.year.toString().padLeft(4, '0')}-'
        '${from.month.toString().padLeft(2, '0')}-'
        '${from.day.toString().padLeft(2, '0')}';
    final toText =
        '${to.year.toString().padLeft(4, '0')}-'
        '${to.month.toString().padLeft(2, '0')}-'
        '${to.day.toString().padLeft(2, '0')}';
    return 'from=$fromText&to=$toText';
  }

  Future<DashboardSummary> fetchDashboard() async {
    final data = await api.getJson('dashboard', token: token);
    return DashboardSummary.fromJson(data);
  }

  Future<SalesSummaryReport> fetchSummary(DateTime from, DateTime to) async {
    final data = await api.getJson(
      'reports/summary?${_rangeQuery(from, to)}',
      token: token,
    );
    return SalesSummaryReport.fromJson(data);
  }

  Future<List<ProductReportRow>> fetchProducts(
    DateTime from,
    DateTime to,
  ) async {
    final data = await api.getJson(
      'reports/products?${_rangeQuery(from, to)}&limit=50',
      token: token,
    );
    if (data is! List) return const <ProductReportRow>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) ProductReportRow.fromJson(item),
    ];
  }

  Future<InventoryReport> fetchInventory() async {
    final data = await api.getJson('reports/inventory', token: token);
    return InventoryReport.fromJson(data);
  }

  Future<CashReport> fetchCash(DateTime from, DateTime to) async {
    final data = await api.getJson(
      'reports/cash?${_rangeQuery(from, to)}',
      token: token,
    );
    return CashReport.fromJson(data);
  }

  Future<ReceivablesReport> fetchReceivables() async {
    final data = await api.getJson('reports/receivables', token: token);
    return ReceivablesReport.fromJson(data);
  }

  Future<PurchasesReport> fetchPurchases(DateTime from, DateTime to) async {
    final data = await api.getJson(
      'reports/purchases?${_rangeQuery(from, to)}',
      token: token,
    );
    return PurchasesReport.fromJson(data);
  }

  Future<List<NotificationItem>> fetchNotifications({
    bool unreadOnly = false,
  }) async {
    final path = unreadOnly
        ? 'notifications?unread=true&per_page=100'
        : 'notifications?per_page=100';
    final data = await api.getJson(path, token: token);
    if (data is! List) return const <NotificationItem>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) NotificationItem.fromJson(item),
    ];
  }

  Future<void> markNotificationRead(String id) async {
    await api.patchJson('notifications/$id/read', token: token, body: {});
  }

  Future<void> markAllNotificationsRead() async {
    await api.patchJson('notifications/read-all', token: token, body: {});
  }
}
