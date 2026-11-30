import 'package:flutter_test/flutter_test.dart';
import 'package:posly/features/catalog/catalog_models.dart';

void main() {
  group('catalog models', () {
    test('CatalogOptions interpreta las listas de opciones', () {
      final options = CatalogOptions.fromJson({
        'categories': [
          {'id': 'c1', 'name': 'Abarrotes'},
        ],
        'brands': [
          {'id': 'b1', 'name': 'Genérica'},
        ],
        'units': [
          {'id': 'u1', 'name': 'Pieza', 'symbol': 'PZA'},
        ],
        'tax_profiles': [
          {'id': 't1', 'name': 'IVA 16%'},
        ],
        'price_lists': [
          {'id': 'p1', 'name': 'Precio general'},
        ],
      });

      expect(options.categories.single.name, 'Abarrotes');
      expect(options.units.single.symbol, 'PZA');
      expect(options.taxProfiles.single.name, 'IVA 16%');
      expect(options.priceLists.single.name, 'Precio general');
    });

    test('ProductDetail interpreta ids y precio vigente', () {
      final product = ProductDetail.fromJson({
        'id': 'p1',
        'name': 'Refresco',
        'sku': 'REF-600',
        'barcode': '7501000000017',
        'base_uom': {'id': 'u1', 'symbol': 'PZA'},
        'category': {'id': 'c1', 'name': 'Bebidas'},
        'tax_profile': {'id': 't1', 'name': 'IVA 16%'},
        'product_type': 'stock',
        'tracks_inventory': true,
        'minimum_stock': '5.000',
        'current_price': '18.50',
      });

      expect(product.id, 'p1');
      expect(product.baseUomId, 'u1');
      expect(product.categoryId, 'c1');
      expect(product.taxProfileId, 't1');
      expect(product.minimumStock, 5);
      expect(product.currentPrice, 18.5);
    });

    test('ProductDraft arma el JSON que espera Laravel', () {
      const draft = ProductDraft(
        name: 'Refresco',
        baseUomId: 'u1',
        sku: 'REF-600',
        barcode: '7501000000017',
        categoryId: 'c1',
        productType: 'stock',
        minimumStock: 5,
        price: 18.5,
        priceListId: 'pl1',
      );

      final json = draft.toJson();
      expect(json['name'], 'Refresco');
      expect(json['base_uom_id'], 'u1');
      expect(json['sku'], 'REF-600');
      expect(json['minimum_stock'], '5.0');
      expect(json['price'], '18.50');
      expect(json['price_list_id'], 'pl1');
      expect(json['tracks_inventory'], isTrue);
    });

    test('un servicio fuerza tracks_inventory false', () {
      const draft = ProductDraft(
        name: 'Servicio',
        baseUomId: 'u1',
        productType: 'service',
      );

      expect(draft.toJson()['tracks_inventory'], isFalse);
    });
  });
}
