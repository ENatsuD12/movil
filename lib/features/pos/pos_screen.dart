import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import '../commerce/commerce_repository.dart';
import '../offline/offline_sync_service.dart';
import 'pos_cash_tab.dart';
import 'pos_customers_tab.dart';
import 'pos_history_tab.dart';
import 'pos_sale_tab.dart';

class PosScreen extends StatefulWidget {
  const PosScreen({
    required this.api,
    required this.token,
    required this.isDemo,
    required this.permissions,
    this.offline,
    super.key,
  });

  final ApiClient api;
  final String? token;
  final bool isDemo;
  final Set<String> permissions;
  final OfflineSyncService? offline;

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late final CommerceRepository _repository;
  final GlobalKey<PosHistoryTabState> _historyKey =
      GlobalKey<PosHistoryTabState>();
  final GlobalKey<PosCashTabState> _cashKey = GlobalKey<PosCashTabState>();

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    _repository = CommerceRepository(api: widget.api, token: widget.token);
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
            margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: PoslyColors.turquoise.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: PoslyColors.turquoise.withValues(alpha: 0.22),
              ),
            ),
            child: const Row(
              children: [
                Icon(Icons.science_outlined, color: PoslyColors.turquoise),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Modo demostración: puedes explorar el punto de venta, '
                    'pero las operaciones no se guardan.',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        Material(
          color: Theme.of(context).colorScheme.surface,
          child: TabBar(
            controller: _tabs,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: const [
              Tab(icon: Icon(Icons.point_of_sale_rounded), text: 'Venta'),
              Tab(icon: Icon(Icons.receipt_long_rounded), text: 'Historial'),
              Tab(
                icon: Icon(Icons.account_balance_wallet_rounded),
                text: 'Caja',
              ),
              Tab(icon: Icon(Icons.groups_rounded), text: 'Clientes'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              PosSaleTab(
                repository: _repository,
                isDemo: widget.isDemo,
                permissions: widget.permissions,
                offline: widget.offline,
                onSaleCompleted: () {
                  _historyKey.currentState?.reload();
                  _cashKey.currentState?.reload();
                },
              ),
              PosHistoryTab(
                key: _historyKey,
                repository: _repository,
                isDemo: widget.isDemo,
                permissions: widget.permissions,
              ),
              PosCashTab(
                key: _cashKey,
                repository: _repository,
                isDemo: widget.isDemo,
                permissions: widget.permissions,
              ),
              PosCustomersTab(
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
