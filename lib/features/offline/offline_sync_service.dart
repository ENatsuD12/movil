import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

import '../../core/api/api_client.dart';
import '../commerce/commerce_models.dart';
import 'offline_models.dart';
import 'offline_store.dart';

class OfflineSyncService {
  OfflineSyncService({
    required this.api,
    required this.tokenProvider,
    required this.branchIdProvider,
    this.deviceName = 'PoSly Móvil',
  });

  final ApiClient api;
  final String? Function() tokenProvider;
  final String? Function() branchIdProvider;
  final String deviceName;

  static const _deviceKeyName = 'posly_device_key';
  static const _storage = FlutterSecureStorage();
  static const _uuid = Uuid();

  final ValueNotifier<bool> online = ValueNotifier(true);
  final ValueNotifier<int> pendingCount = ValueNotifier(0);
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _flushing = false;

  String? get _token => tokenProvider();

  Future<void> initialize() async {
    final connectivity = Connectivity();
    try {
      final results = await connectivity.checkConnectivity();
      online.value = results.any((result) => result != ConnectivityResult.none);
    } catch (_) {
      online.value = true;
    }

    _subscription = connectivity.onConnectivityChanged.listen((results) {
      final connected = results.any(
        (result) => result != ConnectivityResult.none,
      );
      online.value = connected;
      if (connected) {
        unawaited(_onReconnected());
      }
    });

    await refreshCounts();
  }

  Future<void> _onReconnected() async {
    await ensureDevice();
    await flush();
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
  }

  Future<void> refreshCounts() async {
    pendingCount.value = OfflineStore.pendingOperations().length;
  }

  Future<DeviceInfo?> ensureDevice() async {
    if (_token == null) return null;
    final stored = OfflineStore.device();
    final key = await _storage.read(key: _deviceKeyName);
    if (stored != null && key != null && key.isNotEmpty) {
      api.context.deviceKey = key;
      return stored;
    }

    final branchId = branchIdProvider();
    if (branchId == null) return null;

    try {
      final data = await api.postJson(
        'devices',
        token: _token,
        body: {
          'branch_id': branchId,
          'device_name': deviceName,
          'platform': defaultTargetPlatform.name,
        },
      );
      if (data is! Map<String, dynamic>) return null;
      final device = data['device'];
      final deviceKey = data['device_key'];
      if (device is! Map<String, dynamic> || deviceKey is! String) {
        return null;
      }
      final info = DeviceInfo(
        id: '${device['id']}',
        name: asText(device['device_name']) ?? deviceName,
        platform: asText(device['platform']),
      );
      await OfflineStore.saveDevice(info);
      await _storage.write(key: _deviceKeyName, value: deviceKey);
      api.context.deviceKey = deviceKey;
      return info;
    } on ApiException {
      return null;
    }
  }

  Future<OfflineAllocation?> ensureAllocation({
    required List<Map<String, Object?>> items,
    int validMinutes = 60,
  }) async {
    final current = OfflineStore.allocation();
    if (current != null && current.isActive) return current;

    final device = await ensureDevice();
    if (device == null) return null;

    try {
      final data = await api.postJson(
        'sync/allocations',
        token: _token,
        body: {
          'device_id': device.id,
          'valid_minutes': validMinutes,
          'items': items,
        },
      );
      final allocation = OfflineAllocation.fromJson(data);
      if (allocation.id.isEmpty) return null;
      await OfflineStore.saveAllocation(allocation);
      return allocation;
    } on ApiException {
      return null;
    }
  }

