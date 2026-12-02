import '../../../core/api/api_client.dart';
import '../../../core/auth/auth_controller.dart';
import '../../../core/mvvm/posly_view_model.dart';
import '../posly_modules.dart';

/// Una combinación negocio/sucursal disponible para operar.
class ShellContextOption {
  const ShellContextOption({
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

/// Estado y lógica del shell de navegación.
///
/// La vista (`PoslyShell`) solo pinta el `Scaffold`, el drawer, la barra
/// inferior y las pantallas; aquí viven la selección, el drawer, los permisos,
/// el contexto de negocio/sucursal y la navegación.
class ShellViewModel extends PoslyViewModel {
  ShellViewModel({required this.auth, List<PoslyModule>? modules})
    : _modules = modules ?? poslyModules;

  final AuthController auth;
  final List<PoslyModule> _modules;

  int _selectedIndex = 0;
  bool _drawerOpen = false;
  int _unreadNotifications = 0;
  final Set<PoslyModuleGroup> _expandedGroups = <PoslyModuleGroup>{};

  List<PoslyModule> get modules => _modules;

  int get selectedIndex => _selectedIndex;

  bool get drawerOpen => _drawerOpen;

  int get unreadNotifications => _unreadNotifications;

  bool get hasUnreadNotifications => _unreadNotifications > 0;

  /// Índice de la pantalla de notificaciones dentro del shell.
  int get notificationsIndex => _modules.length + 1;

  /// Índice de la pantalla de sincronización dentro del shell.
  int get syncIndex => _modules.length + 2;

  /// Índice de la pantalla de configuración dentro del shell.
  int get settingsIndex => _modules.length + 3;

  // --- Contexto de sesión (solo lectura) -----------------------------------

  bool get isDemo => auth.isDemo;

  String? get userName => auth.userName;

  String get businessName => auth.businessName;

  String get branchName => auth.branchName;

  String get contextLabel => auth.contextLabel;

  bool get hasMultipleContexts => auth.hasMultipleContexts;

  bool get hasContexts => auth.memberships.isNotEmpty;

  bool get canSwitchContext => !auth.isDemo && auth.memberships.isNotEmpty;

  String get avatarInitials {
    final name = auth.userName?.trim();
    if (name == null || name.isEmpty) return 'P';
    final parts = name.split(RegExp(r'\s+'));
    return parts.length == 1
        ? parts.first.substring(0, 1).toUpperCase()
        : '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  // --- Permisos y visibilidad de módulos -----------------------------------

  bool canSee(PoslyModule module) =>
      auth.isDemo ||
      auth.permissions.isEmpty ||
      module.canView(auth.permissions);

  bool canSeeIndex(int moduleIndex) {
    if (moduleIndex < 0 || moduleIndex >= _modules.length) return false;
    return canSee(_modules[moduleIndex]);
  }

  List<int> get visibleModuleIndices => [
    for (var index = 0; index < _modules.length; index++)
      if (canSee(_modules[index])) index,
  ];

  /// Módulos secundarios del grupo. Los accesos principales viven en la barra
  /// inferior para no duplicar opciones.
  List<int> moduleIndicesFor(
    PoslyModuleGroup group, {
    required bool isWide,
  }) => [
    for (var index = 1; index < _modules.length; index++)
      if (_modules[index].group == group &&
          canSee(_modules[index]) &&
          !isBottomModule(index, isWide: isWide))
        index,
  ];

  bool isBottomModule(int index, {required bool isWide}) {
    if (isWide) return false;
    const bottomPaths = ['sales', 'online-orders', 'inventory'];
    return bottomPaths.any((path) => moduleIndexForPath(path) == index);
  }

  // --- Título de la barra superior ----------------------------------------

  String get title {
    if (_selectedIndex == 0) return 'Inicio';
    if (_selectedIndex == notificationsIndex) return 'Notificaciones';
    if (_selectedIndex == syncIndex) return 'Sincronización';
    if (_selectedIndex == settingsIndex) return 'Configuración';
    final moduleIndex = _selectedIndex - 1;
    if (moduleIndex < 0 || moduleIndex >= _modules.length) return 'Inicio';
    return _modules[moduleIndex].title;
  }

  // --- Navegación y drawer -------------------------------------------------

  void selectIndex(int index) {
    if (index < 0 || index == _selectedIndex) return;
    _selectedIndex = index;
    notify();
  }

  void goHome() => selectIndex(0);

  void openNotifications() => selectIndex(notificationsIndex);

  void openSync() => selectIndex(syncIndex);

  void openSettings() => selectIndex(settingsIndex);

  void setUnreadNotifications(int count) {
    final value = count < 0 ? 0 : count;
    if (value == _unreadNotifications) return;
    _unreadNotifications = value;
    notify();
  }

  void markNotificationsRead() => setUnreadNotifications(0);

  void setDrawerOpen(bool open) {
    if (_drawerOpen == open) return;
    _drawerOpen = open;
    notify();
  }

  void openDrawer() => setDrawerOpen(true);

  void closeDrawer() => setDrawerOpen(false);

  void toggleDrawer() => setDrawerOpen(!_drawerOpen);

  // --- Grupos expandidos ---------------------------------------------------

  bool isGroupExpanded(PoslyModuleGroup group, {required bool isWide}) {
    final hasActive = moduleIndicesFor(
      group,
      isWide: isWide,
    ).any((index) => _selectedIndex == index + 1);
    return hasActive || _expandedGroups.contains(group);
  }

  void toggleGroup(PoslyModuleGroup group, {required bool isWide}) {
    final hasActive = moduleIndicesFor(
      group,
      isWide: isWide,
    ).any((index) => _selectedIndex == index + 1);
    final expanded = hasActive || _expandedGroups.contains(group);
    if (expanded && !hasActive) {
      _expandedGroups.remove(group);
    } else {
      _expandedGroups.add(group);
    }
    notify();
  }

  // --- Contexto de negocio / sucursal -------------------------------------

  /// Carga las sucursales de cada membresía. Si `/branches` falla se conservan
  /// las sucursales que vinieron en el login.
  Future<List<ShellContextOption>> loadContextOptions() async {
    final memberships = auth.memberships;
    if (memberships.isEmpty) return const <ShellContextOption>[];

    setLoading(true);
    setError(null);
    final options = <ShellContextOption>[];
    try {
      for (final membership in memberships) {
        final business = membership.business;
        if (business == null) continue;

        var branches = membership.branches;
        try {
          final remote = await auth.branchesForBusiness(business.id);
          if (remote.isNotEmpty) branches = remote;
        } on ApiException {
          // Si /branches falla, se conservan las sucursales del login.
        }

        for (final branch in branches) {
          options.add(
            ShellContextOption(
              businessId: business.id,
              branchId: branch.id,
              businessName: business.tradeName,
              branchName: branch.name,
              isActive:
                  auth.activeBusiness?.id == business.id &&
                  auth.activeBranch?.id == branch.id,
            ),
          );
        }
      }
    } finally {
      setLoading(false);
    }
    return options;
  }

  bool isActiveContext(ShellContextOption option) =>
      auth.activeBusiness?.id == option.businessId &&
      auth.activeBranch?.id == option.branchId;

  /// Cambia el contexto activo. Devuelve `false` si el backend lo rechaza.
  Future<bool> selectContext(ShellContextOption option) async {
    if (isActiveContext(option)) return true;

    setError(null);
    final success = await auth.selectContext(
      businessId: option.businessId,
      branchId: option.branchId,
    );
    if (!success) {
      setError(
        auth.errorMessage ?? 'No se pudo cambiar de negocio o sucursal.',
      );
      return false;
    }
    _selectedIndex = 0;
    notify();
    return true;
  }
}
