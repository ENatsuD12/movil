import 'package:flutter_test/flutter_test.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/core/auth/auth_controller.dart';
import 'package:posly/core/auth/auth_repository.dart';
import 'package:posly/features/offline/offline_sync_service.dart';
import 'package:posly/features/settings/viewmodels/settings_view_model.dart';

void main() {
  group('SettingsViewModel', () {
    test('expone la cuenta y alterna el tema', () {
      final auth = AuthController(_FakeAuthGateway())..userName = 'Ana Pérez';
      var toggles = 0;
      var opens = 0;

      final vm = SettingsViewModel(
        auth: auth,
        isDarkMode: false,
        onToggleTheme: () => toggles += 1,
        onOpenSync: () => opens += 1,
      );

      expect(vm.userName, 'Ana Pérez');
      expect(vm.initials, 'AP');
      expect(vm.contextLabel, 'Mi tienda · Sucursal principal');
      expect(vm.isDarkMode, isFalse);

      vm.toggleTheme();
      expect(vm.isDarkMode, isTrue);
      expect(toggles, 1);

      vm.updateTheme(false);
      expect(vm.isDarkMode, isFalse);

      vm.openSync();
      expect(opens, 1);

      vm.dispose();
    });

    test('sin servicio offline no hay estado de sincronización', () async {
      final auth = AuthController(_FakeAuthGateway());
      final vm = SettingsViewModel(
        auth: auth,
        isDarkMode: false,
        onToggleTheme: () {},
        onOpenSync: () {},
      );

      expect(vm.hasOffline, isFalse);
      expect(vm.online, isFalse);
      expect(vm.pending, 0);

      await vm.syncNow();
      expect(vm.syncing, isFalse);

      vm.dispose();
    });

    test('refleja el estado y los cambios del servicio offline', () async {
      final service = OfflineSyncService(
        api: ApiClient(),
        tokenProvider: () => null,
        branchIdProvider: () => null,
      );
      service.online.value = false;
      service.pendingCount.value = 3;

      final vm = SettingsViewModel(
        auth: AuthController(_FakeAuthGateway()),
        isDarkMode: false,
        onToggleTheme: () {},
        onOpenSync: () {},
        offline: service,
      );

      var notifications = 0;
      vm.addListener(() => notifications += 1);

      expect(vm.hasOffline, isTrue);
      expect(vm.online, isFalse);
      expect(vm.pending, 3);

      service.pendingCount.value = 7;
      expect(vm.pending, 7);

      service.online.value = true;
      expect(vm.online, isTrue);
      expect(notifications, greaterThanOrEqualTo(2));

      vm.dispose();
      await service.dispose();
    });

    test('cerrar sesión delega en AuthController', () async {
      final gateway = _FakeAuthGateway();
      final auth = AuthController(gateway);
      final vm = SettingsViewModel(
        auth: auth,
        isDarkMode: false,
        onToggleTheme: () {},
        onOpenSync: () {},
      );

      await vm.logout();

      expect(gateway.logoutCalls, 1);

      vm.dispose();
    });
  });
}

class _FakeAuthGateway implements AuthGateway {
  int logoutCalls = 0;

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
  Future<void> logout() async {
    logoutCalls += 1;
  }

  @override
  Future<void> clearSession() async {}
}
