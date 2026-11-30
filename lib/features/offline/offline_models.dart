import 'dart:convert';

import '../commerce/commerce_models.dart';

class OfflineOperation {
  OfflineOperation({
    required this.id,
    required this.type,
    required this.payload,
    required this.createdAt,
    this.status = 'pending',
    this.serverId,
    this.error,
    this.attempts = 0,
  });

  final String id;
  final String type;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  String status;
  String? serverId;
  String? error;
  int attempts;

  bool get isPending => status == 'pending' || status == 'failed';
  bool get isConflict => status == 'conflict';

  Map<String, dynamic> toMap() => {
    'id': id,
    'type': type,
    'payload': jsonEncode(payload),
    'created_at': createdAt.toIso8601String(),
    'status': status,
    'server_id': serverId,
    'error': error,
    'attempts': attempts,
  };

  factory OfflineOperation.fromMap(Map<dynamic, dynamic> map) {
    Map<String, dynamic> payload = <String, dynamic>{};
    final raw = map['payload'];
    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) payload = decoded;
      } on FormatException {
        payload = <String, dynamic>{};
      }
    }
    return OfflineOperation(
      id: '${map['id']}',
      type: '${map['type']}',
      payload: payload,
      createdAt: DateTime.tryParse('${map['created_at']}') ?? DateTime.now(),
      status: '${map['status'] ?? 'pending'}',
      serverId: asText(map['server_id']),
      error: asText(map['error']),
      attempts: (map['attempts'] as num?)?.toInt() ?? 0,
    );
  }
}

class AllocationItem {
  const AllocationItem({
    required this.productId,
    required this.name,
    this.allocated = 0,
    this.consumed = 0,
    this.released = 0,
  });

  final String productId;
  final String name;
  final double allocated;
  final double consumed;
  final double released;

  double get available => allocated - consumed - released;

  factory AllocationItem.fromJson(Map<String, dynamic> json) {
    return AllocationItem(
      productId: '${json['product_id']}',
      name: asText(json['name']) ?? 'Producto',
      allocated: asDouble(json['allocated_quantity']),
      consumed: asDouble(json['consumed_quantity']),
      released: asDouble(json['released_quantity']),
    );
  }

  Map<String, dynamic> toMap() => {
    'product_id': productId,
    'name': name,
    'allocated_quantity': allocated,
    'consumed_quantity': consumed,
    'released_quantity': released,
  };
}

class OfflineAllocation {
  const OfflineAllocation({
    required this.id,
    required this.validUntil,
    this.status = 'active',
    this.items = const <AllocationItem>[],
  });

  final String id;
  final DateTime validUntil;
  final String status;
  final List<AllocationItem> items;

  bool get isActive => status == 'active' && validUntil.isAfter(DateTime.now());

  factory OfflineAllocation.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    final items = data['items'];
    return OfflineAllocation(
      id: '${data['allocation_id'] ?? data['id'] ?? ''}',
      validUntil:
          DateTime.tryParse('${data['valid_until']}') ??
          DateTime.now().add(const Duration(hours: 1)),
      status: asText(data['status']) ?? 'active',
      items: items is List
          ? [
              for (final item in items)
                if (item is Map<String, dynamic>) AllocationItem.fromJson(item),
            ]
          : const <AllocationItem>[],
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'valid_until': validUntil.toIso8601String(),
    'status': status,
    'items': [for (final item in items) item.toMap()],
  };

  factory OfflineAllocation.fromMap(Map<dynamic, dynamic> map) {
    final items = map['items'];
    return OfflineAllocation(
      id: '${map['id']}',
      validUntil:
          DateTime.tryParse('${map['valid_until']}') ??
          DateTime.now().add(const Duration(hours: 1)),
      status: '${map['status'] ?? 'active'}',
      items: items is List
          ? [
              for (final item in items)
                if (item is Map)
                  AllocationItem(
                    productId: '${item['product_id']}',
                    name: '${item['name'] ?? 'Producto'}',
                    allocated: asDouble(item['allocated_quantity']),
                    consumed: asDouble(item['consumed_quantity']),
                    released: asDouble(item['released_quantity']),
                  ),
            ]
          : const <AllocationItem>[],
    );
  }
}

class DeviceInfo {
  const DeviceInfo({required this.id, required this.name, this.platform});

  final String id;
  final String name;
  final String? platform;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'platform': platform,
  };

  factory DeviceInfo.fromMap(Map<dynamic, dynamic> map) => DeviceInfo(
    id: '${map['id']}',
    name: '${map['name'] ?? 'Dispositivo'}',
    platform: asText(map['platform']),
  );
}

class SyncConflict {
  const SyncConflict({
    required this.id,
    required this.operationId,
    required this.type,
    required this.status,
    this.operationType,
    this.deviceId,
    this.details = const <String, dynamic>{},
  });

  final String id;
  final String operationId;
  final String type;
  final String status;
  final String? operationType;
  final String? deviceId;
  final Map<String, dynamic> details;

  factory SyncConflict.fromJson(Map<String, dynamic> json) {
    final details = json['details'];
    Map<String, dynamic> parsedDetails = const <String, dynamic>{};
    if (details is Map<String, dynamic>) {
      parsedDetails = details;
    } else if (details is String && details.isNotEmpty) {
      try {
        final decoded = jsonDecode(details);
        if (decoded is Map<String, dynamic>) parsedDetails = decoded;
      } on FormatException {
        parsedDetails = const <String, dynamic>{};
      }
    }
    return SyncConflict(
      id: '${json['id']}',
      operationId: '${json['sync_operation_id']}',
      type: asText(json['conflict_type']) ?? 'unknown',
      status: asText(json['status']) ?? 'open',
      operationType: asText(json['operation_type']),
      deviceId: asText(json['device_id']),
      details: parsedDetails,
    );
  }
}
