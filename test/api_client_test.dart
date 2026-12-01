import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:posly/core/api/api_client.dart';

void main() {
  group('ApiClient', () {
    test('arma la URL /api/v1 y envía las cabeceras de contexto', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'data': {'ok': true},
            'meta': {'trace_id': '01J-TEST'},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final api = ApiClient(client: client, baseUrl: 'https://posly.test/');
      api.context.businessId = 'business-1';
      api.context.branchId = 'branch-1';
      api.context.deviceKey = 'device-key';

      final result = await api.request(
        'GET',
        '/products?search=a',
        token: 'token-1',
      );

      expect(
        captured.url.toString(),
        'https://posly.test/api/v1/products?search=a',
      );
      expect(captured.headers['Authorization'], 'Bearer token-1');
      expect(captured.headers['X-Business-Id'], 'business-1');
      expect(captured.headers['X-Branch-Id'], 'branch-1');
      expect(captured.headers['X-Device-Key'], 'device-key');
      expect(result.data, {'ok': true});
      expect(result.meta?['trace_id'], '01J-TEST');
    });

    test('no duplica /api/v1 si la URL base ya lo incluye', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response('{}', 200);
      });

      final api = ApiClient(
        client: client,
        baseUrl: 'https://posly.test/api/v1',
      );

      await api.getJson('auth/me', token: 't');

      expect(captured.url.toString(), 'https://posly.test/api/v1/auth/me');
    });

    test('genera X-Idempotency-Key en escrituras y desenvuelve data', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'data': {'sale_id': 'sale-1'},
          }),
          201,
        );
      });

      final api = ApiClient(client: client, baseUrl: 'https://posly.test');
      final data = await api.postJson(
        'sales',
        body: {'total': '10.00'},
        token: 't',
      );

      expect(captured.method, 'POST');
      expect(captured.headers['X-Idempotency-Key'], isNotEmpty);
      expect(captured.headers['Content-Type'], contains('application/json'));
      expect(data, {'sale_id': 'sale-1'});
    });

    test('respeta una clave de idempotencia explícita', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response('{"data":{}}', 200);
      });

      final api = ApiClient(client: client, baseUrl: 'https://posly.test');
      await api.patchJson(
        'products/1',
        body: {'name': 'Nuevo'},
        token: 't',
        idempotencyKey: 'fixed-key',
      );

      expect(captured.method, 'PATCH');
      expect(captured.headers['X-Idempotency-Key'], 'fixed-key');
    });

    test('contextOverride no modifica el contexto global', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response('{"data":[]}', 200);
      });

      final api = ApiClient(client: client, baseUrl: 'https://posly.test');
      api.context.businessId = 'business-1';
      api.context.branchId = 'branch-1';

      final scoped = ApiContext()..businessId = 'business-2';
      await api.request('GET', 'branches', token: 't', contextOverride: scoped);

      expect(captured.headers['X-Business-Id'], 'business-2');
      expect(captured.headers['X-Branch-Id'], isNull);
      expect(api.context.businessId, 'business-1');
      expect(api.context.branchId, 'branch-1');
    });

    test('convierte errors[] en ApiException con código y campo', () async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'errors': [
              {
                'code': 'E-VTA-004',
                'message': 'No hay existencia suficiente.',
                'field': 'items[2].quantity',
                'details': {'available': '7'},
                'retryable': false,
              },
            ],
            'meta': {'trace_id': '01J-ERR'},
          }),
          409,
        );
      });

      final api = ApiClient(client: client, baseUrl: 'https://posly.test');

      await expectLater(
        api.postJson('sales', body: {}, token: 't'),
        throwsA(
          isA<ApiException>()
              .having((error) => error.code, 'code', 'E-VTA-004')
              .having((error) => error.field, 'field', 'items[2].quantity')
              .having((error) => error.statusCode, 'statusCode', 409)
              .having((error) => error.traceId, 'traceId', '01J-ERR')
              .having((error) => error.details?['available'], 'available', '7'),
        ),
      );
    });

    test('avisa del 401 en peticiones autenticadas', () async {
      var notified = 0;
      final client = MockClient((_) async => http.Response('', 401));

      final api = ApiClient(
        client: client,
        baseUrl: 'https://posly.test',
        onUnauthorized: () => notified++,
      );

      await expectLater(
        api.getJson('sales', token: 'expired'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.isUnauthorized,
            'isUnauthorized',
            isTrue,
          ),
        ),
      );
      expect(notified, 1);
    });

    test('no avisa del 401 del login (petición no autenticada)', () async {
      var notified = 0;
      final client = MockClient((_) async => http.Response('', 401));

      final api = ApiClient(
        client: client,
        baseUrl: 'https://posly.test',
        onUnauthorized: () => notified++,
      );

      await expectLater(
        api.request('POST', 'auth/login', auth: false, body: {}),
        throwsA(isA<ApiException>()),
      );
      expect(notified, 0);
    });

    test('DELETE 204 devuelve null', () async {
      final client = MockClient((_) async => http.Response('', 204));
      final api = ApiClient(client: client, baseUrl: 'https://posly.test');

      final data = await api.deleteJson('products/1', token: 't');

      expect(data, isNull);
    });

    test('uploadFile envía multipart y devuelve data', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'data': {'photo_path': 'waste/foto.jpg'},
          }),
          201,
        );
      });

      final api = ApiClient(client: client, baseUrl: 'https://posly.test');
      api.context.businessId = 'business-1';
      final result = await api.uploadFile(
        'inventory/waste/photo',
        bytes: const [1, 2, 3],
        filename: 'foto.jpg',
        token: 'token-1',
      );

      expect(captured.method, 'POST');
      expect(
        captured.url.toString(),
        'https://posly.test/api/v1/inventory/waste/photo',
      );
      expect(captured.headers['content-type'], contains('multipart/form-data'));
      expect(captured.headers['X-Business-Id'], 'business-1');
      expect(result.data, {'photo_path': 'waste/foto.jpg'});
    });

    test('exige API_BASE_URL cuando no está configurada', () async {
      final api = ApiClient(
        client: MockClient((_) async => http.Response('', 200)),
        baseUrl: '',
      );

      await expectLater(
        api.getJson('products'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.message,
            'message',
            contains('API_BASE_URL'),
          ),
        ),
      );
    });

    test('en release exige HTTPS', () async {
      final api = ApiClient(
        client: MockClient((_) async => http.Response('', 200)),
        baseUrl: 'http://posly.test',
        requireHttps: true,
      );

      await expectLater(
        api.getJson('products'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.message,
            'message',
            contains('HTTPS'),
          ),
        ),
      );
    });
  });
}
