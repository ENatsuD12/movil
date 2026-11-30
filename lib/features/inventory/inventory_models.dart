import '../commerce/commerce_models.dart';

class InventoryBalance {
  const InventoryBalance({
    required this.productId,
    required this.name,
    this.sku,
    this.barcode,
    this.onHand = 0,
    this.minimumStock = 0,
    this.isLow = false,
    this.isOut = false,
  });

  final String productId;
  final String name;
  final String? sku;
  final String? barcode;
  final double onHand;
  final double minimumStock;
  final bool isLow;
  final bool isOut;

  factory InventoryBalance.fromJson(Map<String, dynamic> json) {
    final onHand = asDouble(json['on_hand_quantity']);
    final minimum = asDouble(json['minimum_stock']);
    return InventoryBalance(
      productId: '${json['product_id']}',
      name: asText(json['name']) ?? 'Producto',
      sku: asText(json['sku']),
      barcode: asText(json['barcode']),
      onHand: onHand,
      minimumStock: minimum,
      isLow: json['is_low_stock'] == true || onHand <= minimum,
      isOut: json['is_out_of_stock'] == true || onHand <= 0,
    );
  }
}

class InventoryMovement {
  const InventoryMovement({
    required this.id,
    required this.productName,
    required this.type,
    required this.delta,
    this.balanceAfter = 0,
    this.notes,
    this.performedBy,
    this.occurredAt,
  });

  final String id;
  final String productName;
  final String type;
  final double delta;
  final double balanceAfter;
  final String? notes;
  final String? performedBy;
  final DateTime? occurredAt;

  factory InventoryMovement.fromJson(Map<String, dynamic> json) {
    return InventoryMovement(
      id: '${json['id']}',
      productName: asText(json['product_name']) ?? 'Producto',
      type: asText(json['movement_type']) ?? '',
      delta: asDouble(json['quantity_delta']),
      balanceAfter: asDouble(json['balance_after']),
      notes: asText(json['notes']),
      performedBy: asText(json['performed_by_name']),
      occurredAt: asDate(json['occurred_at']),
    );
  }
}

class CountLine {
  const CountLine({
    required this.id,
    required this.productId,
    required this.productName,
    this.expected = 0,
    this.counted = 0,
    this.difference = 0,
    this.notes,
  });

  final String id;
  final String productId;
  final String productName;
  final double expected;
  final double counted;
  final double difference;
  final String? notes;

  factory CountLine.fromJson(Map<String, dynamic> json) {
    return CountLine(
      id: '${json['id']}',
      productId: '${json['product_id']}',
      productName: asText(json['product_name']) ?? 'Producto',
      expected: asDouble(json['expected_quantity']),
      counted: asDouble(json['counted_quantity']),
      difference: asDouble(json['difference_quantity']),
      notes: asText(json['notes']),
    );
  }
}

class InventoryCountSummary {
  const InventoryCountSummary({
    required this.id,
    required this.number,
    required this.status,
    this.createdAt,
    this.notes,
  });

  final String id;
  final String number;
  final String status;
  final DateTime? createdAt;
  final String? notes;

  factory InventoryCountSummary.fromJson(Map<String, dynamic> json) {
    return InventoryCountSummary(
      id: '${json['id']}',
      number: asText(json['count_number']) ?? 'Conteo',
      status: asText(json['status']) ?? 'draft',
      createdAt: asDate(json['created_at']),
      notes: asText(json['notes']),
    );
  }
}

class InventoryCountDetail {
  const InventoryCountDetail({
    required this.summary,
    this.lines = const <CountLine>[],
  });

  final InventoryCountSummary summary;
  final List<CountLine> lines;

  factory InventoryCountDetail.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    final count = data['count'];
    final lines = data['lines'];
    return InventoryCountDetail(
      summary: count is Map<String, dynamic>
          ? InventoryCountSummary.fromJson(count)
          : const InventoryCountSummary(
              id: '',
              number: 'Conteo',
              status: 'draft',
            ),
      lines: lines is List
          ? [
              for (final line in lines)
                if (line is Map<String, dynamic>) CountLine.fromJson(line),
            ]
          : const <CountLine>[],
    );
  }
}

class TransferLine {
  const TransferLine({
    required this.id,
    required this.productId,
    required this.productName,
    this.requested = 0,
    this.sent,
    this.received,
  });

  final String id;
  final String productId;
  final String productName;
  final double requested;
  final double? sent;
  final double? received;

  factory TransferLine.fromJson(Map<String, dynamic> json) {
    return TransferLine(
      id: '${json['id']}',
      productId: '${json['product_id']}',
      productName: asText(json['product_name']) ?? 'Producto',
      requested: asDouble(json['requested_quantity']),
      sent: json['sent_quantity'] == null
          ? null
          : asDouble(json['sent_quantity']),
      received: json['received_quantity'] == null
          ? null
          : asDouble(json['received_quantity']),
    );
  }
}

class InventoryTransferSummary {
  const InventoryTransferSummary({
    required this.id,
    required this.number,
    required this.status,
    this.fromBranch,
    this.toBranch,
    this.sentAt,
    this.receivedAt,
    this.notes,
  });

  final String id;
  final String number;
  final String status;
  final String? fromBranch;
  final String? toBranch;
  final DateTime? sentAt;
  final DateTime? receivedAt;
  final String? notes;

  factory InventoryTransferSummary.fromJson(Map<String, dynamic> json) {
    return InventoryTransferSummary(
      id: '${json['id']}',
      number: asText(json['transfer_number']) ?? 'Transferencia',
      status: asText(json['status']) ?? 'draft',
      fromBranch: asText(json['from_branch_name']),
      toBranch: asText(json['to_branch_name']),
      sentAt: asDate(json['sent_at']),
      receivedAt: asDate(json['received_at']),
      notes: asText(json['notes']),
    );
  }
}

class InventoryTransferDetail {
  const InventoryTransferDetail({
    required this.summary,
    this.lines = const <TransferLine>[],
  });

  final InventoryTransferSummary summary;
  final List<TransferLine> lines;

  factory InventoryTransferDetail.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    final transfer = data['transfer'];
    final lines = data['lines'];
    return InventoryTransferDetail(
      summary: transfer is Map<String, dynamic>
          ? InventoryTransferSummary.fromJson(transfer)
          : const InventoryTransferSummary(
              id: '',
              number: 'Transferencia',
              status: 'draft',
            ),
      lines: lines is List
          ? [
              for (final line in lines)
                if (line is Map<String, dynamic>) TransferLine.fromJson(line),
            ]
          : const <TransferLine>[],
    );
  }
}

class BranchOption {
  const BranchOption({required this.id, required this.name, this.code});

  final String id;
  final String name;
  final String? code;

  factory BranchOption.fromJson(Map<String, dynamic> json) {
    return BranchOption(
      id: '${json['id']}',
      name: asText(json['name']) ?? 'Sucursal',
      code: asText(json['code']),
    );
  }
}
