import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/commerce/commerce_models.dart';
import 'package:posly/features/commerce/commerce_repository.dart';

CommerceRepository _repository(MockClient client, {String token = 'token-1'}) {
  final api = ApiClient(client: client, baseUrl: 'https://posly.test');
  api.context.businessId = 'business-1';
  api.context.branchId = 'branch-1';
  return CommerceRepository(api: api, token: token);
}

void main() {
  group('CommerceRepository', () {
    test('crear venta envía items, método e idempotencia', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'data': {
              'sale_id': 'sale-1',
              'sale_number': 'V-20261129-ABC',
              'total': '232.00',
              'paid_amount': '232.00',
              'credit_amount': '0.00',
              'received_amount': '232.00',
              'change_amount': '0.00',
              'warnings': <String>[],
            },
          }),
          201,
        );
      });

      final repository = _repository(client);
      final result = await repository.createSale(
        lines: [
          SaleCartLine(
            product: const ProductOption(
              id: 'product-1',
              name: 'Refresco',
              price: 100,
              taxRate: 0.16,
            ),
            quantity: 2,
          ),
        ],
        paymentMethodId: 'method-1',
        idempotencyKey: 'key-1',
        customerId: 'customer-1',
      );

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(captured.url.toString(), 'https://posly.test/api/v1/sales');
      expect(captured.headers['X-Idempotency-Key'], 'key-1');
      expect(captured.headers['X-Branch-Id'], 'branch-1');
      expect(body['payment_method_id'], 'method-1');
      expect(body['customer_id'], 'customer-1');
      expect(body.containsKey('received_amount'), isFalse);
      expect((body['items'] as List).first, {
        'product_id': 'product-1',
        'quantity': '2.0',
      });
      expect(result.saleNumber, 'V-20261129-ABC');
      expect(result.total, 232);
    });

    test('envía received_amount cuando el cajero captura efectivo', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'data': {
              'sale_id': 'sale-1',
              'sale_number': 'V-1',
              'total': '116.00',
              'paid_amount': '116.00',
              'credit_amount': '0',
              'received_amount': '120.00',
              'change_amount': '4.00',
              'warnings': <String>[],
            },
          }),
          201,
        );
      });

      final repository = _repository(client);
      await repository.createSale(
        lines: [
          SaleCartLine(
            product: const ProductOption(id: 'p', name: 'P', price: 100),
          ),
        ],
        paymentMethodId: 'm',
        idempotencyKey: 'k',
        receivedAmount: 120,
      );

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(body['received_amount'], '120.00');
    });

    test('consulta la sesión de caja y la interpreta', () async {
      final client = MockClient((request) async {
        expect(
          request.url.toString(),
          'https://posly.test/api/v1/cash/sessions/current',
        );
        return http.Response(
          jsonEncode({
            'data': {
              'session': {
                'id': 'session-1',
                'shift_id': 'shift-1',
                'opening_amount': '100.00',
                'opened_at': '2026-11-29T10:00:00-06:00',
              },
              'shift': {
                'cash_register': {'name': 'Caja principal'},
              },
              'expected_amount': '250.00',
            },
          }),
          200,
        );
      });

      final session = await _repository(client).fetchCashSession();

      expect(session.isOpen, isTrue);
      expect(session.sessionId, 'session-1');
      expect(session.registerName, 'Caja principal');
      expect(session.expectedAmount, 250);
    });

    test('abono a cliente envía monto y método', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'data': {
              'amount': '50.00',
              'balance_before': '320.00',
              'balance_after': '270.00',
            },
          }),
          201,
        );
      });

      final result = await _repository(client).payCustomer(
        customerId: 'customer-1',
        amount: '50.00',
        paymentMethodId: 'method-1',
        reference: 'REF-1',
      );

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(
        captured.url.toString(),
        contains('/customers/customer-1/payments'),
      );
      expect(body['amount'], '50.00');
      expect(body['payment_method_id'], 'method-1');
      expect(body['reference'], 'REF-1');
      expect(result.balanceAfter, 270);
    });

    test('consulta el comprobante de una venta', () async {
      final client = MockClient((request) async {
        expect(
          request.url.toString(),
          'https://posly.test/api/v1/sales/sale-1/receipt',
        );
        return http.Response(
          jsonEncode({
            'data': {
              'reprint': false,
              'receipt': {
                'sale_number': 'V-1',
                'totals': {'total': '42.92'},
                'items': [
                  {'name': 'Refresco', 'quantity': '2', 'total': '42.92'},
                ],
              },
            },
          }),
          200,
        );
      });

      final receipt = await _repository(client).fetchReceipt('sale-1');

      expect(receipt.reprint, isFalse);
      expect(receipt.saleNumber, 'V-1');
      expect(receipt.total, 42.92);
    });
  });
}
