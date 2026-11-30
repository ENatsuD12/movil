import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/orders/orders_repository.dart';

OrdersRepository _repository(MockClient client) {
  final api = ApiClient(client: client, baseUrl: 'https://posly.test');
  api.context.businessId = 'business-1';
  api.context.branchId = 'branch-1';
  return OrdersRepository(api: api, token: 'token-1');
}

void main() {
  group('OrdersRepository', () {
    test('lista pedidos y filtra por estado', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'data': [
              {
                'id': 'o1',
                'order_number': 'PED-001',
                'status': 'pending_approval',
                'total': '245.00',
              },
            ],
          }),
          200,
        );
      });

      final orders = await _repository(client)
          .fetchOrders(status: 'pending_approval');

      expect(
        captured.url.toString(),
        'https://posly.test/api/v1/online-orders?per_page=100&status=pending_approval',
      );
      expect(orders.single.number, 'PED-001');
    });

    test('aprobar, preparar y listo usan POST', () async {
      final calls = <String>[];
      final client = MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        return http.Response('{"data":{}}', 200);
      });

      final repository = _repository(client);
      await repository.approve('o1');
      await repository.prepare('o1');
      await repository.ready('o1');

      expect(calls, [
        'POST /api/v1/online-orders/o1/approve',
        'POST /api/v1/online-orders/o1/prepare',
        'POST /api/v1/online-orders/o1/ready',
      ]);
    });

    test('entregar envía método y efectivo recibido', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'data': {
              'order_id': 'o1',
              'order_number': 'PED-001',
              'status': 'delivered',
              'sale': {
                'sale_id': 's1',
                'sale_number': 'V-001',
                'total': '245.00',
              },
            },
          }),
          200,
        );
      });

      final result = await _repository(client)
          .deliver('o1', paymentMethodId: 'method-1', receivedAmount: 300);

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(
        captured.url.toString(),
        'https://posly.test/api/v1/online-orders/o1/deliver',
      );
      expect(body['payment_method_id'], 'method-1');
      expect(body['received_amount'], '300.00');
      expect(result.saleNumber, 'V-001');
    });

    test('registrar pago envía monto y referencia', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response('{"data":{}}', 201);
      });

      await _repository(client).recordPayment(
        'o1',
        amount: '150.00',
        paymentMethodId: 'method-1',
        reference: 'REF-1',
      );

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(
        captured.url.toString(),
        'https://posly.test/api/v1/online-orders/o1/payments',
      );
      expect(body['amount'], '150.00');
      expect(body['payment_method_id'], 'method-1');
      expect(body['external_reference'], 'REF-1');
    });

    test('conciliación envía only_review', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'data': [
              {
                'id': 'o1',
                'order_number': 'PED-001',
                'status': 'delivered',
                'order_total': '200.00',
                'paid_total': '150.00',
                'difference': '-50.00',
                'needs_review': true,
              },
            ],
          }),
          200,
        );
      });

      final rows = await _repository(client)
          .fetchReconciliation(onlyReview: true);

      expect(captured.url.queryParameters['only_review'], 'true');
      expect(rows.single.needsReview, isTrue);
    });
  });
}
