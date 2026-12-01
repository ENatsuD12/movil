import 'package:flutter_test/flutter_test.dart';
import 'package:posly/features/commerce/commerce_models.dart';

void main() {
  group('commerce models', () {
    test('ProductOption interpreta precio, impuesto y existencia', () {
      final product = ProductOption.fromJson({
        'id': 'p1',
        'name': 'Refresco 600 ml',
        'sku': 'REF-600',
        'current_price': '18.50',
        'base_uom': {'symbol': 'PZA'},
        'tax_profile': {'name': 'IVA 16%'},
        'tracks_inventory': true,
      }, stock: 10);

      expect(product.price, 18.5);
      expect(product.taxRate, closeTo(0.16, 0.0001));
      expect(product.unit, 'PZA');
      expect(product.stock, 10);
      expect(product.isAvailable, isTrue);
    });

    test('SaleCartLine suma impuesto al total', () {
      const product = ProductOption(
        id: 'p1',
        name: 'Producto',
        price: 100,
        taxRate: 0.16,
      );
      final line = SaleCartLine(product: product, quantity: 2);

      expect(line.subtotal, 200);
      expect(line.total, closeTo(232, 0.001));
    });

    test('CashSessionState distingue turno abierto y cerrado', () {
      final open = CashSessionState.fromJson({
        'session': {
          'id': 's1',
          'shift_id': 'sh1',
          'opening_amount': '100.00',
          'opened_at': '2026-11-29T10:00:00-06:00',
        },
        'shift': {
          'cash_register': {'name': 'Caja principal'},
        },
        'expected_amount': '250.00',
      });
      final closed = CashSessionState.fromJson(null);

      expect(open.isOpen, isTrue);
      expect(open.registerName, 'Caja principal');
      expect(open.expectedAmount, 250);
      expect(closed.isOpen, isFalse);
    });

    test('SaleResult interpreta totales, cambio y advertencias', () {
      final result = SaleResult.fromJson({
        'sale_id': 'sale-1',
        'sale_number': 'V-20261129-ABC',
        'total': '116.00',
        'paid_amount': '100.00',
        'credit_amount': '16.00',
        'received_amount': '100.00',
        'change_amount': '0.00',
        'customer_balance': '16.00',
        'warnings': ['El cliente superó su límite de crédito.'],
        'payment_method': {'name': 'Efectivo'},
      });

      expect(result.saleNumber, 'V-20261129-ABC');
      expect(result.total, 116);
      expect(result.creditAmount, 16);
      expect(result.customerBalance, 16);
      expect(result.warnings, hasLength(1));
      expect(result.paymentMethodName, 'Efectivo');
    });

    test('CustomerAccount interpreta saldo y movimientos', () {
      final account = CustomerAccount.fromJson({
        'customer': {'id': 'c1', 'full_name': 'María López'},
        'credit': {
          'current_balance': '320.00',
          'credit_limit': '500.00',
          'credit_blocked': false,
        },
        'entries': [
          {
            'entry_type': 'sale_charge',
            'amount_delta': '320.00',
            'description': 'Venta a crédito',
            'occurred_at': '2026-11-29T12:00:00-06:00',
          },
        ],
      });

      expect(account.customer.name, 'María López');
      expect(account.balance, 320);
      expect(account.creditLimit, 500);
      expect(account.entries, hasLength(1));
      expect(account.entries.first.type, 'sale_charge');
    });

    test('ReceiptData interpreta comprobante, totales y reimpresión', () {
      final receipt = ReceiptData.fromJson({
        'reprint': true,
        'receipt': {
          'sale_number': 'V-20261129-ABC',
          'status': 'confirmed',
          'date': '2026-11-29T12:00:00-06:00',
          'business': {'name': 'Posly Demo'},
          'branch': {'name': 'Sucursal Centro'},
          'cashier': {'name': 'Ana'},
          'items': [
            {
              'name': 'Refresco',
              'quantity': '2',
              'unit': 'PZA',
              'unit_price': '18.50',
              'tax': '5.92',
              'total': '42.92',
            },
          ],
          'totals': {
            'subtotal': '37.00',
            'discount_total': '0.00',
            'tax_total': '5.92',
            'total': '42.92',
            'paid_amount': '42.92',
            'credit_amount': '0.00',
          },
          'payment': {'method': 'Efectivo', 'amount': '42.92'},
        },
      });

      expect(receipt.reprint, isTrue);
      expect(receipt.saleNumber, 'V-20261129-ABC');
      expect(receipt.businessName, 'Posly Demo');
      expect(receipt.items.single.name, 'Refresco');
      expect(receipt.total, 42.92);
      expect(receipt.paymentMethod, 'Efectivo');
    });
  });
}
