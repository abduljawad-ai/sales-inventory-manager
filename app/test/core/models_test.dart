import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/core/models.dart';

void main() {
  test('DashboardSummary parses the RPC json', () {
    final s = DashboardSummary.fromMap({
      'total_sales': 9500.5,
      'sale_count': 3,
      'profit': 2100,
      'low_stock_count': 2,
      'by_payment': [
        {'name': 'Cash', 'total': 8000, 'count': 2},
        {'name': 'JazzCash', 'total': 1500.5, 'count': 1},
      ],
      'by_employee': [
        {'full_name': 'Ali', 'total': 9500.5, 'count': 3},
      ],
    });

    expect(s.totalSales, 9500.5);
    expect(s.saleCount, 3);
    expect(s.profit, 2100);
    expect(s.lowStockCount, 2);
    expect(s.byPayment.map((p) => p.name), ['Cash', 'JazzCash']);
    expect(s.byPayment.last.total, 1500.5);
    expect(s.byEmployee.single.fullName, 'Ali');
    expect(s.byEmployee.single.count, 3);
  });

  test('DashboardSummary handles missing/empty parts', () {
    final s = DashboardSummary.fromMap({});
    expect(s.totalSales, 0);
    expect(s.saleCount, 0);
    expect(s.byPayment, isEmpty);
    expect(s.byEmployee, isEmpty);
  });

  test('ActivityEntry flags a sale sold below list price', () {
    final normal = ActivityEntry.fromMap({
      'id': 's1',
      'created_at': '2026-12-18T10:00:00Z',
      'total': 4500,
      'payment_methods': {'name': 'Cash'},
      'sold_by_profile': {'full_name': 'Ali'},
      'sale_items': [
        {
          'product_name': 'Panel',
          'qty': 1,
          'unit_price': 4500,
          'list_price': 4500,
        },
      ],
    });
    expect(normal.soldBelowPrice, isFalse);
    expect(normal.employeeName, 'Ali');
    expect(normal.paymentMethodName, 'Cash');
    expect(normal.itemCount, 1);

    final discounted = ActivityEntry.fromMap({
      'id': 's2',
      'created_at': '2026-12-18T10:05:00Z',
      'total': 800,
      'voided': false,
      'sale_items': [
        {
          'product_name': 'Panel',
          'qty': 1,
          'unit_price': 800,
          'list_price': 1000,
        },
        {
          'product_name': 'Port',
          'qty': 2,
          'unit_price': 200,
          'list_price': 200,
        },
      ],
    });
    expect(discounted.soldBelowPrice, isTrue);
    expect(discounted.itemCount, 3);
  });

  test('SaleSummary / SaleDetail parse embedded rows and voided flag', () {
    final summary = SaleSummary.fromMap({
      'id': 's1',
      'created_at': '2026-12-18T10:00:00Z',
      'total': 1000,
      'voided': true,
      'payment_methods': [
        {'name': 'JazzCash'},
      ],
      'sale_items': [
        {'product_name': 'Port', 'qty': 2, 'unit_price': 500},
      ],
    });
    expect(summary.voided, isTrue);
    expect(summary.paymentMethodName, 'JazzCash');
    expect(summary.itemCount, 2);

    final detail = SaleDetail.fromMap({
      'id': 's1',
      'created_at': '2026-12-18T10:00:00Z',
      'total': 1000,
      'payment_methods': {'name': 'Cash'},
      'customer_name': 'Ahmed',
      'customer_phone': '03001234567',
      'sale_items': [
        {
          'product_name': 'Port',
          'qty': 2,
          'unit_price': 500,
          'list_price': 600,
        },
      ],
    });
    expect(detail.customerName, 'Ahmed');
    expect(detail.lines.single.listPrice, 600);
  });

  test('Product flags low stock and out of stock', () {
    Product p(int qty, {int threshold = 2}) => Product(
      id: 'p',
      name: 'Panel',
      trackMode: TrackMode.quantity,
      salePrice: 100,
      qty: qty,
      lowStockThreshold: threshold,
    );
    expect(p(0).isOutOfStock, isTrue);
    expect(p(0).isLowStock, isTrue);
    expect(p(2).isLowStock, isTrue);
    expect(p(3).isLowStock, isFalse);
  });
}
