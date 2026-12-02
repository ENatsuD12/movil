import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import 'purchases_tab.dart';
import 'purchasing_repository.dart';
import 'replenishment_tab.dart';
import 'suppliers_tab.dart';
import 'viewmodels/purchasing_view_model.dart';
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
  late final PurchasingViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = PurchasingViewModel(
      api: widget.api,
      token: widget.token,
      isDemo: widget.isDemo,
      permissions: widget.permissions,
    );
    _tabs = TabController(length: PurchasingViewModel.tabCount, vsync: this);
    _tabs.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (_tabs.indexIsChanging) return;
    _vm.selectTab(_tabs.index);
  }

  @override
  void dispose() {
    _tabs.removeListener(_onTabChanged);
    _tabs.dispose();
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    final PurchasingRepository repository = _vm.repository;

    return Column(
      children: [
        if (_vm.isDemo)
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
                repository: repository,
                isDemo: _vm.isDemo,
                permissions: _vm.permissions,
              ),
              VisitsOffersTab(
                repository: repository,
                catalog: _vm.catalog,
                isDemo: _vm.isDemo,
                permissions: _vm.permissions,
              ),
              PurchasesTab(
                repository: repository,
                commerce: _vm.commerce,
                catalog: _vm.catalog,
                isDemo: _vm.isDemo,
                permissions: _vm.permissions,
              ),
              ReplenishmentTab(
                repository: repository,
                isDemo: _vm.isDemo,
                permissions: _vm.permissions,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
