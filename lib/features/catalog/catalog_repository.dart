import '../../core/api/api_client.dart';
import '../commerce/commerce_models.dart';
import 'catalog_models.dart';

class CatalogRepository {
  CatalogRepository({required this.api, required this.token});

  final ApiClient api;
  final String? token;

  Future<CatalogOptions> fetchOptions() async {
    final data = await api.getJson('catalog/options', token: token);
    return CatalogOptions.fromJson(data);
  }

  Future<List<ProductOption>> searchProducts(String search) async {
    final term = search.trim();
    final path = term.isEmpty
        ? 'products?per_page=100'
        : 'products?search=${Uri.encodeQueryComponent(term)}&per_page=100';
    final data = await api.getJson(path, token: token);
    if (data is! List) return const <ProductOption>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) ProductOption.fromJson(item),
    ];
  }

  Future<ProductDetail> fetchProduct(String id) async {
    final data = await api.getJson('products/$id', token: token);
    if (data is! Map<String, dynamic>) {
      throw const ApiException('No se pudo cargar el producto.');
    }
    return ProductDetail.fromJson(data);
  }

  Future<ProductDetail> createProduct(ProductDraft draft) async {
    final data = await api.postJson(
      'products',
      token: token,
      body: draft.toJson(),
    );
    if (data is Map<String, dynamic>) return ProductDetail.fromJson(data);
    throw const ApiException('No se pudo crear el producto.');
  }

  Future<ProductDetail> updateProduct(String id, ProductDraft draft) async {
    final data = await api.patchJson(
      'products/$id',
      token: token,
      body: draft.toJson(),
    );
    if (data is Map<String, dynamic>) return ProductDetail.fromJson(data);
    throw const ApiException('No se pudo actualizar el producto.');
  }
}
