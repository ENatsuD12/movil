import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:posly/app/posly_app.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/core/auth/auth_controller.dart';
import 'package:posly/core/auth/auth_repository.dart';

class _Gateway implements AuthGateway {
  @override
  Future<AuthResult?> restoreSession() async => null;

  @override
  Future<AuthResult> login(String email, String password) async =>
      const AuthResult(token: 'integration-token', name: 'Integración');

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
  }) async => const AuthResult(token: 'integration-token');

  @override
  Future<List<PoslyBranch>> branchesForBusiness(String businessId) async =>
      const <PoslyBranch>[];

  @override
  Future<void> logout() async {}

  @override
  Future<void> clearSession() async {}
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('el modo demo llega al dashboard', (tester) async {
    final auth = AuthController(_Gateway());
    await auth.restoreSession();
    auth.enterDemoMode();

    await tester.pumpWidget(PoslyApp(auth: auth, api: ApiClient()));
    await tester.pumpAndSettle();

    expect(find.text('¡Hola, qué gusto verte!'), findsOneWidget);
    expect(find.text('Tu negocio va por buen camino'), findsOneWidget);
  });
}
