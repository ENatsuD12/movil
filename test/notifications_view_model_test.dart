import 'package:flutter_test/flutter_test.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/reports/viewmodels/notifications_view_model.dart';

void main() {
  group('NotificationsViewModel', () {
    test('carga notificaciones demo y cuenta las no leídas', () async {
      final vm = NotificationsViewModel(
        api: ApiClient(),
        token: null,
        isDemo: true,
      );

      await vm.load();

      expect(vm.loading, isFalse);
      expect(vm.error, isNull);
      expect(vm.items, hasLength(2));
      expect(vm.unreadCount, 2);
      expect(vm.unreadOnly, isFalse);

      vm.dispose();
    });

    test('marcar una notificación como leída actualiza el estado', () async {
      final vm = NotificationsViewModel(
        api: ApiClient(),
        token: null,
        isDemo: true,
      );

      await vm.load();
      final first = vm.items.first;
      final ok = await vm.markRead(first);

      expect(ok, isTrue);
      expect(vm.unreadCount, 1);
      expect(vm.items.first.isUnread, isFalse);
      expect(vm.items.last.isUnread, isTrue);

      // Volver a marcarla es un no-op exitoso.
      expect(await vm.markRead(vm.items.first), isTrue);

      vm.dispose();
    });

    test('marcar todas como leídas deja la bandeja sin pendientes', () async {
      final vm = NotificationsViewModel(
        api: ApiClient(),
        token: null,
        isDemo: true,
      );

      await vm.load();
      final ok = await vm.markAllRead();

      expect(ok, isTrue);
      expect(vm.unreadCount, 0);
      expect(vm.items.every((item) => !item.isUnread), isTrue);

      vm.dispose();
    });

    test('alterna el filtro de solo no leídas', () async {
      final vm = NotificationsViewModel(
        api: ApiClient(),
        token: null,
        isDemo: true,
      );

      await vm.setUnreadOnly(true);

      expect(vm.unreadOnly, isTrue);
      expect(vm.items, hasLength(2));

      await vm.setUnreadOnly(false);
      expect(vm.unreadOnly, isFalse);

      vm.dispose();
    });

    test(
      'reporta el error de carga cuando la API no está configurada',
      () async {
        final vm = NotificationsViewModel(
          api: ApiClient(),
          token: null,
          isDemo: false,
        );

        await vm.load();

        expect(vm.loading, isFalse);
        expect(vm.error, isNotNull);
        expect(vm.items, isEmpty);

        vm.dispose();
      },
    );
  });
}
