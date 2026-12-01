import '../commerce/commerce_models.dart';

class CatalogOptionItem {
  const CatalogOptionItem({
    required this.id,
    required this.name,
    this.code,
    this.symbol,
  });

  final String id;
  final String name;
  final String? code;
  final String? symbol;

  factory CatalogOptionItem.fromJson(Map<String, dynamic> json) {
    return CatalogOptionItem(
      id: '${json['id']}',
      name: asText(json['name']) ?? 'Opción',
      code: asText(json['code']),
      symbol: asText(json['symbol']),
    );
  }
}

class CatalogOptions {
  const CatalogOptions({
    this.categories = const <CatalogOptionItem>[],
    this.brands = const <CatalogOptionItem>[],
    this.units = const <CatalogOptionItem>[],
    this.taxProfiles = const <CatalogOptionItem>[],
    this.priceLists = const <CatalogOptionItem>[],
  });

  final List<CatalogOptionItem> categories;
  final List<CatalogOptionItem> brands;
  final List<CatalogOptionItem> units;
  final List<CatalogOptionItem> taxProfiles;
  final List<CatalogOptionItem> priceLists;

  factory CatalogOptions.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    List<CatalogOptionItem> parse(String key) {
      final value = data[key];
      if (value is! List) return const <CatalogOptionItem>[];
      return [
        for (final item in value)
          if (item is Map<String, dynamic>) CatalogOptionItem.fromJson(item),
      ];
    }

    return CatalogOptions(
      categories: parse('categories'),
      brands: parse('brands'),
      units: parse('units'),
      taxProfiles: parse('tax_profiles'),
      priceLists: parse('price_lists'),
    );
  }
}

class ProductDetail {
  const ProductDetail({
    required this.id,
    required this.name,
    this.sku,
    this.barcode,
    this.description,
    this.baseUomId,
    this.categoryId,
    this.brandId,
    this.taxProfileId,
    this.productType = 'stock',
    this.tracksInventory = true,
    this.minimumStock = 0,
    this.allowDecimalQty = false,
    this.isActive = true,
    this.currentPrice = 0,
    this.unitSymbol,
  });

  final String id;
  final String name;
  final String? sku;
  final String? barcode;
  final String? description;
  final String? baseUomId;
  final String? categoryId;
  final String? brandId;
  final String? taxProfileId;
  final String productType;
  final bool tracksInventory;
  final double minimumStock;
  final bool allowDecimalQty;
  final bool isActive;
  final double currentPrice;
  final String? unitSymbol;

  factory ProductDetail.fromJson(Map<String, dynamic> json) {
    final baseUom = json['base_uom'];
    final category = json['category'];
    final brand = json['brand'];
    final tax = json['tax_profile'];
    return ProductDetail(
      id: '${json['id']}',
      name: asText(json['name']) ?? 'Producto',
      sku: asText(json['sku']),
      barcode: asText(json['barcode']),
      description: asText(json['description']),
      baseUomId: baseUom is Map<String, dynamic> ? asText(baseUom['id']) : null,
      categoryId: category is Map<String, dynamic>
          ? asText(category['id'])
          : null,
      brandId: brand is Map<String, dynamic> ? asText(brand['id']) : null,
      taxProfileId: tax is Map<String, dynamic> ? asText(tax['id']) : null,
      productType: asText(json['product_type']) ?? 'stock',
      tracksInventory: json['tracks_inventory'] != false,
      minimumStock: asDouble(json['minimum_stock']),
      allowDecimalQty: json['allow_decimal_qty'] == true,
      isActive: json['is_active'] != false,
      currentPrice: asDouble(json['current_price']),
      unitSymbol: baseUom is Map<String, dynamic>
          ? asText(baseUom['symbol'])
          : null,
    );
  }
}

class ProductDraft {
  const ProductDraft({
    required this.name,
    required this.baseUomId,
    this.sku,
    this.barcode,
    this.description,
    this.categoryId,
    this.brandId,
    this.taxProfileId,
    this.productType = 'stock',
    this.tracksInventory = true,
    this.minimumStock = 0,
    this.allowDecimalQty = false,
    this.isActive = true,
    this.price,
    this.priceListId,
  });

  final String name;
  final String baseUomId;
  final String? sku;
  final String? barcode;
  final String? description;
  final String? categoryId;
  final String? brandId;
  final String? taxProfileId;
  final String productType;
  final bool tracksInventory;
  final double minimumStock;
  final bool allowDecimalQty;
  final bool isActive;
  final double? price;
  final String? priceListId;

  Map<String, Object?> toJson() => {
    'name': name,
    'base_uom_id': baseUomId,
    if (sku != null && sku!.trim().isNotEmpty) 'sku': sku!.trim(),
    if (barcode != null && barcode!.trim().isNotEmpty)
      'barcode': barcode!.trim(),
    if (description != null && description!.trim().isNotEmpty)
      'description': description!.trim(),
    'category_id': ?categoryId,
    'brand_id': ?brandId,
    'tax_profile_id': ?taxProfileId,
    'product_type': productType,
    'tracks_inventory': productType == 'service' ? false : tracksInventory,
    'minimum_stock': minimumStock.toString(),
    'allow_decimal_qty': allowDecimalQty,
    'is_active': isActive,
    if (price != null) 'price': price!.toStringAsFixed(2),
    'price_list_id': ?priceListId,
  };
}
