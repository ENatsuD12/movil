import 'package:flutter_test/flutter_test.dart';
import 'package:posly/features/reports/reports_models.dart';

void main() {
  group('reports models', () {
    test('DashboardSummary interpreta todos los bloques', () {
      final summary = DashboardSummary.fromJson({
        'today': {'sales_count': 3, 'sales_total': '150.00'},
        'month': {'sales_count': 40, 'sales_total': '9000.00'},
        'inventory': {
          'items': 10,
          'inventory_value': '2500.00',
          'low_stock': 2,
          'out_of_stock': 1,
        },
        'receivables': {'customers_with_balance': 4, 'total': '800.00'},
        'pending_purchases': {'count': 2, 'total': '1200.00'},
        'cash': {'open': true},
      });

      expect(summary.todaySalesCount, 3);
      expect(summary.monthSalesTotal, 9000);
      expect(summary.inventoryValue, 2500);
      expect(summary.lowStock, 2);
      expect(summary.receivablesCustomers, 4);
      expect(summary.pendingPurchasesTotal, 1200);
      expect(summary.cashOpen, isTrue);
    });

    test('SalesSummaryReport interpreta ventas, costo y margen', () {
      final report = SalesSummaryReport.fromJson({
        'period': {'from': '2026-11-01', 'to': '2026-11-30'},
        'sales': {
          'count': 10,
          'subtotal': '1000.00',
          'discount_total': '0.00',
          'tax_total': '160.00',
          'total': '1160.00',
          'average_ticket': '116.00',
        },
        'returns_total': '60.00',
        'net_sales': '1100.00',
        'cost_of_goods_sold': '700.00',
        'gross_profit': '300.00',
        'gross_margin_percent': 30.0,
      });

      expect(report.salesCount, 10);
      expect(report.total, 1160);
      expect(report.netSales, 1100);
      expect(report.grossProfit, 300);
      expect(report.grossMarginPercent, 30);
    });

    test('ProductReportRow interpreta unidades y margen', () {
      final row = ProductReportRow.fromJson({
        'product_id': 'p1',
        'product_name': 'Refresco',
        'units': '12.0000',
        'revenue': '222.00',
        'cost': '150.00',
        'margin': '72.00',
        'margin_percent': 32.43,
      });

      expect(row.productName, 'Refresco');
      expect(row.units, 12);
      expect(row.margin, 72);
    });

    test('NotificationItem distingue leídas y no leídas', () {
      final unread = NotificationItem.fromJson({
        'id': 'n1',
        'notification_type': 'stock_low',
        'title': 'Existencia baja',
        'message': 'Producto bajo',
        'severity': 'warning',
        'created_at': '2026-11-29T10:00:00-06:00',
        'read_at': null,
      });
      final read = NotificationItem.fromJson({
        'id': 'n2',
        'notification_type': 'info',
        'title': 'Info',
        'message': 'Mensaje',
        'severity': 'info',
        'read_at': '2026-11-29T11:00:00-06:00',
      });

      expect(unread.isUnread, isTrue);
      expect(unread.severity, 'warning');
      expect(read.isUnread, isFalse);
    });
  });
}
