import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:posly/core/auth/auth_controller.dart';
import 'package:posly/core/auth/auth_repository.dart';

class _Gateway implements AuthGateway {
  AuthResult _session = const AuthResult(
    token: 'token-1',
    name: 'Ana',
    memberships: [
      PoslyMembership(
        id: 'membership-1',
        business: PoslyBusiness(id: 'business-1', tradeName: 'Negocio A'),
        branches: [PoslyBranch(id: 'branch-1', name: 'Sucursal 1')],
      ),
      PoslyMembership(
        id: 'membership-2',
        business: PoslyBusiness(id: 'business-2', tradeName: 'Negocio B'),
        branches: [
          PoslyBranch(id: 'branch-2a', name: 'Sucursal 2A'),
          PoslyBranch(id: 'branch-2b', name: 'Sucursal 2B'),
        ],
      ),
    ],
    permissions: {'sales.view'},
    activeBusinessId: 'business-1',
    activeBranchId: 'branch-1',
  );

  @override
  Future<AuthResult?> restoreSession() async => _session;

  @override
  Future<AuthResult> login(String email, String password) async => _session;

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
  }) async {
    _session = _session.copyWith(
      activeBusinessId: businessId,
      activeBranchId: branchId,
      permissions: {'sales.create'},
    );
    return _session;
  }

  @override
  Future<List<PoslyBranch>> branchesForBusiness(String businessId) async {
    for (final membership in _session.memberships) {
      if (membership.business?.id == businessId) return membership.branches;
    }
    return const <PoslyBranch>[];
  }

  @override
  Future<void> logout() async {}

  @override
  Future<void> clearSession() async {}
}

void main() {
  group('AuthController', () {
    test('expone el contexto activo y sus permisos', () async {
      final controller = AuthController(_Gateway());
      await controller.restoreSession();

      expect(controller.isAuthenticated, isTrue);
      expect(controller.businessName, 'Negocio A');
      expect(controller.branchName, 'Sucursal 1');
      expect(controller.permissions, {'sales.view'});
      expect(controller.can('sales.view'), isTrue);
      expect(controller.can('sales.create'), isFalse);
      expect(controller.hasMultipleContexts, isTrue);
    });

    test('cambiar de contexto refresca negocio, sucursal y permisos', () async {
      final controller = AuthController(_Gateway());
      await controller.restoreSession();

      final success = await controller.selectContext(
        businessId: 'business-2',
        branchId: 'branch-2b',
      );

      expect(success, isTrue);
      expect(controller.businessName, 'Negocio B');
      expect(controller.branchName, 'Sucursal 2B');
      expect(controller.activeBusiness?.id, 'business-2');
      expect(controller.activeBranch?.id, 'branch-2b');
      expect(controller.permissions, {'sales.create'});
      expect(controller.can('sales.create'), isTrue);
    });

    test('el modo demo permite todas las acciones', () async {
      final controller = AuthController(_Gateway());
      await controller.restoreSession();
      controller.enterDemoMode();

      expect(controller.isDemo, isTrue);
      expect(controller.can('cualquier.accion'), isTrue);
    });

    test('lista las sucursales reales del negocio', () async {
      final controller = AuthController(_Gateway());
      await controller.restoreSession();

      final branches = await controller.branchesForBusiness('business-2');

      expect(branches.map((branch) => branch.name), [
        'Sucursal 2A',
        'Sucursal 2B',
      ]);
    });

    test('invoca onSessionCleared una sola vez al cerrar sesión', () async {
      final controller = AuthController(_Gateway());
      await controller.restoreSession();
      var calls = 0;
      controller.onSessionCleared = () async => calls++;

      await controller.logout();
      expect(calls, 1);
      expect(controller.isAuthenticated, isFalse);

      // Un segundo logout ya no tiene sesión que cerrar.
      await controller.logout();
      expect(calls, 1);
    });

    test('invoca onSessionCleared una sola vez al recibir 401', () async {
      final controller = AuthController(_Gateway());
      await controller.restoreSession();
      var calls = 0;
      final cleared = Completer<void>();
      controller.onSessionCleared = () async {
        calls++;
        if (!cleared.isCompleted) cleared.complete();
      };

      controller.handleUnauthorized();
      await cleared.future;
      // Un segundo 401 del mismo evento no debe repetir la limpieza.
      controller.handleUnauthorized();
      await Future<void>.delayed(Duration.zero);

      expect(calls, 1);
      expect(controller.isAuthenticated, isFalse);
      expect(controller.errorMessage, contains('expiró'));
    });
  });
}
