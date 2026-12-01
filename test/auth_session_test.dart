import 'package:flutter_test/flutter_test.dart';
import 'package:posly/core/auth/auth_session.dart';

void main() {
  group('AuthResult', () {
    test('interpreta la respuesta de /auth/login con membresías', () {
      final result = AuthResult.fromJson({
        'token': 'token-1',
        'token_type': 'Bearer',
        'user': {'id': 'user-1', 'name': 'Ana', 'email': 'ana@posly.test'},
        'memberships': [
          {
            'membership_id': 'membership-1',
            'membership_type': 'owner',
            'business': {
              'id': 'business-1',
              'trade_name': 'Posly Demo',
              'currency': 'MXN',
              'timezone': 'America/Mexico_City',
            },
            'branches': [
              {'id': 'branch-1', 'code': 'CENTRO', 'name': 'Sucursal Centro'},
            ],
          },
        ],
        'permissions': ['sales.create', 'inventory.view'],
      });

      expect(result.token, 'token-1');
      expect(result.user?.name, 'Ana');
      expect(result.activeBusiness?.tradeName, 'Posly Demo');
      expect(result.activeBranch?.name, 'Sucursal Centro');
      expect(result.permissions, contains('sales.create'));
    });

    test('usa la primera membresía y sucursal como contexto por defecto', () {
      final result = AuthResult.fromJson({
        'token': 'token-1',
        'memberships': [
          {
            'membership_id': 'm1',
            'business': {'id': 'b1', 'trade_name': 'Uno'},
            'branches': [
              {'id': 'b1-s1', 'name': 'Sucursal 1'},
              {'id': 'b1-s2', 'name': 'Sucursal 2'},
            ],
          },
          {
            'membership_id': 'm2',
            'business': {'id': 'b2', 'trade_name': 'Dos'},
            'branches': [],
          },
        ],
      });

      expect(result.activeBusiness?.id, 'b1');
      expect(result.activeBranch?.id, 'b1-s1');
    });

    test('serializa y restaura la sesión cacheada', () {
      const original = AuthResult(
        token: 't',
        name: 'Ana',
        permissions: {'sales.create'},
        activeBusinessId: 'b1',
        activeBranchId: 's1',
      );

      final restored = AuthResult.fromJson(original.toJson());

      expect(restored.token, 't');
      expect(restored.name, 'Ana');
      expect(restored.permissions, {'sales.create'});
      expect(restored.activeBusinessId, 'b1');
      expect(restored.activeBranchId, 's1');
    });
  });
}
