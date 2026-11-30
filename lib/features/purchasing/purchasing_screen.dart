import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import '../catalog/catalog_repository.dart';
import '../commerce/commerce_repository.dart';
import 'purchases_tab.dart';
import 'purchasing_repository.dart';
import 'replenishment_tab.dart';
import 'suppliers_tab.dart';
import 'visits_tab.dart';

class PurchasingScreen extends StatefulWidget {
  const PurchasingScreen({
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
  State<PurchasingScreen> createState() => _PurchasingScreenState();
}

class _PurchasingScreenState extends State<PurchasingScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late final PurchasingRepository _repository;
  late final CatalogRepository _catalog;
  late final CommerceRepository _commerce;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    _repository = PurchasingRepository(api: widget.api, token: widget.token);
    _catalog = CatalogRepository(api: widget.api, token: widget.token);
    _commerce = CommerceRepository(api: widget.api, token: widget.token);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (widget.isDemo)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: PoslyColors.turquoise.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Modo demostración: las compras, visitas, ofertas y '
              'recomendaciones no se guardan.',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        Material(
          color: Theme.of(context).colorScheme.surface,
          child: TabBar(
            controller: _tabs,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: const [
              Tab(
                icon: Icon(Icons.local_shipping_outlined),
                text: 'Proveedores',
              ),
              Tab(icon: Icon(Icons.event_note_outlined), text: 'Visitas'),
              Tab(icon: Icon(Icons.shopping_cart_outlined), text: 'Compras'),
              Tab(icon: Icon(Icons.auto_awesome_outlined), text: 'Reposición'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              SuppliersTab(
                repository: _repository,
                isDemo: widget.isDemo,
                permissions: widget.permissions,
              ),
              VisitsOffersTab(
                repository: _repository,
                catalog: _catalog,
                isDemo: widget.isDemo,
                permissions: widget.permissions,
              ),
              PurchasesTab(
                repository: _repository,
                commerce: _commerce,
                catalog: _catalog,
                isDemo: widget.isDemo,
                permissions: widget.permissions,
              ),
              ReplenishmentTab(
                repository: _repository,
                isDemo: widget.isDemo,
                permissions: widget.permissions,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