  Future<OfflineOperation?> queueSale({
    required List<Map<String, Object?>> items,
    required String paymentMethodId,
    double? receivedAmount,
    String? customerId,
    String? notes,
  }) async {
    final device = await ensureDevice();
    if (device == null) return null;

    final allocation = OfflineStore.allocation();
    final activeAllocation = allocation != null && allocation.isActive
        ? allocation
        : null;
    if (activeAllocation != null) {
      for (final item in items) {
        final productId = '${item['product_id']}';
        final requested = asDouble(item['quantity']);
        AllocationItem? line;
        for (final candidate in activeAllocation.items) {
          if (candidate.productId == productId) {
            line = candidate;
            break;
          }
        }
        if (line == null || line.available + 0.0001 < requested) {
          return null;
        }
      }
    }

    final operation = OfflineOperation(
      id: _uuid.v4(),
      type: 'sale.create',
      payload: {
        'items': items,
        'payment_method_id': paymentMethodId,
        if (receivedAmount != null)
          'received_amount': receivedAmount.toStringAsFixed(2),
        'customer_id': ?customerId,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        if (activeAllocation != null) 'allocation_id': activeAllocation.id,
      },
      createdAt: DateTime.now(),
    );

    await OfflineStore.saveOperation(operation);
    await refreshCounts();
    return operation;
  }

  Future<void> flush() async {
    if (_flushing || !online.value || _token == null) return;
    _flushing = true;
    try {
      final device = await ensureDevice();
      if (device == null) return;

      for (final operation in OfflineStore.pendingOperations()) {
        operation.status = 'syncing';
        await OfflineStore.saveOperation(operation);
        try {
          final data = await api.postJson(
            'sync/operations',
            token: _token,
            body: {
              'device_id': device.id,
              'idempotency_key': operation.id,
              'operation_type': operation.type,
              'local_created_at': operation.createdAt.toIso8601String(),
              'payload': operation.payload,
            },
          );
          _applyServerResult(operation, data);
        } on ApiException catch (error) {
          operation.status = 'failed';
          operation.error = error.message;
          operation.attempts += 1;
        }
        await OfflineStore.saveOperation(operation);
      }
    } finally {
      _flushing = false;
      await refreshCounts();
    }
  }

  Future<void> retry(OfflineOperation operation) async {
    if (_token == null) return;
    if (operation.serverId == null) {
      operation.status = 'pending';
      operation.error = null;
      await OfflineStore.saveOperation(operation);
      await flush();
      return;
    }

    try {
      final data = await api.postJson(
        'sync/operations/${operation.serverId}/retry',
        token: _token,
        body: {},
      );
      _applyServerResult(operation, data);
      await OfflineStore.saveOperation(operation);
      await refreshCounts();
    } on ApiException catch (error) {
      operation.status = 'failed';
      operation.error = error.message;
      await OfflineStore.saveOperation(operation);
    }
  }

  void _applyServerResult(OfflineOperation operation, dynamic data) {
    if (data is! Map<String, dynamic>) return;
    final server = data['operation'];
    if (server is Map<String, dynamic>) {
      operation.serverId = asText(server['id']) ?? operation.serverId;
      operation.status = asText(server['status']) ?? operation.status;
      operation.error = asText(server['error_message']);
      if (operation.status == 'processing') operation.status = 'pending';
    }
  }

  Future<List<SyncConflict>> fetchConflicts() async {
    final data = await api.getJson(
      'sync/conflicts?status=open&per_page=100',
      token: _token,
    );
    if (data is! List) return const <SyncConflict>[];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) SyncConflict.fromJson(item),
    ];
  }

  Future<void> resolveConflict(
    String id, {
    required String resolution,
    String? notes,
  }) async {
    await api.postJson(
      'sync/conflicts/$id/resolve',
      token: _token,
      body: {
        'resolution': resolution,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
  }

  Future<void> releaseAllocation() async {
    final allocation = OfflineStore.allocation();
    if (allocation == null) return;
    try {
      await api.postJson(
        'sync/allocations/${allocation.id}/release',
        token: _token,
        body: {},
      );
    } on ApiException {
      // La asignación puede haber expirado; se limpia localmente igual.
    }
    await OfflineStore.clearAllocation();
  }

  Future<void> heartbeat() async {
    final device = await ensureDevice();
    if (device == null) return;
    try {
      await api.postJson(
        'devices/${device.id}/heartbeat',
        token: _token,
        body: {},
      );
    } on ApiException {
      // Sin conexión: el siguiente intento lo actualizará.
    }
  }
}
