import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/catalog/catalog_models.dart';
import 'package:posly/features/catalog/catalog_repository.dart';

CatalogRepository _repository(MockClient client) {
  final api = ApiClient(client: client, baseUrl: 'https://posly.test');
  api.context.businessId = 'business-1';
  api.context.branchId = 'branch-1';
  return CatalogRepository(api: api, token: 'token-1');
}

void main() {
  group('CatalogRepository', () {
    test('crear producto envía el borrador completo', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'data': {
              'id': 'p1',
              'name': 'Refresco',
              'base_uom': {'id': 'u1', 'symbol': 'PZA'},
              'minimum_stock': '5',
              'current_price': '18.50',
            },
          }),
          201,
        );
      });

      final product = await _repository(client).createProduct(
        const ProductDraft(
          name: 'Refresco',
          baseUomId: 'u1',
          sku: 'REF-600',
          barcode: '7501000000017',
          minimumStock: 5,
          price: 18.5,
        ),
      );

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(captured.url.toString(), 'https://posly.test/api/v1/products');
      expect(captured.method, 'POST');
      expect(body['name'], 'Refresco');
      expect(body['base_uom_id'], 'u1');
      expect(body['minimum_stock'], '5.0');
      expect(product.id, 'p1');
      expect(product.currentPrice, 18.5);
    });

    test('editar producto usa PATCH y la ruta del producto', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'data': {'id': 'p1', 'name': 'Refresco editado'},
          }),
          200,
        );
      });

      await _repository(client).updateProduct(
        'p1',
        const ProductDraft(name: 'Refresco editado', baseUomId: 'u1'),
      );

      expect(captured.method, 'PATCH');
      expect(captured.url.toString(), 'https://posly.test/api/v1/products/p1');
    });

    test('consulta opciones de catálogo', () async {
      final client = MockClient((request) async {
        expect(
          request.url.toString(),
          'https://posly.test/api/v1/catalog/options',
        );
        return http.Response(
          jsonEncode({
            'data': {
              'units': [
                {'id': 'u1', 'name': 'Pieza', 'symbol': 'PZA'},
              ],
              'categories': [
                {'id': 'c1', 'name': 'Abarrotes'},
              ],
            },
          }),
          200,
        );
      });

      final options = await _repository(client).fetchOptions();

      expect(options.units.single.id, 'u1');
      expect(options.categories.single.name, 'Abarrotes');
    });
  });
}
