import '../../../core/api/api_client.dart';
import '../../../core/mvvm/posly_view_model.dart';
import '../../catalog/catalog_repository.dart';
import '../../commerce/commerce_models.dart';
import '../../pos/pos_demo_data.dart';
import '../../pos/pos_shared.dart';
import '../offline_demo_data.dart';
import '../offline_models.dart';
import '../offline_store.dart';
import '../offline_sync_service.dart';

/// Estado y operaciones de la pantalla de sincronización offline.
///
/// La vista conserva diálogos y snackbars; aquí viven la cola, la asignación,
/// el dispositivo, los conflictos y los permisos.
class OfflineViewModel extends PoslyViewModel {
  OfflineViewModel({
    required ApiClient api,
    required String? token,
    required this.isDemo,
    required this.permissions,
    OfflineSyncService? sync,
  }) : _sync = sync,
       _catalog = CatalogRepository(api: api, token: token),
       super(initialLoading: true) {
    _sync?.online.addListener(_onSyncChanged);
  }

  final bool isDemo;
  final Set<String> permissions;
  final OfflineSyncService? _sync;
  final CatalogRepository _catalog;

  List<OfflineOperation> _operations = const <OfflineOperation>[];
  List<SyncConflict> _conflicts = const <SyncConflict>[];
  OfflineAllocation? _allocation;
  DeviceInfo? _device;

  List<OfflineOperation> get operations => _operations;

  List<SyncConflict> get conflicts => _conflicts;

  OfflineAllocation? get allocation => _allocation;

  DeviceInfo? get device => _device;

  bool get hasSync => _sync != null;

  bool get online => _sync?.online.value ?? false;

  bool get canAdjust => !isDemo && posCan(permissions, 'inventory.adjust');

  bool get canSell => !isDemo && posCan(permissions, 'sales.create');

  bool get canSyncNow => !isDemo && _sync != null;

  Future<void> refresh() async {
    if (isDemo) {
      _operations = demoOfflineOperations;
      _conflicts = demoOfflineConflicts;
      _allocation = demoOfflineAllocation;
      _device = const DeviceInfo(id: 'demo-device', name: 'Tablet demo');
      setError(null);
      setLoading(false);
      notify();
      return;
    }

    final sync = _sync;
    if (sync == null) {
      setError('La sincronización no está inicializada.');
      setLoading(false);
      notify();
      return;
    }

    setLoading(true);
    setError(null);
    try {
      var conflicts = <SyncConflict>[];
      try {
        conflicts = await sync.fetchConflicts();
      } on ApiException {
        conflicts = <SyncConflict>[];
      }
      _operations = OfflineStore.operations();
      _conflicts = conflicts;
      _allocation = OfflineStore.allocation();
      _device = OfflineStore.device();
      await sync.refreshCounts();
      setError(null);
    } on StateError catch (error) {
      setError(error.message);
    } finally {
      setLoading(false);
      notify();
    }
  }

  Future<void> syncNow() async {
    final sync = _sync;
    if (sync == null || isDemo) return;
    await sync.flush();
    await refresh();
  }

  Future<bool> allocateStock({
    required List<Map<String, Object?>> items,
    int validMinutes = 60,
  }) async {
    final sync = _sync;
    if (sync == null || !canAdjust) return false;

    final allocation = await sync.ensureAllocation(
      items: items,
      validMinutes: validMinutes,
    );
    if (allocation == null) return false;
    await refresh();
    return true;
  }

  Future<void> releaseAllocation() async {
    final sync = _sync;
    if (sync == null || !canAdjust) return;
    await sync.releaseAllocation();
    await refresh();
  }

  Future<void> retry(OfflineOperation operation) async {
    final sync = _sync;
    if (sync == null) return;
    await sync.retry(operation);
    await refresh();
  }

  Future<void> discard(OfflineOperation operation) async {
    await OfflineStore.deleteOperation(operation.id);
    await _sync?.refreshCounts();
    await refresh();
  }

  Future<bool> resolveConflict(
    SyncConflict conflict, {
    required String resolution,
    String? notes,
  }) async {
    final sync = _sync;
    if (sync == null || !canSell) return false;

    setError(null);
    try {
      await sync.resolveConflict(
        conflict.id,
        resolution: resolution,
        notes: notes,
      );
      await refresh();
      return true;
    } on ApiException catch (error) {
      setError(error.message);
      return false;
    }
  }

  /// Búsqueda de productos para el diálogo de asignación de stock.
  Future<List<ProductOption>> searchProducts(String search) async {
    if (isDemo) {
      final term = search.trim().toLowerCase();
      return demoPosProducts.where((product) {
        return term.isEmpty ||
            product.name.toLowerCase().contains(term) ||
            (product.sku?.toLowerCase().contains(term) ?? false);
      }).toList();
    }

    try {
      return await _catalog.searchProducts(search);
    } on ApiException catch (error) {
      setError(error.message);
      return const <ProductOption>[];
    }
  }

  void _onSyncChanged() => notify();

  @override
  void dispose() {
    _sync?.online.removeListener(_onSyncChanged);
    super.dispose();
  }
}
