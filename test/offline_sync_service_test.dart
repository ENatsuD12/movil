import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/offline/offline_store.dart';
import 'package:posly/features/offline/offline_sync_service.dart';

void main() {
  test(
    'registra dispositivo, encola venta y sincroniza al reconectar',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final temp = await Directory.systemTemp.createTemp('posly_sync_test');
      addTearDown(() async {
        await Hive.close();
        if (await temp.exists()) await temp.delete(recursive: true);
      });
      await OfflineStore.initialize(
        path: temp.path,
        encryptionKey: Uint8List(32),
      );

      final calls = <String>[];
      final client = MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        if (request.url.path.endsWith('/devices')) {
          return http.Response(
            jsonEncode({
              'data': {
                'device': {
                  'id': 'device-1',
                  'device_name': 'Tablet',
                  'platform': 'test',
                },
                'device_key': 'device-key-1',
              },
            }),
            201,
          );
        }
        if (request.url.path.endsWith('/sync/operations')) {
          return http.Response(
            jsonEncode({
              'data': {
                'operation': {'id': 'server-op-1', 'status': 'processed'},
                'conflict': null,
                'idempotent': false,
              },
            }),
            200,
          );
        }
        return http.Response('{}', 200);
      });

      final api = ApiClient(client: client, baseUrl: 'https://posly.test');
      api.context.businessId = 'business-1';
      api.context.branchId = 'branch-1';
      final service = OfflineSyncService(
        api: api,
        tokenProvider: () => 'token-1',
        branchIdProvider: () => 'branch-1',
      );

      final device = await service.ensureDevice();
      expect(device?.id, 'device-1');
      expect(api.context.deviceKey, 'device-key-1');

      final operation = await service.queueSale(
        items: [
          {'product_id': 'p1', 'quantity': '2'},
        ],
        paymentMethodId: 'method-1',
        receivedAmount: 100,
      );
      expect(operation, isNotNull);
      expect(OfflineStore.pendingOperations(), hasLength(1));
      expect(service.pendingCount.value, 1);

      await service.flush();

      expect(OfflineStore.pendingOperations(), isEmpty);
      expect(service.pendingCount.value, 0);
      expect(calls, ['POST /api/v1/devices', 'POST /api/v1/sync/operations']);
    },
  );
}
