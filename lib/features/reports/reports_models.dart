import '../commerce/commerce_models.dart';

class DashboardSummary {
  const DashboardSummary({
    this.todaySalesCount = 0,
    this.todaySalesTotal = 0,
    this.monthSalesCount = 0,
    this.monthSalesTotal = 0,
    this.inventoryItems = 0,
    this.inventoryValue = 0,
    this.lowStock = 0,
    this.outOfStock = 0,
    this.receivablesCustomers = 0,
    this.receivablesTotal = 0,
    this.pendingPurchasesCount = 0,
    this.pendingPurchasesTotal = 0,
    this.cashOpen = false,
  });

  final int todaySalesCount;
  final double todaySalesTotal;
  final int monthSalesCount;
  final double monthSalesTotal;
  final int inventoryItems;
  final double inventoryValue;
  final int lowStock;
  final int outOfStock;
  final int receivablesCustomers;
  final double receivablesTotal;
  final int pendingPurchasesCount;
  final double pendingPurchasesTotal;
  final bool cashOpen;

  factory DashboardSummary.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    final today = data['today'];
    final month = data['month'];
    final inventory = data['inventory'];
    final receivables = data['receivables'];
    final pending = data['pending_purchases'];
    final cash = data['cash'];
    final todayMap = today is Map<String, dynamic> ? today : const {};
    final monthMap = month is Map<String, dynamic> ? month : const {};
    final inventoryMap = inventory is Map<String, dynamic>
        ? inventory
        : const {};
    final receivablesMap = receivables is Map<String, dynamic>
        ? receivables
        : const {};
    final pendingMap = pending is Map<String, dynamic> ? pending : const {};
    final cashMap = cash is Map<String, dynamic> ? cash : const {};

    return DashboardSummary(
      todaySalesCount: (todayMap['sales_count'] as num?)?.toInt() ?? 0,
      todaySalesTotal: asDouble(todayMap['sales_total']),
      monthSalesCount: (monthMap['sales_count'] as num?)?.toInt() ?? 0,
      monthSalesTotal: asDouble(monthMap['sales_total']),
      inventoryItems: (inventoryMap['items'] as num?)?.toInt() ?? 0,
      inventoryValue: asDouble(inventoryMap['inventory_value']),
      lowStock: (inventoryMap['low_stock'] as num?)?.toInt() ?? 0,
      outOfStock: (inventoryMap['out_of_stock'] as num?)?.toInt() ?? 0,
      receivablesCustomers:
          (receivablesMap['customers_with_balance'] as num?)?.toInt() ?? 0,
      receivablesTotal: asDouble(receivablesMap['total']),
      pendingPurchasesCount: (pendingMap['count'] as num?)?.toInt() ?? 0,
      pendingPurchasesTotal: asDouble(pendingMap['total']),
      cashOpen: cashMap['open'] == true,
    );
  }
}

class SalesSummaryReport {
  const SalesSummaryReport({
    this.from,
    this.to,
    this.salesCount = 0,
    this.subtotal = 0,
    this.discountTotal = 0,
    this.taxTotal = 0,
    this.total = 0,
    this.averageTicket = 0,
    this.returnsTotal = 0,
    this.netSales = 0,
    this.costOfGoodsSold = 0,
    this.grossProfit = 0,
    this.grossMarginPercent = 0,
  });

  final String? from;
  final String? to;
  final int salesCount;
  final double subtotal;
  final double discountTotal;
  final double taxTotal;
  final double total;
  final double averageTicket;
  final double returnsTotal;
  final double netSales;
  final double costOfGoodsSold;
  final double grossProfit;
  final double grossMarginPercent;

  factory SalesSummaryReport.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    final period = data['period'];
    final sales = data['sales'];
    final periodMap = period is Map<String, dynamic> ? period : const {};
    final salesMap = sales is Map<String, dynamic> ? sales : const {};
    return SalesSummaryReport(
      from: asText(periodMap['from']),
      to: asText(periodMap['to']),
      salesCount: (salesMap['count'] as num?)?.toInt() ?? 0,
      subtotal: asDouble(salesMap['subtotal']),
      discountTotal: asDouble(salesMap['discount_total']),
      taxTotal: asDouble(salesMap['tax_total']),
      total: asDouble(salesMap['total']),
      averageTicket: asDouble(salesMap['average_ticket']),
      returnsTotal: asDouble(data['returns_total']),
      netSales: asDouble(data['net_sales']),
      costOfGoodsSold: asDouble(data['cost_of_goods_sold']),
      grossProfit: asDouble(data['gross_profit']),
      grossMarginPercent: asDouble(data['gross_margin_percent']),
    );
  }
}

