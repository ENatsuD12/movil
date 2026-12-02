import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'offline_models.dart';

class OfflineStore {
  OfflineStore._();

  static const _keyName = 'posly_offline_key';
  static const _storage = FlutterSecureStorage();
  static Box<dynamic>? _queue;
  static Box<dynamic>? _meta;
  static Box<dynamic>? _cache;

  static Future<void> initialize({
    String? path,
    Uint8List? encryptionKey,
  }) async {
    if (Hive.isBoxOpen('offline_queue')) return;

    if (path == null) {
      await Hive.initFlutter();
    } else {
      Hive.init(path);
    }

    final key = encryptionKey ?? await _encryptionKey();
    final cipher = HiveAesCipher(key);
    _queue = await Hive.openBox<dynamic>(
      'offline_queue',
      encryptionCipher: cipher,
    );
    _meta = await Hive.openBox<dynamic>(
      'offline_meta',
      encryptionCipher: cipher,
    );
    _cache = await Hive.openBox<dynamic>(
      'offline_cache',
      encryptionCipher: cipher,
    );
  }

  static Future<Uint8List> _encryptionKey() async {
    final stored = await _storage.read(key: _keyName);
    if (stored != null && stored.isNotEmpty) {
      return base64Decode(stored);
    }
    final random = Random.secure();
    final bytes = Uint8List.fromList(
      List<int>.generate(32, (_) => random.nextInt(256)),
    );
    await _storage.write(key: _keyName, value: base64Encode(bytes));
    return bytes;
  }

  static Box<dynamic> get _queueBox {
    final box = _queue;
    if (box == null) {
      throw StateError('OfflineStore no ha sido inicializado.');
    }
    return box;
  }

  static Box<dynamic> get _metaBox {
    final box = _meta;
    if (box == null) {
      throw StateError('OfflineStore no ha sido inicializado.');
    }
    return box;
  }

  static Box<dynamic> get _cacheBox {
    final box = _cache;
    if (box == null) {
      throw StateError('OfflineStore no ha sido inicializado.');
    }
    return box;
  }

  static Future<void> saveOperation(OfflineOperation operation) async {
    await _queueBox.put(operation.id, operation.toMap());
  }

  static List<OfflineOperation> operations() {
    final items = <OfflineOperation>[];
    for (final value in _queueBox.values) {
      if (value is Map) {
        items.add(OfflineOperation.fromMap(value));
      }
    }
    items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return items;
  }

  static List<OfflineOperation> pendingOperations() =>
      operations().where((operation) => operation.isPending).toList();

  static Future<void> deleteOperation(String id) async {
    await _queueBox.delete(id);
  }

  static Future<void> saveAllocation(OfflineAllocation allocation) async {
    await _metaBox.put('allocation', allocation.toMap());
  }

  static OfflineAllocation? allocation() {
    final value = _metaBox.get('allocation');
    if (value is Map) return OfflineAllocation.fromMap(value);
    return null;
  }

  static Future<void> clearAllocation() async {
    await _metaBox.delete('allocation');
  }

  static Future<void> saveDevice(DeviceInfo device) async {
    await _metaBox.put('device', device.toMap());
  }

  static DeviceInfo? device() {
    final value = _metaBox.get('device');
    if (value is Map) return DeviceInfo.fromMap(value);
    return null;
  }

  static Future<void> setCache(String key, Object? value) async {
    await _cacheBox.put(key, value == null ? null : jsonEncode(value));
  }

  static dynamic getCache(String key) {
    final raw = _cacheBox.get(key);
    if (raw is! String || raw.isEmpty) return null;
    try {
      return jsonDecode(raw);
    } on FormatException {
      return null;
    }
  }

  static Future<void> clearCache() async {
    await _cacheBox.clear();
  }

  /// Borra todos los datos de negocio guardados localmente (cola de
  /// operaciones, metadatos y caché) al cerrar sesión.
  ///
  /// Las cajas permanecen abiertas para que la app siga funcionando y la
  /// llave de cifrado en almacenamiento seguro no se elimina.
  static Future<void> clearAll() async {
    for (final box in [_queue, _meta, _cache]) {
      if (box != null && box.isOpen) {
        await box.clear();
      }
    }
  }
}
