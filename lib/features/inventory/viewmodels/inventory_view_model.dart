import 'dart:async';
import 'dart:typed_data';

import '../../../core/api/api_client.dart';
import '../../../core/mvvm/posly_view_model.dart';
import '../../catalog/catalog_repository.dart';
import '../../commerce/commerce_models.dart';
import '../../pos/pos_demo_data.dart';
import '../../pos/pos_shared.dart';
import '../inventory_demo_data.dart';
import '../inventory_models.dart';
import '../inventory_repository.dart';

/// Estado y lógica del módulo de inventario.
///
/// La vista (`InventoryScreen`) conserva pestañas, controladores de texto,
/// scroll y diálogos; aquí viven la carga, los filtros, los permisos y las
/// operaciones de ajuste, merma, conteo y transferencia.
class InventoryViewModel extends PoslyViewModel {
  InventoryViewModel({
    required ApiClient api,
    required String? token,
    required this.isDemo,
    required this.permissions,
    this.currentBranchId,
    this.currentBranchName,
  }) : _repository = InventoryRepository(api: api, token: token),
       _catalog = CatalogRepository(api: api, token: token),
       super(initialLoading: true);

  static const searchDebounce = Duration(milliseconds: 350);
  static const productSearchDebounce = Duration(milliseconds: 300);

  final InventoryRepository _repository;
  final CatalogRepository _catalog;
  final bool isDemo;
  final Set<String> permissions;
  final String? currentBranchId;
  final String? currentBranchName;

  Timer? _balanceDebounce;
  Timer? _movementDebounce;
  Timer? _productDebounce;

  List<InventoryBalance> _balances = const <InventoryBalance>[];
  List<InventoryMovement> _movements = const <InventoryMovement>[];
  List<InventoryCountSummary> _counts = const <InventoryCountSummary>[];
  List<InventoryTransferSummary> _transfers =
      const <InventoryTransferSummary>[];
  List<BranchOption> _branches = const <BranchOption>[];
  List<ProductOption> _products = const <ProductOption>[];

  String _balanceSearch = '';
  String _movementSearch = '';
  bool _lowOnly = false;
  bool _outOnly = false;

  bool _productsLoading = false;
  String _productSearch = '';

  String? _actionError;

  List<InventoryBalance> get balances => _balances;

  List<InventoryMovement> get movements => _movements;

  List<InventoryCountSummary> get counts => _counts;

  List<InventoryTransferSummary> get transfers => _transfers;

  List<BranchOption> get branches => _branches;

  String get balanceSearch => _balanceSearch;

  String get movementSearch => _movementSearch;

  bool get lowOnly => _lowOnly;

  bool get outOnly => _outOnly;

  /// Error de la carga principal (pantalla de reintento).
  ///
  /// Los errores de acciones puntuales se exponen en [actionError] para que la
  /// vista los muestre como snackbar sin reemplazar el contenido.
  String? get actionError => _actionError;

  List<ProductOption> get products => _products;

  bool get productsLoading => _productsLoading;

  String get productSearch => _productSearch;

  bool get canAdjust => !isDemo && posCan(permissions, 'inventory.adjust');

  bool get canWaste => !isDemo && posCan(permissions, 'inventory.waste');

  bool get canCount => !isDemo && posCan(permissions, 'inventory.count');

  bool get canTransfer => !isDemo && posCan(permissions, 'inventory.transfer');

  /// Sucursales disponibles como destino de una transferencia.
  List<BranchOption> get transferDestinations => _branches
      .where((branch) => branch.id != currentBranchId)
      .toList(growable: false);

