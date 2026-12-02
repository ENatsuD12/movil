import 'dart:async';

import '../../../core/api/api_client.dart';
import '../../../core/mvvm/posly_view_model.dart';
import '../../commerce/commerce_models.dart';
import '../../pos/pos_demo_data.dart';
import '../../pos/pos_shared.dart';
import '../catalog_models.dart';
import '../catalog_repository.dart';

/// Estado y lógica del catálogo de productos.
///
/// La vista (`CatalogScreen`) solo pinta y delega aquí la carga, búsqueda,
/// alta y edición.
class CatalogViewModel extends PoslyViewModel {
  CatalogViewModel({
    required ApiClient api,
    required String? token,
    required this.isDemo,
    required this.permissions,
  }) : _repository = CatalogRepository(api: api, token: token),
       super(initialLoading: true);

  final CatalogRepository _repository;
  final bool isDemo;
  final Set<String> permissions;

  Timer? _debounce;
  String _search = '';
  List<ProductOption> _products = const <ProductOption>[];
  CatalogOptions _options = const CatalogOptions();

  List<ProductOption> get products => _products;

  CatalogOptions get options => _options;

  String get search => _search;

  bool get canCreate => !isDemo && posCan(permissions, 'catalog.products.create');

  bool get canEdit => !isDemo && posCan(permissions, 'catalog.products.update');

  Future<void> load([String search = '']) async {
    _debounce?.cancel();
    _search = search;

    if (isDemo) {
      final term = search.trim().toLowerCase();
      _products = demoPosProducts.where((product) {
        return product.name.toLowerCase().contains(term) ||
            (product.sku?.toLowerCase().contains(term) ?? false) ||
            (product.barcode?.toLowerCase().contains(term) ?? false);
      }).toList();
      _options = demoCatalogOptions;
      setLoading(false);
      setError(null);
      notify();
      return;
    }

    setLoading(true);
    setError(null);
    try {
      // El catálogo y sus opciones se piden en paralelo.
      final optionsFuture = _repository
          .fetchOptions()
          .catchError((_) => const CatalogOptions());
      final products = await _repository.searchProducts(search);
      final options = await optionsFuture;
      _products = products;
      _options = options;
      setError(null);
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

  Future<ProductDetail?> fetchDetail(String id) async {
    setError(null);
    try {
      return await _repository.fetchProduct(id);
    } on ApiException catch (error) {
      setError(error.message);
      return null;
    }
  }

  Future<bool> save({
    required ProductDetail? detail,
    required ProductDraft draft,
  }) async {
    setError(null);
    try {
      if (detail == null) {
        await _repository.createProduct(draft);
      } else {
        await _repository.updateProduct(detail.id, draft);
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

const demoCatalogOptions = CatalogOptions(
  categories: [CatalogOptionItem(id: 'demo-cat', name: 'Abarrotes')],
  brands: [CatalogOptionItem(id: 'demo-brand', name: 'Genérica')],
  units: [CatalogOptionItem(id: 'demo-pza', name: 'Pieza', symbol: 'PZA')],
  taxProfiles: [CatalogOptionItem(id: 'demo-iva', name: 'IVA 16%')],
  priceLists: [CatalogOptionItem(id: 'demo-price', name: 'Precio general')],
);
