import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api/api_client.dart';
import '../catalog/catalog_repository.dart';
import '../commerce/commerce_models.dart';
import '../pos/pos_demo_data.dart';
import '../pos/pos_shared.dart';

String purchasingDate(DateTime? value) => posDate(value);

bool purchasingCan(Set<String> permissions, String permission) =>
    posCan(permissions, permission);

void purchasingSnack(
  BuildContext context,
  String message, {
  bool error = false,
}) {
  posSnack(context, message, error: error);
}

String visitStatusLabel(String status) => switch (status) {
  'scheduled' => 'Programada',
  'in_progress' => 'En curso',
  'completed' => 'Completada',
  'cancelled' => 'Cancelada',
  _ => status,
};

String purchaseConditionLabel(String condition) => switch (condition) {
  'cash' => 'Contado',
  'credit' => 'Crédito',
  _ => condition,
};

String purchasePaymentLabel(String status) => switch (status) {
  'paid' => 'Pagada',
  'pending' => 'Pendiente',
  _ => status,
};

String priorityLabel(String priority) => switch (priority) {
  'urgent' => 'Urgente',
  'high' => 'Alta',
  'medium' => 'Media',
  'low' => 'Baja',
  _ => priority,
};

String listItemStatusLabel(String status) => switch (status) {
  'pending' => 'Pendiente',
  'accepted' => 'Aceptado',
  'modified' => 'Modificado',
  'purchased' => 'Comprado',
  'partially_purchased' => 'Compra parcial',
  'postponed' => 'Pospuesto',
  'cancelled' => 'Cancelado',
  _ => status,
};

Future<ProductOption?> pickPurchasingProduct(
  BuildContext context, {
  required CatalogRepository repository,
  required bool isDemo,
}) {
  return showDialog<ProductOption>(
    context: context,
    builder: (context) =>
        _PurchasingProductPicker(repository: repository, isDemo: isDemo),
  );
}

class _PurchasingProductPicker extends StatefulWidget {
  const _PurchasingProductPicker({
    required this.repository,
    required this.isDemo,
  });

  final CatalogRepository repository;
  final bool isDemo;

  @override
  State<_PurchasingProductPicker> createState() =>
      _PurchasingProductPickerState();
}

class _PurchasingProductPickerState extends State<_PurchasingProductPicker> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<ProductOption> _products = const <ProductOption>[];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load([String search = '']) async {
    if (widget.isDemo) {
      final term = search.trim().toLowerCase();
      setState(() {
        _products = demoPosProducts
            .where(
              (product) =>
                  term.isEmpty ||
                  product.name.toLowerCase().contains(term) ||
                  (product.sku?.toLowerCase().contains(term) ?? false),
            )
            .toList();
        _loading = false;
      });
      return;
    }
    setState(() => _loading = true);
    try {
      final products = await widget.repository.searchProducts(search);
      if (!mounted) return;
      setState(() {
        _products = products;
        _loading = false;
      });
    } on ApiException {
      if (!mounted) return;
      setState(() {
        _products = const <ProductOption>[];
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Seleccionar producto'),
      content: SizedBox(
        width: 480,
        height: 420,
        child: Column(
          children: [
            TextField(
              controller: _search,
              onChanged: (_) {
                _debounce?.cancel();
                _debounce = Timer(
                  const Duration(milliseconds: 300),
                  () => _load(_search.text),
                );
              },
              decoration: const InputDecoration(
                labelText: 'Buscar',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      itemCount: _products.length,
                      itemBuilder: (context, index) {
                        final product = _products[index];
                        return ListTile(
                          title: Text(product.name),
                          subtitle: Text(
                            [
                              if (product.sku != null) product.sku!,
                              money(product.price),
                            ].join(' · '),
                          ),
                          onTap: () => Navigator.pop(context, product),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
      ],
    );
  }
}
