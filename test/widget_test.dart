import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:posly/app/posly_app.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/core/auth/auth_controller.dart';
import 'package:posly/core/auth/auth_repository.dart';

void main() {
  testWidgets('welcome screen muestra la marca y el acceso', (tester) async {
    final auth = AuthController(_FakeAuthGateway());
    await auth.restoreSession();

    await tester.pumpWidget(PoslyApp(auth: auth, api: ApiClient()));
    await tester.pumpAndSettle();

    expect(find.text('Empieza hoy'), findsOneWidget);
    expect(find.textContaining('Tu negocio'), findsOneWidget);
    expect(find.textContaining('siempre en control'), findsOneWidget);
  });

  testWidgets('la barra inferior solo muestra accesos principales', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = AuthController(_FakeAuthGateway());
    await auth.restoreSession();
    auth.enterDemoMode();

    await tester.pumpWidget(PoslyApp(auth: auth, api: ApiClient()));
    await tester.pumpAndSettle();

    expect(find.text('Menú'), findsNothing);
    expect(find.text('Inicio'), findsWidgets);
    expect(find.text('POS'), findsOneWidget);
    expect(find.text('Inventario'), findsWidgets);
    expect(find.byTooltip('Notificaciones'), findsOneWidget);
  });

  testWidgets('configuración contiene tema y sincronización', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = AuthController(_FakeAuthGateway());
    await auth.restoreSession();
    auth.enterDemoMode();

    await tester.pumpWidget(PoslyApp(auth: auth, api: ApiClient()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Configuración'));
    await tester.pumpAndSettle();

    expect(find.text('Modo oscuro'), findsOneWidget);
    expect(find.text('Sincronización'), findsOneWidget);
    expect(find.text('Sincronización no disponible'), findsOneWidget);
  });

  testWidgets('account request is handled from the web or an admin', (
    tester,
  ) async {
    final auth = AuthController(_FakeAuthGateway());
    await auth.restoreSession();

    await tester.pumpWidget(PoslyApp(auth: auth, api: ApiClient()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Solicitar cuenta'));
    await tester.pump();

    expect(find.textContaining('web de PoSly'), findsOneWidget);
  });

  testWidgets('compact login uses the branded access header', (tester) async {
    final auth = AuthController(_FakeAuthGateway());
    await auth.restoreSession();

    await tester.pumpWidget(PoslyApp(auth: auth, api: ApiClient()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();

    expect(find.text('Tu tienda, bajo control.'), findsOneWidget);
    expect(find.text('Qué bueno verte'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('demo session opens dashboard without calling the API', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = AuthController(_FakeAuthGateway());
    await auth.restoreSession();
    auth.enterDemoMode();

    await tester.pumpWidget(PoslyApp(auth: auth, api: ApiClient()));
    await tester.pumpAndSettle();

    expect(find.text('¡Hola, qué gusto verte!'), findsOneWidget);
    expect(find.text('Tu negocio va por buen camino'), findsOneWidget);
    expect(find.text('Ventas de hoy'), findsOneWidget);
    expect(find.text('Ventas de la semana'), findsOneWidget);
    expect(
      find.text(
        'Estás explorando PoSly. Los datos son de ejemplo y no se guardan.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Configura API_BASE_URL'), findsNothing);
  });

  testWidgets('oculta módulos sin permiso en la navegación', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = AuthController(_SessionAuthGateway());
    await auth.restoreSession();

    await tester.pumpWidget(PoslyApp(auth: auth, api: ApiClient()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    expect(find.text('Punto de Venta'), findsWidgets);
    expect(find.text('Pedidos'), findsWidgets);
    expect(find.text('Clientes'), findsNothing);
    expect(find.text('Proveedores'), findsNothing);
  });
}

class _FakeAuthGateway implements AuthGateway {
  @override
  Future<AuthResult?> restoreSession() async => null;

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
      const <PoslyBranch>[];

  @override
  Future<void> logout() async {}

  @override
  Future<void> clearSession() async {}
}

class _SessionAuthGateway extends _FakeAuthGateway {
  @override
  Future<AuthResult?> restoreSession() async => const AuthResult(
    token: 'test-token',
    name: 'Ana',
    memberships: [
      PoslyMembership(
        id: 'membership-1',
        business: PoslyBusiness(id: 'business-1', tradeName: 'Posly Demo'),
        branches: [PoslyBranch(id: 'branch-1', name: 'Sucursal Centro')],
      ),
    ],
    permissions: {'sales.view'},
    activeBusinessId: 'business-1',
    activeBranchId: 'branch-1',
  );
}
