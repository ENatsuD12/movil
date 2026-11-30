import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/inventory/inventory_repository.dart';

InventoryRepository _repository(MockClient client) {
  final api = ApiClient(client: client, baseUrl: 'https://posly.test');
  api.context.businessId = 'business-1';
  api.context.branchId = 'branch-1';
  return InventoryRepository(api: api, token: 'token-1');
}

void main() {
  group('InventoryRepository', () {
    test('ajuste envía dirección, cantidad y motivo', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response('{"data":{}}', 201);
      });

      await _repository(client).adjust(
        productId: 'p1',
        direction: 'out',
        quantity: '2',
        reason: 'Producto dañado',
        unitCost: '10.50',
      );

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(
        captured.url.toString(),
        'https://posly.test/api/v1/inventory/adjustments',
      );
      expect(body['product_id'], 'p1');
      expect(body['direction'], 'out');
      expect(body['quantity'], '2');
      expect(body['unit_cost'], '10.50');
    });

    test('merma envía evidencia y motivo', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response('{"data":{}}', 201);
      });

      await _repository(client).waste(
        productId: 'p1',
        quantity: '1',
        reasonCode: 'damaged',
        description: 'Botella rota',
        photoPath: 'waste/foto.jpg',
      );

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(
        captured.url.toString(),
        'https://posly.test/api/v1/inventory/waste',
      );
      expect(body['reason_code'], 'damaged');
      expect(body['photo_path'], 'waste/foto.jpg');
    });

    test('sube la foto de la merma y devuelve la ruta', () async {
      final client = MockClient((request) async {
        expect(
          request.url.toString(),
          'https://posly.test/api/v1/inventory/waste/photo',
        );
        return http.Response(
          jsonEncode({
            'data': {'photo_path': 'waste/foto.jpg'},
          }),
          201,
        );
      });

      final path = await _repository(client)
          .uploadWastePhoto(bytes: const [1, 2, 3], filename: 'foto.jpg');

      expect(path, 'waste/foto.jpg');
    });

    test('crear conteo envía líneas contadas', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response('{"data":{}}', 201);
      });

      await _repository(client).createCount(
        items: [
          {'product_id': 'p1', 'counted_quantity': '4'},
        ],
        notes: 'Conteo semanal',
      );

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(
        captured.url.toString(),
        'https://posly.test/api/v1/inventory/counts',
      );
      expect((body['items'] as List).first['counted_quantity'], '4');
      expect(body['notes'], 'Conteo semanal');
    });

    test('corrige una línea de conteo con PATCH y motivo', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response('{"data":{}}', 200);
      });

      await _repository(client).updateCountLine(
        countId: 'count-1',
        lineId: 'line-1',
        countedQuantity: '3',
        reason: 'Merma no registrada',
      );

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(captured.method, 'PATCH');
      expect(
        captured.url.toString(),
        'https://posly.test/api/v1/inventory/counts/count-1/lines/line-1',
      );
      expect(body['counted_quantity'], '3');
      expect(body['reason'], 'Merma no registrada');
    });

    test('crear transferencia envía destino y líneas', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response('{"data":{}}', 201);
      });

      await _repository(client).createTransfer(
        toBranchId: 'branch-2',
        items: [
          {'product_id': 'p1', 'quantity': '5'},
        ],
      );

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(
        captured.url.toString(),
        'https://posly.test/api/v1/inventory/transfers',
      );
      expect(body['to_branch_id'], 'branch-2');
      expect((body['items'] as List).first['quantity'], '5');
    });

    test('aprobar conteo y enviar/recibir transferencia usan POST', () async {
      final calls = <String>[];
      final client = MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        return http.Response('{"data":{}}', 200);
      });

      final repository = _repository(client);
      await repository.approveCount('count-1');
      await repository.sendTransfer('transfer-1');
      await repository.receiveTransfer('transfer-1');

      expect(calls, [
        'POST /api/v1/inventory/counts/count-1/approve',
        'POST /api/v1/inventory/transfers/transfer-1/send',
        'POST /api/v1/inventory/transfers/transfer-1/receive',
      ]);
    });
  });
}
