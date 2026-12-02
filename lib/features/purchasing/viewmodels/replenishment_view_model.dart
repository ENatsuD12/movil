import '../../../core/api/api_client.dart';
import '../../../core/mvvm/posly_view_model.dart';
import '../../pos/pos_shared.dart';
import '../purchasing_demo_data.dart';
import '../purchasing_models.dart';
import '../purchasing_repository.dart';

/// Estado y lógica de reposición: faltantes, listas de compra y
/// recomendaciones.
///
/// La vista (`ReplenishmentTab` y el diálogo de lista) conserva el layout y
/// los diálogos; las consultas y decisiones viven aquí.
class ReplenishmentViewModel extends PoslyViewModel {
  ReplenishmentViewModel({
    required this.repository,
    required this.isDemo,
    required this.permissions,
  }) : super(initialLoading: true);

  final PurchasingRepository repository;
  final bool isDemo;
  final Set<String> permissions;

  List<MissingProduct> _missing = const <MissingProduct>[];
  List<PurchaseListSummary> _lists = const <PurchaseListSummary>[];
  PurchaseListDetail? _listDetail;
  bool _listBusy = false;

  List<MissingProduct> get missing => _missing;

  List<PurchaseListSummary> get lists => _lists;

  PurchaseListDetail? get listDetail => _listDetail;

  bool get listBusy => _listBusy;

  bool get canGenerate => !isDemo && posCan(permissions, 'purchases.create');

  /// Decidir sobre una lista requiere el mismo permiso que generarla.
  bool get canDecide => canGenerate;

  Future<void> load() async {
    setError(null);

    if (isDemo) {
      _missing = demoMissing;
      _lists = demoPurchaseLists;
      setLoading(false);
      notify();
      return;
    }

    setLoading(true);
    try {
      final results = await Future.wait<Object?>([
        repository.fetchMissing(),
        repository.fetchPurchaseLists(),
      ]);
      _missing = results[0] as List<MissingProduct>;
      _lists = results[1] as List<PurchaseListSummary>;
    } on ApiException catch (error) {
      setError(error.message);
    } finally {
      setLoading(false);
      notify();
    }
  }

  /// Genera recomendaciones y devuelve el resumen para mostrarlo en la vista.
  /// Devuelve `null` si falla o no hay permiso (ver [error]).
  Future<RecommendationResult?> generate({
    int analysisDays = 30,
    int coverageDays = 7,
    DateTime? targetDate,
    String? notes,
  }) async {
    if (!canGenerate) return null;
    setError(null);
    try {
      final result = await repository.generateRecommendations(
        analysisDays: analysisDays,
        coverageDays: coverageDays,
        targetDate: targetDate,
        notes: notes,
      );
      await load();
      return result;
    } on ApiException catch (error) {
      setError(error.message);
      return null;
    }
  }

  /// Carga el detalle de una lista. En demo usa los ítems de ejemplo para
  /// conservar el comportamiento actual.
  Future<bool> openList(PurchaseListSummary list) async {
    setError(null);

    if (isDemo) {
      _listDetail = PurchaseListDetail(
        summary: list,
        items: demoPurchaseListItems,
      );
      notify();
      return true;
    }

    try {
      _listDetail = await repository.fetchPurchaseList(list.id);
      notify();
      return true;
    } on ApiException catch (error) {
      setError(error.message);
      return false;
    }
  }

  Future<void> refreshList() async {
    final id = _listDetail?.summary.id;
    if (id == null || isDemo) return;
    setError(null);
    try {
      await _loadDetail(id);
    } on ApiException catch (error) {
      setError(error.message);
    }
  }

  /// Aplica la decisión sobre un ítem. En una compra marca lo planificado
  /// como comprado, igual que la vista anterior.
  Future<bool> decideItem(
    PurchaseListItem item,
    String status, {
    double? plannedQuantity,
    String? reason,
  }) async {
    final id = _listDetail?.summary.id;
    if (id == null || !canDecide) return false;

    setError(null);
    _listBusy = true;
    notify();
    try {
      await repository.decideListItem(
        listId: id,
        itemId: item.id,
        status: status,
        plannedQuantity: plannedQuantity,
        purchasedQuantity: status == 'purchased' ? item.planned : null,
        reason: reason,
      );
      await _loadDetail(id);
      return true;
    } on ApiException catch (error) {
      setError(error.message);
      return false;
    } finally {
      _listBusy = false;
      notify();
    }
  }

  Future<void> _loadDetail(String id) async {
    _listDetail = await repository.fetchPurchaseList(id);
    notify();
  }
}
