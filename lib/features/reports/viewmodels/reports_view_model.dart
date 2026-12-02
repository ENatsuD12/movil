import '../../../core/api/api_client.dart';
import '../../../core/mvvm/posly_view_model.dart';
import '../reports_demo_data.dart';
import '../reports_models.dart';
import '../reports_repository.dart';

/// Pestañas del módulo de reportes.
enum ReportTab { summary, products, inventory, cash, receivables, purchases }

/// Estado y lógica de Reportes.
///
/// Concentra el rango de fechas, las pestañas disponibles según permisos y la
/// carga/errores de cada pestaña. La vista solo pinta y conserva el
/// `TabController` y el selector de fechas.
class ReportsViewModel extends PoslyViewModel {
  ReportsViewModel({
    required ApiClient api,
    required String? token,
    required this.isDemo,
    required this.permissions,
    DateTime? from,
    DateTime? to,
  }) : _repository = ReportsRepository(api: api, token: token),
       super() {
    final now = DateTime.now();
    _to = to ?? now;
    _from = from ?? DateTime(now.year, now.month, 1);
  }

  final ReportsRepository _repository;
  final bool isDemo;
  final Set<String> permissions;

  late DateTime _from;
  late DateTime _to;
  int _generation = 0;

  final Set<ReportTab> _loadingTabs = <ReportTab>{};
  final Map<ReportTab, String> _tabErrors = <ReportTab, String>{};

  SalesSummaryReport? _summary;
  List<ProductReportRow> _products = const <ProductReportRow>[];
  InventoryReport? _inventory;
  CashReport? _cash;
  ReceivablesReport? _receivables;
  PurchasesReport? _purchases;

  DateTime get from => _from;

  DateTime get to => _to;

  SalesSummaryReport? get summary => _summary;

  List<ProductReportRow> get products => _products;

  InventoryReport? get inventory => _inventory;

  CashReport? get cash => _cash;

  ReceivablesReport? get receivables => _receivables;

  PurchasesReport? get purchases => _purchases;

  /// Resumen, caja, cartera y compras exponen cifras financieras.
  bool get canFinancial =>
      isDemo ||
      permissions.isEmpty ||
      permissions.contains('reports.financial');

  List<ReportTab> get tabs => <ReportTab>[
    if (canFinancial) ReportTab.summary,
    ReportTab.products,
    ReportTab.inventory,
    if (canFinancial) ReportTab.cash,
    if (canFinancial) ReportTab.receivables,
    if (canFinancial) ReportTab.purchases,
  ];

  bool isLoading(ReportTab tab) => _loadingTabs.contains(tab);

  String? errorFor(ReportTab tab) => _tabErrors[tab];

  String get rangeLabel {
    String format(DateTime date) =>
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
    return '${format(_from)} — ${format(_to)}';
  }

  String get rangeKey =>
      '${_from.year}-${_from.month}-${_from.day}-'
      '${_to.year}-${_to.month}-${_to.day}';

  bool get isToday {
    final now = DateTime.now();
    return _from.year == now.year &&
        _from.month == now.month &&
        _from.day == now.day &&
        _to.year == now.year &&
        _to.month == now.month &&
        _to.day == now.day;
  }

  /// Cambiar el rango invalida los datos dependientes del periodo; las
  /// pestañas se vuelven a cargar al reconstruirse con la nueva clave.
  void setRange(DateTime from, DateTime to) {
    _generation++;
    _from = from;
    _to = to;
    _summary = null;
    _products = const <ProductReportRow>[];
    _cash = null;
    _purchases = null;
    // Permite que las pestañas reconstruidas vuelvan a solicitar datos aunque
    // una carga del rango anterior siga en curso.
    _loadingTabs.clear();
    _tabErrors
      ..remove(ReportTab.summary)
      ..remove(ReportTab.products)
      ..remove(ReportTab.cash)
      ..remove(ReportTab.purchases);
    notify();
  }

  Future<void> loadSummary() => _loadTab(ReportTab.summary);

  Future<void> loadProducts() => _loadTab(ReportTab.products);

  Future<void> loadInventory() => _loadTab(ReportTab.inventory);

  Future<void> loadCash() => _loadTab(ReportTab.cash);

  Future<void> loadReceivables() => _loadTab(ReportTab.receivables);

  Future<void> loadPurchases() => _loadTab(ReportTab.purchases);

  Future<void> loadTab(ReportTab tab) => _loadTab(tab);

  Future<void> _loadTab(ReportTab tab) async {
    if (_loadingTabs.contains(tab)) return;

    final generation = _generation;
    _loadingTabs.add(tab);
    _tabErrors.remove(tab);
    notify();

    if (isDemo) {
      _applyDemoData(tab);
      _loadingTabs.remove(tab);
      notify();
      return;
    }

    try {
      final data = await _fetch(tab);
      if (generation != _generation) return;
      _apply(tab, data);
      _tabErrors.remove(tab);
    } on ApiException catch (error) {
      if (generation != _generation) return;
      _tabErrors[tab] = error.message;
    } finally {
      _loadingTabs.remove(tab);
      notify();
    }
  }

  Future<Object?> _fetch(ReportTab tab) {
    return switch (tab) {
      ReportTab.summary => _repository.fetchSummary(_from, _to),
      ReportTab.products => _repository.fetchProducts(_from, _to),
      ReportTab.inventory => _repository.fetchInventory(),
      ReportTab.cash => _repository.fetchCash(_from, _to),
      ReportTab.receivables => _repository.fetchReceivables(),
      ReportTab.purchases => _repository.fetchPurchases(_from, _to),
    };
  }

  void _apply(ReportTab tab, Object? data) {
    switch (tab) {
      case ReportTab.summary:
        _summary = data as SalesSummaryReport;
      case ReportTab.products:
        _products = data as List<ProductReportRow>;
      case ReportTab.inventory:
        _inventory = data as InventoryReport;
      case ReportTab.cash:
        _cash = data as CashReport;
      case ReportTab.receivables:
        _receivables = data as ReceivablesReport;
      case ReportTab.purchases:
        _purchases = data as PurchasesReport;
    }
  }

  void _applyDemoData(ReportTab tab) {
    switch (tab) {
      case ReportTab.summary:
        _summary = demoSalesSummary;
      case ReportTab.products:
        _products = demoProductReport;
      case ReportTab.inventory:
        _inventory = demoInventoryReport;
      case ReportTab.cash:
        _cash = demoCashReport;
      case ReportTab.receivables:
        _receivables = demoReceivablesReport;
      case ReportTab.purchases:
        _purchases = demoPurchasesReport;
    }
  }
}
