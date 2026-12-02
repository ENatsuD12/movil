import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:posly/features/offline/offline_models.dart';
import 'package:posly/features/offline/offline_store.dart';

void main() {
  test('guarda cola, asignación, dispositivo y caché cifrados', () async {
    final temp = await Directory.systemTemp.createTemp('posly_offline_test');
    addTearDown(() async {
      await Hive.close();
      if (await temp.exists()) {
        await temp.delete(recursive: true);
      }
    });

    await OfflineStore.initialize(
      path: temp.path,
      encryptionKey: Uint8List(32),
    );

    final operation = OfflineOperation(
      id: 'op-1',
      type: 'sale.create',
      payload: const {
        'items': [
          {'product_id': 'p1', 'quantity': '2'},
        ],
      },
      createdAt: DateTime(2026, 11, 30),
    );
    await OfflineStore.saveOperation(operation);

    final allocation = OfflineAllocation(
      id: 'a1',
      validUntil: DateTime(2026, 12, 1),
      items: const [
        AllocationItem(productId: 'p1', name: 'Leche', allocated: 10),
      ],
    );
    await OfflineStore.saveAllocation(allocation);
    await OfflineStore.saveDevice(const DeviceInfo(id: 'd1', name: 'Tablet'));
    await OfflineStore.setCache('products', {
      'items': [1, 2, 3],
    });

    expect(OfflineStore.operations().single.id, 'op-1');
    expect(OfflineStore.pendingOperations(), hasLength(1));
    expect(OfflineStore.allocation()?.id, 'a1');
    expect(OfflineStore.allocation()?.items.single.available, 10);
    expect(OfflineStore.device()?.name, 'Tablet');
    expect(OfflineStore.getCache('products')['items'], [1, 2, 3]);

    await OfflineStore.deleteOperation('op-1');
    expect(OfflineStore.operations(), isEmpty);
  });

  test('clearAll borra cola, metadatos y caché y deja las cajas usables',
      () async {
    final temp = await Directory.systemTemp.createTemp('posly_offline_clear');
    addTearDown(() async {
      await Hive.close();
      if (await temp.exists()) {
        await temp.delete(recursive: true);
      }
    });

    await OfflineStore.initialize(
      path: temp.path,
      encryptionKey: Uint8List(32),
    );

    await OfflineStore.saveOperation(
      OfflineOperation(
        id: 'op-1',
        type: 'sale.create',
        payload: const {'total': 10},
        createdAt: DateTime(2026, 11, 30),
      ),
    );
    await OfflineStore.saveAllocation(
      OfflineAllocation(
        id: 'a1',
        validUntil: DateTime(2026, 12, 1),
        items: const [
          AllocationItem(productId: 'p1', name: 'Leche', allocated: 10),
        ],
      ),
    );
    await OfflineStore.saveDevice(const DeviceInfo(id: 'd1', name: 'Tablet'));
    await OfflineStore.setCache('products', {
      'items': [1, 2, 3],
    });

    await OfflineStore.clearAll();

    expect(OfflineStore.operations(), isEmpty);
    expect(OfflineStore.allocation(), isNull);
    expect(OfflineStore.device(), isNull);
    expect(OfflineStore.getCache('products'), isNull);

    // Las cajas siguen abiertas y operativas tras la limpieza.
    await OfflineStore.setCache('after', 'ok');
    expect(OfflineStore.getCache('after'), 'ok');
  });
}