class ProductReportRow {
  const ProductReportRow({
    required this.productId,
    required this.productName,
    this.units = 0,
    this.revenue = 0,
    this.cost = 0,
    this.margin = 0,
    this.marginPercent = 0,
  });

  final String productId;
  final String productName;
  final double units;
  final double revenue;
  final double cost;
  final double margin;
  final double marginPercent;

  factory ProductReportRow.fromJson(Map<String, dynamic> json) {
    return ProductReportRow(
      productId: '${json['product_id']}',
      productName: asText(json['product_name']) ?? 'Producto',
      units: asDouble(json['units']),
      revenue: asDouble(json['revenue']),
      cost: asDouble(json['cost']),
      margin: asDouble(json['margin']),
      marginPercent: asDouble(json['margin_percent']),
    );
  }
}

class InventoryReport {
  const InventoryReport({
    this.items = 0,
    this.inventoryValue = 0,
    this.lowStock = 0,
    this.outOfStock = 0,
  });

  final int items;
  final double inventoryValue;
  final int lowStock;
  final int outOfStock;

  factory InventoryReport.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    return InventoryReport(
      items: (data['items'] as num?)?.toInt() ?? 0,
      inventoryValue: asDouble(data['inventory_value']),
      lowStock: (data['low_stock'] as num?)?.toInt() ?? 0,
      outOfStock: (data['out_of_stock'] as num?)?.toInt() ?? 0,
    );
  }
}

class CashReport {
  const CashReport({
    this.sessions = 0,
    this.openingTotal = 0,
    this.expectedTotal = 0,
    this.countedTotal = 0,
    this.differenceTotal = 0,
  });

  final int sessions;
  final double openingTotal;
  final double expectedTotal;
  final double countedTotal;
  final double differenceTotal;

  factory CashReport.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    return CashReport(
      sessions: (data['sessions'] as num?)?.toInt() ?? 0,
      openingTotal: asDouble(data['opening_total']),
      expectedTotal: asDouble(data['expected_total']),
      countedTotal: asDouble(data['counted_total']),
      differenceTotal: asDouble(data['difference_total']),
    );
  }
}

class ReceivablesReport {
  const ReceivablesReport({
    this.customersWithBalance = 0,
    this.totalReceivable = 0,
  });

  final int customersWithBalance;
  final double totalReceivable;

  factory ReceivablesReport.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    return ReceivablesReport(
      customersWithBalance:
          (data['customers_with_balance'] as num?)?.toInt() ?? 0,
      totalReceivable: asDouble(data['total_receivable']),
    );
  }
}

class PurchasesReport {
  const PurchasesReport({
    this.count = 0,
    this.total = 0,
    this.pendingTotal = 0,
  });

  final int count;
  final double total;
  final double pendingTotal;

  factory PurchasesReport.fromJson(dynamic json) {
    final data = json is Map<String, dynamic> ? json : const {};
    return PurchasesReport(
      count: (data['count'] as num?)?.toInt() ?? 0,
      total: asDouble(data['total']),
      pendingTotal: asDouble(data['pending_total']),
    );
  }
}

class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.severity,
    this.createdAt,
    this.readAt,
  });

  final String id;
  final String type;
  final String title;
  final String message;
  final String severity;
  final DateTime? createdAt;
  final DateTime? readAt;

  bool get isUnread => readAt == null;

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: '${json['id']}',
      type: asText(json['notification_type']) ?? 'info',
      title: asText(json['title']) ?? 'Notificación',
      message: asText(json['message']) ?? '',
      severity: asText(json['severity']) ?? 'info',
      createdAt: asDate(json['created_at']),
      readAt: asDate(json['read_at']),
    );
  }
}
