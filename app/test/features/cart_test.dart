import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/core/models.dart';
import 'package:shopstock/features/auth/auth_providers.dart';
import 'package:shopstock/features/sales/sales_providers.dart';

class _TestProfileNotifier extends AuthProfileNotifier {
  @override
  AppProfile? build() => null;
}

Product _product(String id, double price, {int qty = 5}) => Product(
      id: id,
      name: 'Product $id',
      trackMode: TrackMode.quantity,
      salePrice: price,
      qty: qty,
      lowStockThreshold: 2,
    );

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer(
      overrides: [authProfileProvider.overrideWith(_TestProfileNotifier.new)],
    );
    addTearDown(container.dispose);
  });

  test('add starts at list price and merges the same product', () {
    final notifier = container.read(cartProvider.notifier);
    final p1 = _product('1', 4500);
    notifier.add(p1);
    notifier.add(p1);

    final cart = container.read(cartProvider);
    expect(cart.lines, hasLength(1));
    expect(cart.lines.single.qty, 2);
    expect(cart.itemCount, 2);
    expect(cart.total, 9000);
    expect(notifier.qtyInCart('1'), 2);
  });

  test('different products add separately and total their lines', () {
    final notifier = container.read(cartProvider.notifier);
    notifier.add(_product('1', 1200));
    notifier.add(_product('2', 800));
    notifier.setQty('2', 3);
    notifier.setUnitPrice('1', 1000);

    final cart = container.read(cartProvider);
    expect(cart.itemCount, 4);
    expect(cart.total, 1000 + 800 * 3);
  });

  test('quantity zero or less removes the line', () {
    final notifier = container.read(cartProvider.notifier);
    notifier.add(_product('1', 1200));
    notifier.setQty('1', 0);
    expect(container.read(cartProvider).isEmpty, isTrue);
  });

  test('remove and clear empty the cart', () {
    final notifier = container.read(cartProvider.notifier);
    notifier.add(_product('1', 1200));
    notifier.add(_product('2', 800));
    notifier.remove('1');
    expect(container.read(cartProvider).lines.map((l) => l.product.id), ['2']);
    notifier.clear();
    expect(container.read(cartProvider).isEmpty, isTrue);
  });
}
