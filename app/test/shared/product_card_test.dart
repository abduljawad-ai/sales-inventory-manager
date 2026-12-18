import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/core/models.dart';
import 'package:shopstock/core/theme.dart';
import 'package:shopstock/shared/widgets/product_card.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: ShopTheme.light(),
  home: Scaffold(
    body: Center(child: SizedBox(width: 200, child: child)),
  ),
);

const _panel = Product(
  id: 'p1',
  name: 'Samsung A12 panel',
  trackMode: TrackMode.quantity,
  salePrice: 4500,
  qty: 5,
  lowStockThreshold: 2,
);

void main() {
  testWidgets('ProductCard shows name and price', (tester) async {
    await tester.pumpWidget(
      _wrap(
        ProductCard(
          product: _panel,
          thumbUrl: null,
          outOfStockLabel: 'Out of stock',
          lowStockLabel: 'Low stock',
        ),
      ),
    );

    expect(find.text('Samsung A12 panel'), findsOneWidget);
    expect(find.text('Rs 4,500'), findsOneWidget);
    expect(find.text('Low stock'), findsNothing);
    expect(find.text('Out of stock'), findsNothing);
  });

  testWidgets('ProductCard flags low stock', (tester) async {
    const low = Product(
      id: 'p2',
      name: 'Battery',
      trackMode: TrackMode.quantity,
      salePrice: 900,
      qty: 2,
      lowStockThreshold: 2,
    );
    await tester.pumpWidget(
      _wrap(
        ProductCard(
          product: low,
          thumbUrl: null,
          outOfStockLabel: 'Out of stock',
          lowStockLabel: 'Low stock',
        ),
      ),
    );
    expect(find.text('Low stock'), findsOneWidget);
    expect(find.text('Out of stock'), findsNothing);
  });

  testWidgets('ProductCard flags out of stock', (tester) async {
    const out = Product(
      id: 'p3',
      name: 'Charging port',
      trackMode: TrackMode.quantity,
      salePrice: 350,
      qty: 0,
      lowStockThreshold: 0,
    );
    await tester.pumpWidget(
      _wrap(
        ProductCard(
          product: out,
          thumbUrl: null,
          outOfStockLabel: 'Out of stock',
          lowStockLabel: 'Low stock',
        ),
      ),
    );
    expect(find.text('Out of stock'), findsOneWidget);
    expect(find.text('Low stock'), findsNothing);
  });
}
