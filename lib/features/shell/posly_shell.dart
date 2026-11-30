import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import '../../core/auth/auth_controller.dart';
import '../../core/auth/auth_session.dart';
import '../../core/security/security_service.dart';
import '../../shared/posly_brand_mark.dart';
import '../catalog/catalog_screen.dart';
import '../compliance/compliance_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../inventory/inventory_screen.dart';
import '../modules/module_screen.dart';
import '../offline/offline_screen.dart';
import '../offline/offline_sync_service.dart';
import '../orders/orders_screen.dart';
import '../pos/pos_screen.dart';
import '../purchasing/purchasing_screen.dart';
import '../reports/notifications_screen.dart';
import '../reports/reports_screen.dart';
import 'posly_modules.dart';

class PoslyShell extends StatefulWidget {
  const PoslyShell({
    required this.auth,
    required this.api,
    required this.onToggleTheme,
    required this.isDarkMode,
    this.offline,
    super.key,
  });

  final AuthController auth;
  final ApiClient api;
  final OfflineSyncService? offline;
  final VoidCallback onToggleTheme;
  final bool isDarkMode;

  @override
  State<PoslyShell> createState() => _PoslyShellState();
}

class _PoslyShellState extends State<PoslyShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedIndex = 0;

  bool get _isWide => MediaQuery.sizeOf(context).width >= 1000;

  bool get _isCompact => MediaQuery.sizeOf(context).width < 600;

  int get _complianceIndex => poslyModules.length + 1;

  int get _notificationsIndex => poslyModules.length + 2;

  int get _syncIndex => poslyModules.length + 3;

  bool _canSee(PoslyModule module) =>
      widget.auth.isDemo ||
      widget.auth.permissions.isEmpty ||
      module.canView(widget.auth.permissions);

  List<int> get _visibleModuleIndices => [
    for (var index = 0; index < poslyModules.length; index++)
      if (_canSee(poslyModules[index])) index,
  ];

  String get _title {
    if (_selectedIndex == 0) return 'Inicio';
    if (_selectedIndex == _complianceIndex) return 'Cumplimiento';
    if (_selectedIndex == _notificationsIndex) return 'Notificaciones';
    if (_selectedIndex == _syncIndex) return 'Sincronización';
    final moduleIndex = _selectedIndex - 1;
    if (moduleIndex < 0 || moduleIndex >= poslyModules.length) return 'Inicio';
    return poslyModules[moduleIndex].title;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: _isWide
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    widget.auth.contextLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              )
            : Text(
                _title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
        actions: [
          if (_isWide) _ConnectionChip(online: widget.api.isOnline),
          if (!widget.auth.isDemo && widget.auth.memberships.isNotEmpty)
            IconButton(
              tooltip: 'Cambiar negocio o sucursal',
              onPressed: _showContextPicker,
              icon: const Icon(Icons.store_mall_directory_outlined),
            ),
          IconButton(
            tooltip: widget.isDarkMode ? 'Modo claro' : 'Modo oscuro',
            onPressed: widget.onToggleTheme,
            icon: Icon(
              widget.isDarkMode
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Cuenta',
            onSelected: (value) {
              if (value == 'logout') _logout();
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    const Icon(Icons.logout_rounded),
                    const SizedBox(width: 10),
                    Text(
                      widget.auth.userName == null
                          ? 'Cerrar sesión'
                          : 'Salir de ${widget.auth.userName}',
                    ),
                  ],
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: CircleAvatar(radius: 17, child: Text(_avatarInitials)),
            ),
          ),
        ],
      ),
      drawer: _isWide
          ? null
          : Drawer(
              width: 290,
              child: SafeArea(child: _navigationPanel(isDrawer: true)),
            ),
      bottomNavigationBar: _isCompact ? _bottomNavigation() : null,
      body: Column(
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: SecurityService.compromised,
            builder: (context, compromised, _) {
              if (!compromised) return const SizedBox.shrink();
              return Container(
                width: double.infinity,
                color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.security_rounded,
                      color: Color(0xFFEF4444),
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Dispositivo comprometido (root/jailbreak). '
                        'La información puede estar expuesta.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          Expanded(
            child: Row(
              children: [
                if (_isWide) SizedBox(width: 264, child: _navigationPanel()),
                Expanded(child: _selectedPage()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _navigationPanel({bool isDrawer = false}) {
    return ColoredBox(
      color: PoslyColors.navy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
            child: Row(
              children: [
                const Expanded(
                  child: PoslyBrandMark(
                    compact: true,
                    color: PoslyColors.white,
                  ),
                ),
                if (isDrawer)
                  IconButton(
                    tooltip: 'Cerrar menú',
                    onPressed: () => Navigator.pop(context),
                    color: PoslyColors.blueGray,
                    icon: const Icon(Icons.close_rounded),
                  ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(22, 8, 20, 10),
            child: Text(
              'MENÚ PRINCIPAL',
              style: TextStyle(
                color: Color(0xFFDBDFE8),
                fontSize: 10,
                letterSpacing: 1.4,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _navigationTile(
                  index: 0,
                  title: 'Dashboard',
                  icon: Icons.space_dashboard_outlined,
                  isDrawer: isDrawer,
                ),
                for (var index = 0; index < poslyModules.length; index++)
                  if (_canSee(poslyModules[index]))
                    _navigationTile(
                      index: index + 1,
                      title: poslyModules[index].title,
                      icon: poslyModules[index].icon,
                      isDrawer: isDrawer,
                    ),
                _navigationTile(
                  index: _complianceIndex,
                  title: 'Cumplimiento',
                  icon: Icons.fact_check_outlined,
                  isDrawer: isDrawer,
                ),
                _navigationTile(
                  index: _notificationsIndex,
                  title: 'Notificaciones',
                  icon: Icons.notifications_none_rounded,
                  isDrawer: isDrawer,
                ),
                _navigationTile(
                  index: _syncIndex,
                  title: 'Sincronización',
                  icon: Icons.sync_rounded,
                  isDrawer: isDrawer,
                ),
              ],
            ),
          ),
          InkWell(
            onTap: _showContextPicker,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              margin: const EdgeInsets.all(14),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFFFF).withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 17,
                    backgroundColor: PoslyColors.turquoise,
                    child: Icon(
                      Icons.storefront_rounded,
                      color: PoslyColors.navy,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.auth.businessName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: PoslyColors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          widget.auth.isDemo
                              ? 'Modo demostración'
                              : widget.auth.branchName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: PoslyColors.blueGray,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ValueListenableBuilder<bool>(
                          valueListenable: widget.api.isOnline,
                          builder: (context, online, _) {
                            final color = online
                                ? const Color(0xFF22C55E)
                                : const Color(0xFFF59E0B);
                            return Row(
                              children: [
                                Icon(
                                  online
                                      ? Icons.wifi_rounded
                                      : Icons.wifi_off_rounded,
                                  size: 12,
                                  color: color,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  online ? 'En línea' : 'Sin conexión',
                                  style: TextStyle(
                                    color: color,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    widget.auth.hasMultipleContexts
                        ? Icons.swap_horiz_rounded
                        : Icons.more_horiz_rounded,
                    color: PoslyColors.blueGray,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navigationTile({
    required int index,
    required String title,
    required IconData icon,
    required bool isDrawer,
  }) {
    final selected = _selectedIndex == index;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            setState(() => _selectedIndex = index);
            if (isDrawer) Navigator.pop(context);
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            decoration: BoxDecoration(
              color: selected ? PoslyColors.turquoise : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 21,
                  color: selected ? PoslyColors.navy : PoslyColors.blueGray,
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? PoslyColors.navy : PoslyColors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bottomNavigation() {
    final destinations = <_BottomDestination>[
      const _BottomDestination(
        index: 0,
        label: 'Inicio',
        icon: Icons.space_dashboard_outlined,
      ),
    ];

    for (final path in const ['sales', 'inventory', 'cash/sessions/current']) {
      final moduleIndex = moduleIndexForPath(path);
      if (moduleIndex == null) continue;
      final module = poslyModules[moduleIndex];
      if (!_canSee(module)) continue;
      destinations.add(
        _BottomDestination(
          index: moduleIndex + 1,
          label: _shortLabel(path),
          icon: module.icon,
        ),
      );
    }

    final menuIndex = destinations.length;
    final selected = destinations.indexWhere(
      (destination) => destination.index == _selectedIndex,
    );

    return NavigationBar(
      selectedIndex: selected >= 0 ? selected : menuIndex,
      onDestinationSelected: (index) {
        if (index == menuIndex) {
          _scaffoldKey.currentState?.openDrawer();
          return;
        }
        setState(() => _selectedIndex = destinations[index].index);
      },
      destinations: [
        for (final destination in destinations)
          NavigationDestination(
            icon: Icon(destination.icon),
            label: destination.label,
          ),
        const NavigationDestination(
          icon: Icon(Icons.menu_rounded),
          label: 'Menú',
        ),
      ],
    );
  }

  String _shortLabel(String path) => switch (path) {
    'sales' => 'Ventas',
    'inventory' => 'Inventario',
    'cash/sessions/current' => 'Caja',
    _ => 'Módulo',
  };

  Widget _dashboardPage() {
    final contextKey =
        '${widget.auth.activeBusiness?.id}-${widget.auth.activeBranch?.id}';
    return DashboardScreen(
      key: ValueKey('dashboard-$contextKey'),
      api: widget.api,
      token: widget.auth.accessToken,
      isDemo: widget.auth.isDemo,
      visibleModuleIndices: _visibleModuleIndices,
      onOpenModule: (index) => setState(() => _selectedIndex = index),
    );
  }

  Widget _selectedPage() {
    if (_selectedIndex == 0) return _dashboardPage();
    if (_selectedIndex == _complianceIndex) return const ComplianceScreen();
    if (_selectedIndex == _notificationsIndex) {
      return NotificationsScreen(
        api: widget.api,
        token: widget.auth.accessToken,
        isDemo: widget.auth.isDemo,
      );
    }
    if (_selectedIndex == _syncIndex) {
      return SyncScreen(
        api: widget.api,
        token: widget.auth.accessToken,
        isDemo: widget.auth.isDemo,
        permissions: widget.auth.permissions,
        sync: widget.offline,
      );
    }

    final moduleIndex = _selectedIndex - 1;
    if (moduleIndex < 0 || moduleIndex >= poslyModules.length) {
      return _dashboardPage();
    }

    final module = poslyModules[moduleIndex];
    if (!_canSee(module)) {
      return _NoAccessScreen(onBack: () => setState(() => _selectedIndex = 0));
    }

    if (module.endpoints.any(
      (endpoint) => endpoint.path.startsWith('reports/'),
    )) {
      final contextKey =
          '${widget.auth.activeBusiness?.id}-${widget.auth.activeBranch?.id}';
      return ReportsScreen(
        key: ValueKey('reports-$contextKey'),
        api: widget.api,
        token: widget.auth.accessToken,
        isDemo: widget.auth.isDemo,
        permissions: widget.auth.permissions,
      );
    }

    if (module.endpoints.any((endpoint) => endpoint.path == 'sales')) {
      final contextKey =
          '${widget.auth.activeBusiness?.id}-${widget.auth.activeBranch?.id}';
      return PosScreen(
        key: ValueKey('pos-$contextKey'),
        api: widget.api,
        token: widget.auth.accessToken,
        isDemo: widget.auth.isDemo,
        permissions: widget.auth.permissions,
        offline: widget.offline,
      );
    }

    if (module.endpoints.any((endpoint) => endpoint.path == 'online-orders')) {
      final contextKey =
          '${widget.auth.activeBusiness?.id}-${widget.auth.activeBranch?.id}';
      return OrdersScreen(
        key: ValueKey('orders-$contextKey'),
        api: widget.api,
        token: widget.auth.accessToken,
        isDemo: widget.auth.isDemo,
        permissions: widget.auth.permissions,
      );
    }

    if (module.endpoints.any((endpoint) => endpoint.path == 'products')) {
      final contextKey =
          '${widget.auth.activeBusiness?.id}-${widget.auth.activeBranch?.id}';
      return CatalogScreen(
        key: ValueKey('catalog-$contextKey'),
        api: widget.api,
        token: widget.auth.accessToken,
        isDemo: widget.auth.isDemo,
        permissions: widget.auth.permissions,
      );
    }

    if (module.endpoints.any((endpoint) => endpoint.path == 'inventory')) {
      final contextKey =
          '${widget.auth.activeBusiness?.id}-${widget.auth.activeBranch?.id}';
      return InventoryScreen(
        key: ValueKey('inventory-$contextKey'),
        api: widget.api,
        token: widget.auth.accessToken,
        isDemo: widget.auth.isDemo,
        permissions: widget.auth.permissions,
        currentBranchId: widget.auth.activeBranch?.id,
        currentBranchName: widget.auth.branchName,
      );
    }

    if (module.endpoints.any(
      (endpoint) =>
          endpoint.path == 'purchases' || endpoint.path == 'suppliers',
    )) {
      final contextKey =
          '${widget.auth.activeBusiness?.id}-${widget.auth.activeBranch?.id}';
      return PurchasingScreen(
        key: ValueKey('purchasing-$contextKey'),
        api: widget.api,
        token: widget.auth.accessToken,
        isDemo: widget.auth.isDemo,
        permissions: widget.auth.permissions,
      );
    }

    return ModuleScreen(
      key: ValueKey(
        '$_selectedIndex-${widget.auth.activeBusiness?.id}-'
        '${widget.auth.activeBranch?.id}',
      ),
      module: module,
      api: widget.api,
      token: widget.auth.accessToken,
      isDemo: widget.auth.isDemo,
      permissions: widget.auth.permissions,
    );
  }

  Future<void> _showContextPicker() async {
    final memberships = widget.auth.memberships;
    if (memberships.isEmpty) {
      _showMessage('No hay negocios o sucursales en tu sesión.');
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.7,
          ),
          child: FutureBuilder<List<_ContextOption>>(
            future: _loadContextOptions(memberships),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 180,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'No se pudieron cargar las sucursales: ${snapshot.error}',
                  ),
                );
              }

              final options = snapshot.data ?? const <_ContextOption>[];
              if (options.length <= 1) {
                final message = options.isEmpty
                    ? 'No tienes sucursales asignadas.'
                    : 'Solo tienes acceso a ${options.first.businessName} · '
                          '${options.first.branchName}.';
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(message),
                );
              }

              return ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                children: [
                  Text(
                    'Negocio y sucursal',
                    style: Theme.of(sheetContext).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Elige el contexto con el que vas a operar.',
                    style: Theme.of(sheetContext).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  for (final option in options)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: PoslyColors.turquoise.withValues(
                            alpha: 0.16,
                          ),
                          child: const Icon(
                            Icons.storefront_rounded,
                            color: PoslyColors.turquoise,
                          ),
                        ),
                        title: Text(
                          option.businessName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(option.branchName),
                        trailing: option.isActive
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: PoslyColors.turquoise,
                              )
                            : const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _selectContext(option);
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Future<List<_ContextOption>> _loadContextOptions(
    List<PoslyMembership> memberships,
  ) async {
    final options = <_ContextOption>[];

    for (final membership in memberships) {
      final business = membership.business;
      if (business == null) continue;

      var branches = membership.branches;
      try {
        final remote = await widget.auth.branchesForBusiness(business.id);
        if (remote.isNotEmpty) branches = remote;
      } on ApiException {
        // Si /branches falla, se conservan las sucursales del login.
      }

      for (final branch in branches) {
        options.add(
          _ContextOption(
            businessId: business.id,
            branchId: branch.id,
            businessName: business.tradeName,
            branchName: branch.name,
            isActive:
                widget.auth.activeBusiness?.id == business.id &&
                widget.auth.activeBranch?.id == branch.id,
          ),
        );
      }
    }

    return options;
  }

  Future<void> _selectContext(_ContextOption option) async {
    final isSameContext =
        widget.auth.activeBusiness?.id == option.businessId &&
        widget.auth.activeBranch?.id == option.branchId;
    if (isSameContext) return;

    final success = await widget.auth.selectContext(
      businessId: option.businessId,
      branchId: option.branchId,
    );
    if (!mounted) return;
    if (success) {
      setState(() => _selectedIndex = 0);
    } else if (widget.auth.errorMessage != null) {
      _showMessage(widget.auth.errorMessage!);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String get _avatarInitials {
    final name = widget.auth.userName?.trim();
    if (name == null || name.isEmpty) return 'P';
    final parts = name.split(RegExp(r'\s+'));
    return parts.length == 1
        ? parts.first.substring(0, 1).toUpperCase()
        : '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Future<void> _logout() async {
    await widget.auth.logout();
    if (!mounted || widget.auth.errorMessage == null) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(widget.auth.errorMessage!)));
  }
}

class _ConnectionChip extends StatelessWidget {
  const _ConnectionChip({required this.online});

  final ValueNotifier<bool> online;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: online,
      builder: (context, isOnline, _) {
        final color = isOnline
            ? const Color(0xFF22C55E)
            : const Color(0xFFF59E0B);
        return Tooltip(
          message: isOnline
              ? 'Conectado al servidor'
              : 'Sin conexión con el servidor',
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                  size: 14,
                  color: color,
                ),
                const SizedBox(width: 6),
                Text(
                  isOnline ? 'En línea' : 'Sin conexión',
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NoAccessScreen extends StatelessWidget {
  const _NoAccessScreen({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                size: 42,
                color: PoslyColors.turquoise,
              ),
              const SizedBox(height: 12),
              Text(
                'Sin permiso para este módulo',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Solicita acceso a tu administrador. El backend seguirá '
                'validando cada operación.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onBack,
                icon: const Icon(Icons.home_rounded),
                label: const Text('Volver al inicio'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContextOption {
  const _ContextOption({
    required this.businessId,
    required this.branchId,
    required this.businessName,
    required this.branchName,
    required this.isActive,
  });

  final String businessId;
  final String branchId;
  final String businessName;
  final String branchName;
  final bool isActive;
}

class _BottomDestination {
  const _BottomDestination({
    required this.index,
    required this.label,
    required this.icon,
  });

  final int index;
  final String label;
  final IconData icon;
}