  Future<void> loadAll() async {
    if (isDemo) {
      _balances = demoInventoryBalances;
      _movements = demoInventoryMovements;
      _counts = demoCounts;
      _transfers = demoTransfers;
      _branches = demoInventoryBranches;
      setLoading(false);
      setError(null);
      notify();
      return;
    }

    setLoading(true);
    setError(null);
    try {
      // Cada lista es independiente: si una falla, las demás se muestran.
      var failures = 0;
      ApiException? firstError;
      Future<List<T>> safe<T>(Future<List<T>> future) async {
        try {
          return await future;
        } catch (error) {
          failures++;
          if (error is ApiException) firstError ??= error;
          return <T>[];
        }
      }

      final results = await Future.wait([
        safe(_repository.fetchBalances()),
        safe(_repository.fetchMovements()),
        safe(_repository.fetchCounts()),
        safe(_repository.fetchTransfers()),
        safe(_repository.fetchBranches()),
      ]);
      _balances = results[0] as List<InventoryBalance>;
      _movements = results[1] as List<InventoryMovement>;
      _counts = results[2] as List<InventoryCountSummary>;
      _transfers = results[3] as List<InventoryTransferSummary>;
      _branches = results[4] as List<BranchOption>;
      // Solo se considera error de pantalla cuando falló todo el módulo.
      setError(
        failures == results.length
            ? firstError?.message ?? 'No se pudo cargar el inventario.'
            : null,
      );
      setLoading(false);
      notify();
    } on ApiException catch (error) {
      setError(error.message);
      setLoading(false);
    }
  }

  Future<void> loadBalances() async {
    if (isDemo) {
      final term = _balanceSearch.trim().toLowerCase();
      _balances = demoInventoryBalances.where((balance) {
        final searchMatch =
            term.isEmpty ||
            balance.name.toLowerCase().contains(term) ||
            (balance.sku?.toLowerCase().contains(term) ?? false) ||
            (balance.barcode?.toLowerCase().contains(term) ?? false);
        final lowMatch = !_lowOnly || balance.isLow;
        final outMatch = !_outOnly || balance.isOut;
        return searchMatch && lowMatch && outMatch;
      }).toList();
      notify();
      return;
    }

    try {
      final balances = await _repository.fetchBalances(
        search: _balanceSearch,
        lowStock: _lowOnly,
        outOfStock: _outOnly,
      );
      _balances = balances;
      notify();
    } on ApiException catch (error) {
      _setActionError(error.message);
    }
  }

  Future<void> loadMovements() async {
    if (isDemo) {
      final term = _movementSearch.trim().toLowerCase();
      _movements = demoInventoryMovements
          .where(
            (movement) =>
                term.isEmpty ||
                movement.productName.toLowerCase().contains(term),
          )
          .toList();
      notify();
      return;
    }
    try {
      final movements = await _repository.fetchMovements(
        search: _movementSearch,
      );
      _movements = movements;
      notify();
    } on ApiException catch (error) {
      _setActionError(error.message);
    }
  }

  void onBalanceSearchChanged(String value) {
    _balanceSearch = value;
    _balanceDebounce?.cancel();
    _balanceDebounce = Timer(searchDebounce, loadBalances);
  }

  void onMovementSearchChanged(String value) {
    _movementSearch = value;
    _movementDebounce?.cancel();
    _movementDebounce = Timer(searchDebounce, loadMovements);
  }

  void setLowOnly(bool value) {
    if (_lowOnly == value) return;
    _lowOnly = value;
    notify();
    loadBalances();
  }

  void setOutOnly(bool value) {
    if (_outOnly == value) return;
    _outOnly = value;
    notify();
    loadBalances();
  }

  Future<bool> adjust({
    required String productId,
    required String direction,
    required String quantity,
    required String reason,
    String? unitCost,
  }) async {
    _setActionError(null);
    try {
      await _repository.adjust(
        productId: productId,
        direction: direction,
        quantity: quantity,
        reason: reason,
        unitCost: unitCost,
      );
      await loadBalances();
      await loadMovements();
      return true;
    } on ApiException catch (error) {
      _setActionError(error.message);
      return false;
    }
  }

