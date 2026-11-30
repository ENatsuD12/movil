import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import '../commerce/commerce_models.dart';
import '../pos/pos_demo_data.dart';
import '../pos/pos_shared.dart';
import 'catalog_models.dart';
import 'catalog_repository.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({
    required this.api,
    required this.token,
    required this.isDemo,
    required this.permissions,
    super.key,
  });

  final ApiClient api;
  final String? token;
  final bool isDemo;
  final Set<String> permissions;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  late final CatalogRepository _repository;
  final _searchController = TextEditingController();
  Timer? _debounce;
  List<ProductOption> _products = const <ProductOption>[];
  CatalogOptions _options = const CatalogOptions();
  bool _loading = true;
  String? _error;

  bool get _canCreate =>
      !widget.isDemo && posCan(widget.permissions, 'catalog.products.create');

  bool get _canEdit =>
      !widget.isDemo && posCan(widget.permissions, 'catalog.products.update');

  @override
  void initState() {
    super.initState();
    _repository = CatalogRepository(api: widget.api, token: widget.token);
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load([String search = '']) async {
    if (widget.isDemo) {
      final term = search.trim().toLowerCase();
      if (!mounted) return;
      setState(() {
        _products = demoPosProducts.where((product) {
          return product.name.toLowerCase().contains(term) ||
              (product.sku?.toLowerCase().contains(term) ?? false) ||
              (product.barcode?.toLowerCase().contains(term) ?? false);
        }).toList();
        _options = _demoOptions;
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final products = await _repository.searchProducts(search);
      var options = const CatalogOptions();
      try {
        options = await _repository.fetchOptions();
      } on ApiException {
        options = const CatalogOptions();
      }
      if (!mounted) return;
      setState(() {
        _products = products;
        _options = options;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _load(value);
    });
  }

  Future<String?> _scanBarcode(BuildContext context) async {
    return showDialog<String>(
      context: context,
      builder: (context) => Dialog(
        child: SizedBox(
          width: 320,
          height: 340,
          child: Stack(
            children: [
              MobileScanner(
                onDetect: (capture) {
                  final code = capture.barcodes.isEmpty
                      ? null
                      : capture.barcodes.first.rawValue;
                  if (code != null && code.trim().isNotEmpty) {
                    Navigator.pop(context, code.trim());
                  }
                },
                errorBuilder: (context, error) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'No se pudo abrir la cámara (${error.errorCode.name}).',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: IconButton.filledTonal(
                  tooltip: 'Cerrar',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _scanForSearch() async {
    final code = await _scanBarcode(context);
    if (code == null || !mounted) return;
    _searchController.text = code;
    await _load(code);
  }

  Future<void> _openForm([ProductOption? product]) async {
    if (widget.isDemo) {
      posSnack(
        context,
        'El alta y edición de productos no está disponible en modo demo.',
      );
      return;
    }
    if (product == null && !_canCreate) {
      posSnack(context, 'No tienes permiso para crear productos.', error: true);
      return;
    }
    if (product != null && !_canEdit) {
      posSnack(
        context,
        'No tienes permiso para editar productos.',
        error: true,
      );
      return;
    }

    ProductDetail? detail;
    if (product != null) {
      try {
        detail = await _repository.fetchProduct(product.id);
      } on ApiException catch (error) {
        if (mounted) posSnack(context, error.message, error: true);
        return;
      }
    }

    if (!mounted) return;
    final draft = await showDialog<ProductDraft>(
      context: context,
      builder: (context) => _ProductFormDialog(
        options: _options,
        product: detail,
        onScanBarcode: _scanBarcode,
      ),
    );
    if (draft == null) return;

    try {
      if (detail == null) {
        await _repository.createProduct(draft);
      } else {
        await _repository.updateProduct(detail.id, draft);
      }
      await _load(_searchController.text);
      if (mounted) {
        posSnack(
          context,
          detail == null ? 'Producto creado.' : 'Producto actualizado.',
        );
      }
    } on ApiException catch (error) {
      if (mounted) posSnack(context, error.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 40,
                  color: PoslyColors.turquoise,
                ),
                const SizedBox(height: 10),
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => _load(_searchController.text),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  decoration: const InputDecoration(
                    labelText: 'Buscar producto',
                    hintText: 'Nombre, SKU o código de barras',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Escanear código de barras',
                onPressed: _scanForSearch,
                icon: const Icon(Icons.qr_code_scanner_rounded),
              ),
              const SizedBox(width: 4),
              FilledButton.icon(
                onPressed: _canCreate ? () => _openForm() : null,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Nuevo'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _products.isEmpty
              ? const Center(child: Text('No hay productos para mostrar.'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: _products.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final product = _products[index];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: PoslyColors.turquoise.withValues(
                            alpha: 0.14,
                          ),
                          child: const Icon(
                            Icons.inventory_2_outlined,
                            color: PoslyColors.turquoise,
                          ),
                        ),
                        title: Text(
                          product.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          [
                            if (product.sku != null) 'SKU ${product.sku}',
                            if (product.barcode != null)
                              'CB ${product.barcode}',
                            money(product.price),
                          ].join(' · '),
                        ),
                        trailing: IconButton(
                          tooltip: 'Editar producto',
                          onPressed: _canEdit ? () => _openForm(product) : null,
                          icon: const Icon(Icons.edit_outlined),
                        ),
                        onTap: _canEdit ? () => _openForm(product) : null,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _ProductFormDialog extends StatefulWidget {
  const _ProductFormDialog({
    required this.options,
    required this.product,
    required this.onScanBarcode,
  });

  final CatalogOptions options;
  final ProductDetail? product;
  final Future<String?> Function(BuildContext context) onScanBarcode;

  @override
  State<_ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<_ProductFormDialog> {
  late final TextEditingController _name;
  late final TextEditingController _sku;
  late final TextEditingController _barcode;
  late final TextEditingController _description;
  late final TextEditingController _price;
  late final TextEditingController _minimumStock;
  late String _baseUomId;
  String? _categoryId;
  String? _brandId;
  String? _taxProfileId;
  String? _priceListId;
  late String _productType;
  late bool _tracksInventory;
  late bool _allowDecimal;
  late bool _isActive;
  String? _error;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    _name = TextEditingController(text: product?.name ?? '');
    _sku = TextEditingController(text: product?.sku ?? '');
    _barcode = TextEditingController(text: product?.barcode ?? '');
    _description = TextEditingController(text: product?.description ?? '');
    _price = TextEditingController(
      text: product == null ? '' : product.currentPrice.toStringAsFixed(2),
    );
    _minimumStock = TextEditingController(
      text: product == null ? '0' : product.minimumStock.toStringAsFixed(0),
    );
    _baseUomId =
        product?.baseUomId ??
        (widget.options.units.isEmpty ? '' : widget.options.units.first.id);
    _categoryId = product?.categoryId;
    _brandId = product?.brandId;
    _taxProfileId = product?.taxProfileId;
    _priceListId = widget.options.priceLists.isEmpty
        ? null
        : widget.options.priceLists.first.id;
    _productType = product?.productType ?? 'stock';
    _tracksInventory = product?.tracksInventory ?? true;
    _allowDecimal = product?.allowDecimalQty ?? false;
    _isActive = product?.isActive ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _sku.dispose();
    _barcode.dispose();
    _description.dispose();
    _price.dispose();
    _minimumStock.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'El nombre es obligatorio.');
      return;
    }
    if (_baseUomId.isEmpty) {
      setState(() => _error = 'Selecciona una unidad base.');
      return;
    }
    final priceText = _price.text.trim().replaceAll(',', '.');
    final price = priceText.isEmpty ? null : double.tryParse(priceText);
    if (priceText.isNotEmpty && (price == null || price < 0)) {
      setState(() => _error = 'El precio no es válido.');
      return;
    }

    Navigator.pop(
      context,
      ProductDraft(
        name: name,
        baseUomId: _baseUomId,
        sku: _sku.text,
        barcode: _barcode.text,
        description: _description.text,
        categoryId: _categoryId,
        brandId: _brandId,
        taxProfileId: _taxProfileId,
        productType: _productType,
        tracksInventory: _tracksInventory,
        minimumStock:
            double.tryParse(_minimumStock.text.trim().replaceAll(',', '.')) ??
            0,
        allowDecimalQty: _allowDecimal,
        isActive: _isActive,
        price: price,
        priceListId: _priceListId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.product == null ? 'Nuevo producto' : 'Editar producto',
      ),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nombre *'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _sku,
                      decoration: const InputDecoration(labelText: 'SKU'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _barcode,
                      decoration: const InputDecoration(
                        labelText: 'Código de barras',
                        suffixIcon: Icon(Icons.qr_code_scanner_rounded),
                      ),
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Escanear código',
                    onPressed: () async {
                      final code = await widget.onScanBarcode(context);
                      if (code != null) _barcode.text = code;
                    },
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _description,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Descripción'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _baseUomId.isEmpty ? null : _baseUomId,
                      decoration: const InputDecoration(
                        labelText: 'Unidad base *',
                      ),
                      items: [
                        for (final unit in widget.options.units)
                          DropdownMenuItem(
                            value: unit.id,
                            child: Text(
                              unit.symbol == null
                                  ? unit.name
                                  : '${unit.name} (${unit.symbol})',
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _baseUomId = value);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      initialValue: _categoryId,
                      decoration: const InputDecoration(labelText: 'Categoría'),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Sin categoría'),
                        ),
                        for (final category in widget.options.categories)
                          DropdownMenuItem<String?>(
                            value: category.id,
                            child: Text(category.name),
                          ),
                      ],
                      onChanged: (value) => setState(() => _categoryId = value),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      initialValue: _brandId,
                      decoration: const InputDecoration(labelText: 'Marca'),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Sin marca'),
                        ),
                        for (final brand in widget.options.brands)
                          DropdownMenuItem<String?>(
                            value: brand.id,
                            child: Text(brand.name),
                          ),
                      ],
                      onChanged: (value) => setState(() => _brandId = value),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      initialValue: _taxProfileId,
                      decoration: const InputDecoration(labelText: 'Impuesto'),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Sin impuesto'),
                        ),
                        for (final tax in widget.options.taxProfiles)
                          DropdownMenuItem<String?>(
                            value: tax.id,
                            child: Text(tax.name),
                          ),
                      ],
                      onChanged: (value) =>
                          setState(() => _taxProfileId = value),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _productType,
                      decoration: const InputDecoration(labelText: 'Tipo'),
                      items: const [
                        DropdownMenuItem(
                          value: 'stock',
                          child: Text('Producto'),
                        ),
                        DropdownMenuItem(
                          value: 'service',
                          child: Text('Servicio'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _productType = value;
                            if (value == 'service') _tracksInventory = false;
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _price,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Precio',
                        prefixText: '\$ ',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _minimumStock,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Existencia mínima',
                      ),
                    ),
                  ),
                ],
              ),
              if (widget.options.priceLists.isNotEmpty) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _priceListId,
                  decoration: const InputDecoration(
                    labelText: 'Lista de precios',
                  ),
                  items: [
                    for (final list in widget.options.priceLists)
                      DropdownMenuItem(value: list.id, child: Text(list.name)),
                  ],
                  onChanged: (value) => setState(() => _priceListId = value),
                ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Controla inventario'),
                value: _tracksInventory,
                onChanged: _productType == 'service'
                    ? null
                    : (value) => setState(() => _tracksInventory = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Permite cantidades decimales'),
                value: _allowDecimal,
                onChanged: (value) => setState(() => _allowDecimal = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Activo'),
                value: _isActive,
                onChanged: (value) => setState(() => _isActive = value),
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _save, child: const Text('Guardar')),
      ],
    );
  }
}

const _demoOptions = CatalogOptions(
  categories: [CatalogOptionItem(id: 'demo-cat', name: 'Abarrotes')],
  brands: [CatalogOptionItem(id: 'demo-brand', name: 'Genérica')],
  units: [CatalogOptionItem(id: 'demo-pza', name: 'Pieza', symbol: 'PZA')],
  taxProfiles: [CatalogOptionItem(id: 'demo-iva', name: 'IVA 16%')],
  priceLists: [CatalogOptionItem(id: 'demo-price', name: 'Precio general')],
);
