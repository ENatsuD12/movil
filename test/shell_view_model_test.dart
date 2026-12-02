import 'package:flutter_test/flutter_test.dart';
import 'package:posly/core/auth/auth_controller.dart';
import 'package:posly/core/auth/auth_repository.dart';
import 'package:posly/features/shell/posly_modules.dart';
import 'package:posly/features/shell/viewmodels/shell_view_model.dart';

void main() {
  group('ShellViewModel', () {
    test('inicia en el dashboard y calcula los índices de páginas', () async {
      final auth = AuthController(_FakeAuthGateway());
      await auth.restoreSession();
      auth.enterDemoMode();

      final vm = ShellViewModel(auth: auth);

      expect(vm.selectedIndex, 0);
      expect(vm.title, 'Inicio');
      expect(vm.notificationsIndex, poslyModules.length + 1);
      expect(vm.syncIndex, poslyModules.length + 2);
      expect(vm.settingsIndex, poslyModules.length + 3);

      vm.dispose();
    });

    test('navega entre notificaciones, sincronización y configuración', () async {
      final auth = AuthController(_FakeAuthGateway());
      await auth.restoreSession();
      auth.enterDemoMode();

      final vm = ShellViewModel(auth: auth);
      var notifications = 0;
      vm.addListener(() => notifications++);

      vm.openNotifications();
      expect(vm.selectedIndex, vm.notificationsIndex);
      expect(vm.title, 'Notificaciones');

      vm.openSync();
      expect(vm.title, 'Sincronización');

      vm.openSettings();
      expect(vm.title, 'Configuración');

      vm.goHome();
      expect(vm.selectedIndex, 0);
      expect(vm.title, 'Inicio');
      expect(notifications, 4);

      vm.dispose();
    });

    test('no notifica ni cambia si el índice es el mismo', () async {
      final auth = AuthController(_FakeAuthGateway());
      await auth.restoreSession();
      auth.enterDemoMode();

      final vm = ShellViewModel(auth: auth);
      var notifications = 0;
      vm.addListener(() => notifications++);

      vm.selectIndex(0);
      vm.selectIndex(-1);
      expect(notifications, 0);

      vm.dispose();
    });

    test('abre y cierra el drawer', () async {
      final auth = AuthController(_FakeAuthGateway());
      await auth.restoreSession();
      auth.enterDemoMode();

      final vm = ShellViewModel(auth: auth);
      expect(vm.drawerOpen, isFalse);

      vm.openDrawer();
      expect(vm.drawerOpen, isTrue);

      vm.toggleDrawer();
      expect(vm.drawerOpen, isFalse);

      vm.setDrawerOpen(true);
      vm.closeDrawer();
      expect(vm.drawerOpen, isFalse);

      vm.dispose();
    });

    test('en demo todos los módulos son visibles', () async {
      final auth = AuthController(_FakeAuthGateway());
      await auth.restoreSession();
      auth.enterDemoMode();

      final vm = ShellViewModel(auth: auth);

      expect(vm.canSee(poslyModules.first), isTrue);
      expect(vm.visibleModuleIndices, hasLength(poslyModules.length));

      vm.dispose();
    });

    test('oculta módulos sin permiso', () async {
      final auth = AuthController(
        _FakeAuthGateway(
          session: const AuthResult(
            token: 'token',
            memberships: [
              PoslyMembership(
                id: 'membership-1',
                business: PoslyBusiness(id: 'business-1', tradeName: 'Demo'),
                branches: [PoslyBranch(id: 'branch-1', name: 'Centro')],
              ),
            ],
            permissions: {'sales.view'},
            activeBusinessId: 'business-1',
            activeBranchId: 'branch-1',
          ),
        ),
      );
      await auth.restoreSession();

      final vm = ShellViewModel(auth: auth);

      expect(vm.visibleModuleIndices, [0, 1]);
      expect(vm.canSeeIndex(2), isFalse);
      expect(vm.canSeeIndex(-1), isFalse);
      expect(vm.canSeeIndex(poslyModules.length), isFalse);

      vm.dispose();
    });

    test('sin permisos cargados deja pasar y delega al backend', () async {
      final auth = AuthController(_FakeAuthGateway());
      await auth.restoreSession();
      auth.enterDemoMode();
      auth.logout();

      final vm = ShellViewModel(auth: auth);

      expect(vm.canSee(poslyModules.first), isTrue);
      expect(vm.visibleModuleIndices, hasLength(poslyModules.length));

      vm.dispose();
    });

    test('agrupa módulos secundarios y respeta la barra inferior', () async {
      final auth = AuthController(_FakeAuthGateway());
      await auth.restoreSession();
      auth.enterDemoMode();

      final vm = ShellViewModel(auth: auth);

      final wide = vm.moduleIndicesFor(
        PoslyModuleGroup.operation,
        isWide: true,
      );
      // El acceso principal (POS, índice 0) vive en la barra inferior.
      expect(wide, [1, 2]);

      final compact = vm.moduleIndicesFor(
        PoslyModuleGroup.operation,
        isWide: false,
      );
      expect(compact, [2]);

      expect(vm.isBottomModule(0, isWide: false), isTrue);
      expect(vm.isBottomModule(0, isWide: true), isFalse);

      vm.dispose();
    });

    test('expande y contrae grupos', () async {
      final auth = AuthController(_FakeAuthGateway());
      await auth.restoreSession();
      auth.enterDemoMode();

      final vm = ShellViewModel(auth: auth);
      const group = PoslyModuleGroup.catalog;

      expect(vm.isGroupExpanded(group, isWide: false), isFalse);
      vm.toggleGroup(group, isWide: false);
      expect(vm.isGroupExpanded(group, isWide: false), isTrue);
      vm.toggleGroup(group, isWide: false);
      expect(vm.isGroupExpanded(group, isWide: false), isFalse);

      vm.dispose();
    });

    test('el grupo activo permanece expandido', () async {
      final auth = AuthController(_FakeAuthGateway());
      await auth.restoreSession();
      auth.enterDemoMode();

      final vm = ShellViewModel(auth: auth);
      const group = PoslyModuleGroup.catalog;
      final productsIndex = moduleIndexForPath('products')!;

      vm.selectIndex(productsIndex + 1);
      expect(vm.title, 'Productos');
      expect(vm.isGroupExpanded(group, isWide: false), isTrue);

      vm.dispose();
    });

    test('calcula las iniciales del avatar', () async {
      final auth = AuthController(_FakeAuthGateway());
      await auth.restoreSession();

      final vm = ShellViewModel(auth: auth);
      expect(vm.avatarInitials, 'P');

      vm.dispose();
    });

    test('carga las sucursales de cada membresía', () async {
      final auth = AuthController(
        _FakeAuthGateway(
          session: const AuthResult(
            token: 'token',
            memberships: [
              PoslyMembership(
                id: 'membership-1',
                business: PoslyBusiness(id: 'business-1', tradeName: 'Demo'),
                branches: [PoslyBranch(id: 'branch-1', name: 'Centro')],
              ),
            ],
            activeBusinessId: 'business-1',
            activeBranchId: 'branch-1',
          ),
          remoteBranches: const [
            PoslyBranch(id: 'branch-1', name: 'Centro'),
            PoslyBranch(id: 'branch-2', name: 'Norte'),
          ],
        ),
      );
      await auth.restoreSession();

      final vm = ShellViewModel(auth: auth);
      final options = await vm.loadContextOptions();

      expect(vm.loading, isFalse);
      expect(vm.error, isNull);
      expect(options, hasLength(2));
      expect(options.first.businessName, 'Demo');
      expect(options.first.isActive, isTrue);
      expect(options.last.isActive, isFalse);

      vm.dispose();
    });

    test('sin miembros no hay contexto que elegir', () async {
      final auth = AuthController(_FakeAuthGateway());
      await auth.restoreSession();
      auth.enterDemoMode();

      final vm = ShellViewModel(auth: auth);

      expect(vm.hasContexts, isFalse);
      expect(vm.canSwitchContext, isFalse);
      expect(await vm.loadContextOptions(), isEmpty);

      vm.dispose();
    });

    test('una sesión con varias sucursales puede cambiar de contexto', () async {
      final auth = AuthController(
        _FakeAuthGateway(
          session: const AuthResult(
            token: 'token',
            memberships: [
              PoslyMembership(
                id: 'membership-1',
                business: PoslyBusiness(id: 'business-1', tradeName: 'Demo'),
                branches: [PoslyBranch(id: 'branch-1', name: 'Centro')],
              ),
            ],
            activeBusinessId: 'business-1',
            activeBranchId: 'branch-1',
          ),
        ),
      );
      await auth.restoreSession();

      final vm = ShellViewModel(auth: auth);

      expect(vm.hasContexts, isTrue);
      expect(vm.canSwitchContext, isTrue);
      expect(vm.businessName, 'Demo');
      expect(vm.branchName, 'Centro');

      vm.dispose();
    });

    test('cuenta las notificaciones no leídas', () async {
      final auth = AuthController(_FakeAuthGateway());
      await auth.restoreSession();
      auth.enterDemoMode();

      final vm = ShellViewModel(auth: auth);
      expect(vm.hasUnreadNotifications, isFalse);

      vm.setUnreadNotifications(3);
      expect(vm.unreadNotifications, 3);
      expect(vm.hasUnreadNotifications, isTrue);

      vm.markNotificationsRead();
      expect(vm.unreadNotifications, 0);

      vm.setUnreadNotifications(-5);
      expect(vm.unreadNotifications, 0);

      vm.dispose();
    });
  });
}

class _FakeAuthGateway implements AuthGateway {
  _FakeAuthGateway({this.session, this.remoteBranches});

  final AuthResult? session;
  final List<PoslyBranch>? remoteBranches;

  @override
  Future<AuthResult?> restoreSession() async => session;

  @override
  Future<AuthResult> login(String email, String password) async =>
      const AuthResult(token: 'test-token', name: 'Ana');

  @override
  Future<AuthResult?> register({
    required String name,
    required String email,
    required String password,
  }) async => null;

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<AuthResult> selectContext({
    required String businessId,
    required String branchId,
  }) async => const AuthResult(token: 'test-token', name: 'Ana');

  @override
  Future<List<PoslyBranch>> branchesForBusiness(String businessId) async =>
      remoteBranches ?? const <PoslyBranch>[];

  @override
  Future<void> logout() async {}

  @override
  Future<void> clearSession() async {}
}
