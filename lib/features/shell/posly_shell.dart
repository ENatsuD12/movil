import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import '../../core/auth/auth_controller.dart';
import '../../core/auth/auth_session.dart';
import '../../core/security/security_service.dart';
import '../catalog/catalog_screen.dart';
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
import '../settings/settings_screen.dart';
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
  final Set<PoslyModuleGroup> _expandedGroups = <PoslyModuleGroup>{};
  int _selectedIndex = 0;

  bool get _isWide => MediaQuery.sizeOf(context).width >= 1000;

  bool get _isCompact => MediaQuery.sizeOf(context).width < 600;

  int get _notificationsIndex => poslyModules.length + 1;

  int get _syncIndex => poslyModules.length + 2;

  int get _settingsIndex => poslyModules.length + 3;

  bool _canSee(PoslyModule module) =>
      widget.auth.isDemo ||
      widget.auth.permissions.isEmpty ||
      module.canView(widget.auth.permissions);

  List<int> get _visibleModuleIndices => [
    for (var index = 0; index < poslyModules.length; index++)
      if (_canSee(poslyModules[index])) index,
  ];

  /// Módulos secundarios del grupo. Los accesos principales viven en la barra
  /// inferior para no duplicar opciones.
  List<int> _moduleIndicesFor(PoslyModuleGroup group) => [
    for (var index = 1; index < poslyModules.length; index++)
      if (poslyModules[index].group == group &&
          _canSee(poslyModules[index]) &&
          !_isBottomModule(index))
        index,
  ];

  bool _isBottomModule(int index) {
    if (_isWide) return false;
    const bottomPaths = ['sales', 'online-orders', 'inventory'];
    return bottomPaths.any((path) => moduleIndexForPath(path) == index);
  }

  String get _title {
    if (_selectedIndex == 0) return 'Inicio';
    if (_selectedIndex == _notificationsIndex) return 'Notificaciones';
    if (_selectedIndex == _syncIndex) return 'Sincronización';
    if (_selectedIndex == _settingsIndex) return 'Configuración';
    final moduleIndex = _selectedIndex - 1;
    if (moduleIndex < 0 || moduleIndex >= poslyModules.length) return 'Inicio';
    return poslyModules[moduleIndex].title;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: _isCompact ? 4 : 20,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 2),
            Text(
              widget.auth.contextLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            color: Theme.of(context).colorScheme.outline,
          ),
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
            tooltip: 'Notificaciones',
            onPressed: () =>
                setState(() => _selectedIndex = _notificationsIndex),
            icon: const Icon(Icons.notifications_none_rounded),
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
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: PoslyColors.turquoise.withValues(alpha: 0.16),
                child: Text(
                  _avatarInitials,
                  style: const TextStyle(
                    color: PoslyColors.navy,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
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
      bottomNavigationBar: _isWide ? null : _bottomNavigation(),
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
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final background = dark
        ? PoslyColors.sidebarDarkBackground
        : PoslyColors.sidebarLightBackground;
    final foreground = dark
        ? PoslyColors.sidebarDarkForeground
        : PoslyColors.sidebarLightForeground;
    final muted = dark
        ? PoslyColors.darkTextSecondary
        : PoslyColors.textSecondary;
    final accent = dark
        ? PoslyColors.sidebarDarkAccent
        : PoslyColors.sidebarLightAccent;
    final border = dark
        ? PoslyColors.sidebarDarkBorder
        : PoslyColors.sidebarLightBorder;

    return ColoredBox(
      color: background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 12, 14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: PoslyColors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: border),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Image.asset(
                    'assets/images/LOGO-CLARO.png',
                    fit: BoxFit.contain,
                    semanticLabel: 'Posly',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Posly',
                        style: TextStyle(
                          color: foreground,
                          fontSize: 20,
                          height: 1,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Tu punto de venta',
                        style: TextStyle(
                          color: muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isDrawer)
                  IconButton(
                    tooltip: 'Cerrar menú',
                    onPressed: () => Navigator.pop(context),
                    color: muted,
                    icon: const Icon(Icons.close_rounded),
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: border),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              children: [
                if (_isWide) ...[
                  _navItem(
                    index: 0,
                    title: 'Dashboard',
                    icon: Icons.space_dashboard_outlined,
                    isDrawer: isDrawer,
                    foreground: foreground,
                    muted: muted,
                    accent: accent,
                  ),
                  if (_canSee(poslyModules.first))
                    _navItem(
                      index: 1,
                      title: poslyModules.first.title,
                      icon: poslyModules.first.icon,
                      isDrawer: isDrawer,
                      foreground: foreground,
                      muted: muted,
                      accent: accent,
                    ),
                ],
                for (final group in const [
                  PoslyModuleGroup.operation,
                  PoslyModuleGroup.catalog,
                  PoslyModuleGroup.inventory,
                  PoslyModuleGroup.purchasing,
                  PoslyModuleGroup.reports,
                ])
                  _navGroup(
                    group: group,
                    isDrawer: isDrawer,
                    foreground: foreground,
                    muted: muted,
                    accent: accent,
                    border: border,
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Divider(height: 1, color: border),
                ),
                _navItem(
                  index: _settingsIndex,
                  title: 'Configuración',
                  icon: Icons.settings_outlined,
                  isDrawer: isDrawer,
                  foreground: foreground,
                  muted: muted,
                  accent: accent,
                ),
              ],
            ),
          ),
          Divider(height: 1, color: border),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _showContextPicker,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: PoslyColors.turquoise.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.storefront_rounded,
                          color: PoslyColors.turquoise,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.auth.businessName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: foreground,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              widget.auth.isDemo
                                  ? 'Modo demostración'
                                  : widget.auth.branchName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: muted, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        widget.auth.hasMultipleContexts
                            ? Icons.swap_horiz_rounded
                            : Icons.more_horiz_rounded,
                        color: muted,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: PoslyColors.turquoise.withValues(
                    alpha: 0.16,
                  ),
                  child: Text(
                    _avatarInitials,
                    style: const TextStyle(
                      color: PoslyColors.navy,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.auth.userName ?? 'Usuario',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: foreground,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        widget.auth.contextLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: muted, fontSize: 10.5),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Cerrar sesión',
                  onPressed: _logout,
                  color: muted,
                  icon: const Icon(Icons.logout_rounded, size: 20),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _navItem({
    required int index,
    required String title,
    required IconData icon,
    required bool isDrawer,
    required Color foreground,
    required Color muted,
    required Color accent,
  }) {
    final selected = _selectedIndex == index;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          setState(() => _selectedIndex = index);
          if (isDrawer) Navigator.pop(context);
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? accent : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 32,
                child: Icon(
                  icon,
                  size: 20,
                  color: selected ? PoslyColors.turquoise : muted,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? foreground : muted,
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              if (selected)
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: PoslyColors.turquoise,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navGroup({
    required PoslyModuleGroup group,
    required bool isDrawer,
    required Color foreground,
    required Color muted,
    required Color accent,
    required Color border,
  }) {
    final children = _moduleIndicesFor(group);
    if (children.isEmpty) return const SizedBox.shrink();

    final hasActive = children.any((index) => _selectedIndex == index + 1);
    final expanded = _expandedGroups.contains(group) || hasActive;

    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() {
              if (expanded && !hasActive) {
                _expandedGroups.remove(group);
              } else {
                _expandedGroups.add(group);
              }
            }),
            child: Container(
              constraints: const BoxConstraints(minHeight: 46),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: hasActive ? accent : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 32,
                    child: Icon(
                      group.icon,
                      size: 20,
                      color: hasActive ? PoslyColors.turquoise : muted,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      group.label,
                      style: TextStyle(
                        color: hasActive ? foreground : muted,
                        fontSize: 13.5,
                        fontWeight: hasActive
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: muted,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (expanded)
          Container(
            margin: const EdgeInsets.only(left: 22),
            padding: const EdgeInsets.only(left: 10, top: 2, bottom: 2),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: border)),
            ),
            child: Column(
              children: [
                for (final index in children)
                  _navChild(
                    index: index + 1,
                    title: poslyModules[index].title,
                    icon: poslyModules[index].icon,
                    isDrawer: isDrawer,
                    foreground: foreground,
                    muted: muted,
                    accent: accent,
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _navChild({
    required int index,
    required String title,
    required IconData icon,
    required bool isDrawer,
    required Color foreground,
    required Color muted,
    required Color accent,
  }) {
    final selected = _selectedIndex == index;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          setState(() => _selectedIndex = index);
          if (isDrawer) Navigator.pop(context);
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: selected ? accent : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? PoslyColors.turquoise : muted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? foreground : muted,
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
              if (selected)
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: PoslyColors.turquoise,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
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

    for (final path in const ['sales', 'online-orders', 'inventory']) {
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

    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = dark
        ? PoslyColors.sidebarDarkAccent
        : PoslyColors.sidebarLightAccent;
    final selectedColor = dark ? PoslyColors.turquoise : PoslyColors.navy;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(color: Theme.of(context).colorScheme.outline),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(
            children: [
              for (final destination in destinations)
                Expanded(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () =>
                          setState(() => _selectedIndex = destination.index),
                      child: Container(
                        margin: const EdgeInsets.fromLTRB(4, 6, 4, 6),
                        decoration: BoxDecoration(
                          color: _selectedIndex == destination.index
                              ? accent
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              destination.icon,
                              size: 22,
                              color: _selectedIndex == destination.index
                                  ? selectedColor
                                  : Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              destination.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: _selectedIndex == destination.index
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: _selectedIndex == destination.index
                                    ? selectedColor
                                    : Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _shortLabel(String path) => switch (path) {
    'sales' => 'POS',
    'online-orders' => 'Pedidos',
    'inventory' => 'Inventario',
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
    if (_selectedIndex == _settingsIndex) {
      return SettingsScreen(
        auth: widget.auth,
        isDarkMode: widget.isDarkMode,
        onToggleTheme: widget.onToggleTheme,
        onOpenSync: () => setState(() => _selectedIndex = _syncIndex),
        offline: widget.offline,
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
