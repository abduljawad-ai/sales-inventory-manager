import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/core/models.dart';
import 'package:shopstock/features/inventory/product_filters.dart';

Product _p(
  String id,
  String name, {
  String? categoryId,
  int qty = 5,
  int threshold = 2,
  bool active = true,
  String? brand,
  String? models,
}) {
  return Product(
    id: id,
    name: name,
    categoryId: categoryId,
    trackMode: TrackMode.quantity,
    brand: brand,
    compatibleModels: models,
    salePrice: 100,
    qty: qty,
    lowStockThreshold: threshold,
    active: active,
  );
}

void main() {
  final all = [
    _p('1', 'Samsung A12 panel', categoryId: 'c1', brand: 'Samsung', qty: 5),
    _p('2', 'Charging port', categoryId: 'c2', qty: 1),
    _p('3', 'Old battery', categoryId: 'c2', qty: 0, active: false),
    _p('4', 'iPhone 11 back cover', categoryId: 'c3', qty: 2),
  ];

  test('shows active products only by default', () {
    final out = filterProducts(all);
    expect(out.map((p) => p.id), ['1', '2', '4']);
  });

  test('hidden filter shows hidden products only', () {
    final out = filterProducts(all, hiddenOnly: true);
    expect(out.map((p) => p.id), ['3']);
  });

  test('search matches name, brand and compatible models', () {
    expect(filterProducts(all, query: 'samsung').map((p) => p.id), ['1']);
    expect(filterProducts(all, query: 'panel').map((p) => p.id), ['1']);
    expect(filterProducts(all, query: 'IPHONE').map((p) => p.id), ['4']);
    expect(filterProducts(all, query: 'nothing'), isEmpty);
  });

  test('category and low-stock filters combine', () {
    expect(filterProducts(all, categoryId: 'c2').map((p) => p.id), ['2']);
    expect(filterProducts(all, lowStockOnly: true).map((p) => p.id), [
      '2',
      '4',
    ]);
    expect(
      filterProducts(
        all,
        categoryId: 'c2',
        lowStockOnly: true,
      ).map((p) => p.id),
      ['2'],
    );
  });
}
