import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:posly/app/posly_app.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/core/auth/auth_controller.dart';
import 'package:posly/core/auth/auth_repository.dart';

void main() {
  testWidgets('welcome screen switches theme', (tester) async {
    final auth = AuthController(_FakeAuthGateway());
    await auth.restoreSession();

    await tester.pumpWidget(PoslyApp(auth: auth, api: ApiClient()));
    await tester.pumpAndSettle();

    expect(find.text('Empieza hoy'), findsOneWidget);
    await tester.tap(find.byTooltip('Modo oscuro'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Modo claro'), findsOneWidget);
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
  Future<void> logout() async {}

  @override
  Future<void> clearSession() async {}
}
