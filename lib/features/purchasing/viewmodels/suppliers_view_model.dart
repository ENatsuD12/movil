import 'dart:async';

import '../../../core/api/api_client.dart';
import '../../../core/mvvm/posly_view_model.dart';
import '../../pos/pos_shared.dart';
import '../purchasing_demo_data.dart';
import '../purchasing_models.dart';
import '../purchasing_repository.dart';

/// Estado y lógica del listado de proveedores.
///
/// La vista (`SuppliersTab`) solo conserva el controlador de búsqueda y el
/// diálogo de alta/edición; aquí viven la carga, el filtro y los permisos.
class SuppliersViewModel extends PoslyViewModel {
  SuppliersViewModel({
    required this.repository,
    required this.isDemo,
    required this.permissions,
  }) : super(initialLoading: true);

  final PurchasingRepository repository;
  final bool isDemo;
  final Set<String> permissions;

  Timer? _debounce;
  String _search = '';
  List<SupplierSummary> _suppliers = const <SupplierSummary>[];

  List<SupplierSummary> get suppliers => _suppliers;

  String get search => _search;

  bool get canManage => !isDemo && posCan(permissions, 'suppliers.manage');

  Future<void> load([String search = '']) async {
    _debounce?.cancel();
    _search = search;
    setError(null);

    if (isDemo) {
      final term = search.trim().toLowerCase();
      _suppliers = demoSuppliers
          .where(
            (supplier) =>
                term.isEmpty ||
                supplier.tradeName.toLowerCase().contains(term) ||
                (supplier.phone?.toLowerCase().contains(term) ?? false),
          )
          .toList();
      setLoading(false);
      notify();
      return;
    }

    setLoading(true);
    try {
      _suppliers = await repository.fetchSuppliers(search: search);
    } on ApiException catch (error) {
      setError(error.message);
    } finally {
      setLoading(false);
      notify();
    }
  }

  void onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      load(value);
    });
  }

  /// Devuelve `true` si el proveedor se guardó. En caso de error, la vista
  /// muestra [error].
  Future<bool> save({
    SupplierSummary? supplier,
    required SupplierDraft draft,
  }) async {
    if (!canManage) return false;
    setError(null);
    try {
      if (supplier == null) {
        await repository.createSupplier(draft);
      } else {
        await repository.updateSupplier(supplier.id, draft);
      }
      await load(_search);
      return true;
    } on ApiException catch (error) {
      setError(error.message);
      return false;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