  Future<bool> waste({
    required String productId,
    required String quantity,
    required String reasonCode,
    required String description,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    _setActionError(null);

    String? photoPath;
    if (photoBytes != null && photoName != null) {
      try {
        photoPath = await _repository.uploadWastePhoto(
          bytes: photoBytes,
          filename: photoName,
        );
      } on ApiException catch (error) {
        _setActionError(error.message);
        return false;
      }
    }

    try {
      await _repository.waste(
        productId: productId,
        quantity: quantity,
        reasonCode: reasonCode,
        description: description,
        photoPath: photoPath,
      );
      await loadBalances();
      await loadMovements();
      return true;
    } on ApiException catch (error) {
      _setActionError(error.message);
      return false;
    }
  }

  Future<bool> createCount({
    required List<Map<String, Object?>> items,
    String? notes,
  }) async {
    _setActionError(null);
    try {
      await _repository.createCount(items: items, notes: notes);
      await loadAll();
      return true;
    } on ApiException catch (error) {
      _setActionError(error.message);
      return false;
    }
  }

  Future<InventoryCountDetail?> fetchCountDetail(String id) async {
    _setActionError(null);
    try {
      return await _repository.fetchCount(id);
    } on ApiException catch (error) {
      _setActionError(error.message);
      return null;
    }
  }

  Future<bool> updateCountLine({
    required String countId,
    required String lineId,
    required String countedQuantity,
    required String reason,
    String? notes,
  }) async {
    _setActionError(null);
    try {
      await _repository.updateCountLine(
        countId: countId,
        lineId: lineId,
        countedQuantity: countedQuantity,
        reason: reason,
        notes: notes,
      );
      return true;
    } on ApiException catch (error) {
      _setActionError(error.message);
      return false;
    }
  }

  Future<bool> approveCount(String id) async {
    _setActionError(null);
    try {
      await _repository.approveCount(id);
      await loadAll();
      return true;
    } on ApiException catch (error) {
      _setActionError(error.message);
      return false;
    }
  }

  Future<bool> cancelCount(String id) async {
    _setActionError(null);
    try {
      await _repository.cancelCount(id);
      await loadAll();
      return true;
    } on ApiException catch (error) {
      _setActionError(error.message);
      return false;
    }
  }

  Future<bool> createTransfer({
    required String toBranchId,
    required List<Map<String, Object?>> items,
    String? notes,
  }) async {
    _setActionError(null);
    try {
      await _repository.createTransfer(
        toBranchId: toBranchId,
        items: items,
        notes: notes,
      );
      await loadAll();
      return true;
    } on ApiException catch (error) {
      _setActionError(error.message);
      return false;
    }
  }

  Future<InventoryTransferDetail?> fetchTransferDetail(String id) async {
    _setActionError(null);
    try {
      return await _repository.fetchTransfer(id);
    } on ApiException catch (error) {
      _setActionError(error.message);
      return null;
    }
  }

  Future<bool> sendTransfer(String id) async {
    _setActionError(null);
    try {
      await _repository.sendTransfer(id);
      await loadAll();
      return true;
    } on ApiException catch (error) {
      _setActionError(error.message);
      return false;
    }
  }

  Future<bool> receiveTransfer(String id) async {
    _setActionError(null);
    try {
      await _repository.receiveTransfer(id);
      await loadAll();
      return true;
    } on ApiException catch (error) {
      _setActionError(error.message);
      return false;
    }
  }

  /// Productos del selector usado por conteos y transferencias.
  Future<void> searchProducts([String search = '']) async {
    _productSearch = search;
    _productsLoading = true;
    notify();

    if (isDemo) {
      final term = search.trim().toLowerCase();
      _products = demoPosProducts
          .where(
            (product) =>
                term.isEmpty ||
                product.name.toLowerCase().contains(term) ||
                (product.sku?.toLowerCase().contains(term) ?? false),
          )
          .toList();
      _productsLoading = false;
      notify();
      return;
    }

    try {
      final products = await _catalog.searchProducts(search);
      _products = products;
    } on ApiException {
      _products = const <ProductOption>[];
    } finally {
      _productsLoading = false;
      notify();
    }
  }

  void onProductSearchChanged(String value) {
    _productDebounce?.cancel();
    _productDebounce = Timer(
      productSearchDebounce,
      () => searchProducts(value),
    );
  }

  void _setActionError(String? value) {
    if (_actionError == value) return;
    _actionError = value;
    notify();
  }

  @override
  void dispose() {
    _balanceDebounce?.cancel();
    _movementDebounce?.cancel();
    _productDebounce?.cancel();
    super.dispose();
  }
}

const demoInventoryBranches = <BranchOption>[
  BranchOption(id: 'demo-centro', name: 'Sucursal Centro'),
  BranchOption(id: 'demo-norte', name: 'Sucursal Norte'),
];
