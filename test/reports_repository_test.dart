import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/reports/reports_repository.dart';

ReportsRepository _repository(MockClient client) {
  final api = ApiClient(client: client, baseUrl: 'https://posly.test');
  api.context.businessId = 'business-1';
  api.context.branchId = 'branch-1';
  return ReportsRepository(api: api, token: 'token-1');
}

void main() {
  group('ReportsRepository', () {
    test('resumen envía el rango de fechas', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'data': {
              'period': {'from': '2026-11-01', 'to': '2026-11-30'},
              'sales': {'count': 1, 'total': '100.00'},
            },
          }),
          200,
        );
      });

      final summary = await _repository(client)
          .fetchSummary(DateTime(2026, 11, 1), DateTime(2026, 11, 30));

      expect(
        captured.url.toString(),
        'https://posly.test/api/v1/reports/summary?'
        'from=2026-11-01&to=2026-11-30',
      );
      expect(summary.salesCount, 1);
      expect(summary.total, 100);
    });

    test('productos usa el límite y devuelve filas', () async {
      final client = MockClient((request) async {
        expect(request.url.queryParameters['from'], '2026-11-01');
        expect(request.url.queryParameters['to'], '2026-11-30');
        expect(request.url.queryParameters['limit'], '50');
        return http.Response(
          jsonEncode({
            'data': [
              {
                'product_id': 'p1',
                'product_name': 'Refresco',
                'units': '2',
                'revenue': '20.00',
                'margin': '5.00',
              },
            ],
          }),
          200,
        );
      });

      final rows = await _repository(client)
          .fetchProducts(DateTime(2026, 11, 1), DateTime(2026, 11, 30));

      expect(rows.single.productName, 'Refresco');
    });

    test('notificaciones y marcar leída usan las rutas correctas', () async {
      final calls = <String>[];
      final client = MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        if (request.url.path.endsWith('/notifications')) {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 'n1',
                  'notification_type': 'stock_low',
                  'title': 'Baja',
                  'message': 'Producto bajo',
                  'severity': 'warning',
                },
              ],
            }),
            200,
          );
        }
        return http.Response('{"data":{}}', 200);
      });

      final repository = _repository(client);
      final items = await repository.fetchNotifications(unreadOnly: true);
      await repository.markNotificationRead('n1');
      await repository.markAllNotificationsRead();

      expect(items.single.title, 'Baja');
      expect(calls, [
        'GET /api/v1/notifications',
        'PATCH /api/v1/notifications/n1/read',
        'PATCH /api/v1/notifications/read-all',
      ]);
    });
  });
}
