import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/purchasing/purchasing_models.dart';
import 'package:posly/features/purchasing/purchasing_repository.dart';

PurchasingRepository _repository(MockClient client) {
  final api = ApiClient(client: client, baseUrl: 'https://posly.test');
  api.context.businessId = 'business-1';
  api.context.branchId = 'branch-1';
  return PurchasingRepository(api: api, token: 'token-1');
}

void main() {
  group('PurchasingRepository', () {
    test('crear proveedor envía el borrador', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'data': {'id': 's1', 'trade_name': 'Distribuidora'},
          }),
          201,
        );
      });

      final supplier = await _repository(client).createSupplier(
        const SupplierDraft(tradeName: 'Distribuidora', creditDays: 15),
      );

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(captured.url.toString(), 'https://posly.test/api/v1/suppliers');
      expect(body['trade_name'], 'Distribuidora');
      expect(body['default_credit_days'], 15);
      expect(supplier.id, 's1');
    });

    test('crear visita y agregar producto', () async {
      final calls = <String>[];
      late http.Request last;
      final client = MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        last = request;
        return http.Response('{"data":{}}', 201);
      });

      final repository = _repository(client);
      await repository.createVisit(
        supplierId: 's1',
        scheduledFor: DateTime(2026, 11, 30),
        notes: 'Reposición',
      );
      await repository.addVisitItem(
        visitId: 'v1',
        productId: 'p1',
        offered: 10,
        purchased: 8,
        pending: 2,
        offeredPrice: 22.5,
        status: 'purchased',
      );

      expect(calls, [
        'POST /api/v1/supplier-visits',
        'POST /api/v1/supplier-visits/v1/items',
      ]);
      final body = jsonDecode(last.body) as Map<String, dynamic>;
      expect(body['product_id'], 'p1');
      expect(body['offered_quantity'], '10.0');
      expect(body['offered_unit_price'], '22.50');
      expect(body['status'], 'purchased');
    });

    test('crear oferta y aprobarla usa las rutas correctas', () async {
      final calls = <String>[];
      final client = MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        return http.Response('{"data":{}}', 200);
      });

      final repository = _repository(client);
      await repository.createOffer(
        supplierId: 's1',
        productId: 'p1',
        price: '22.50',
        factor: '12',
      );
      await repository.approveOffer('price-1');

      expect(calls, [
        'POST /api/v1/supplier-offers',
        'POST /api/v1/supplier-offers/price-1/approve',
      ]);
    });

    test('crear compra envía líneas, condición y método', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'data': {
              'purchase_id': 'p1',
              'purchase_number': 'C-001',
              'payment_condition': 'cash',
              'payment_status': 'paid',
              'total': '200.00',
            },
          }),
          201,
        );
      });

      final result = await _repository(client).createPurchase(
        supplierId: 's1',
        items: [
          {
            'product_id': 'prod-1',
            'quantity': '2',
            'unit_cost': '100.00',
            'base_units_per_purchase_unit': '12',
          },
        ],
        condition: 'cash',
        paymentMethodId: 'method-1',
        invoiceReference: 'FAC-1',
      );

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(captured.url.toString(), 'https://posly.test/api/v1/purchases');
      expect(body['payment_condition'], 'cash');
      expect(body['payment_method_id'], 'method-1');
      expect(
        (body['items'] as List).first['base_units_per_purchase_unit'],
        '12',
      );
      expect(result.number, 'C-001');
      expect(result.total, 200);
    });

    test('pagar compra usa POST y método', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response('{"data":{}}', 200);
      });

      await _repository(client).payPurchase(
        purchaseId: 'p1',
        paymentMethodId: 'method-1',
        reference: 'REF',
      );

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(
        captured.url.toString(),
        'https://posly.test/api/v1/purchases/p1/pay',
      );
      expect(body['payment_method_id'], 'method-1');
      expect(body['reference'], 'REF');
    });

    test('generar recomendaciones envía parámetros', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'data': {
              'run_id': 'r1',
              'purchase_list_id': 'l1',
              'list_number': 'LC-001',
              'analysis_days': 30,
              'coverage_days': 7,
              'available_cash': '1000.00',
              'items': [
                {'product_id': 'p1'},
              ],
            },
          }),
          201,
        );
      });

      final result = await _repository(client).generateRecommendations(
        analysisDays: 30,
        coverageDays: 7,
        targetDate: DateTime(2026, 12, 1),
      );

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(body['analysis_days'], 30);
      expect(body['coverage_days'], 7);
      expect(body['target_purchase_date'], '2026-12-01');
      expect(result.itemsCount, 1);
    });

    test('decidir ítem de lista usa PATCH', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response('{"data":{}}', 200);
      });

      await _repository(client).decideListItem(
        listId: 'l1',
        itemId: 'i1',
        status: 'accepted',
        plannedQuantity: 6,
        reason: 'Se compra el viernes',
      );

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(captured.method, 'PATCH');
      expect(
        captured.url.toString(),
        'https://posly.test/api/v1/purchase-lists/l1/items/i1',
      );
      expect(body['status'], 'accepted');
      expect(body['planned_quantity'], '6.0');
      expect(body['reason'], 'Se compra el viernes');
    });
  });
}
