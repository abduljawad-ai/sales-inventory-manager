import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/core/models.dart';
import 'package:shopstock/core/theme.dart';
import 'package:shopstock/features/auth/auth_providers.dart';
import 'package:shopstock/features/inventory/image_uploader.dart';
import 'package:shopstock/features/inventory/inventory_providers.dart';
import 'package:shopstock/features/sales/checkout_sheet.dart';
import 'package:shopstock/features/sales/sales_providers.dart';
import 'package:shopstock/l10n/gen/app_localizations.dart';
import 'package:shopstock/shared/widgets/product_card.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _TestProfileNotifier extends AuthProfileNotifier {
  @override
  AppProfile? build() => null;
}

class _FakeStockController extends StockController {
  _FakeStockController(this.products);

  final List<Product> products;

  @override
  Future<List<Product>> build() async => products;
}

ProductImageStorage _testStorage() => ProductImageStorage(
  SupabaseClient(
    'https://example.supabase.co',
    'test-anon-key',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  ),
);

Product _product(String id, String name, {double price = 100, int qty = 5}) =>
    Product(
      id: id,
      name: name,
      trackMode: TrackMode.quantity,
      salePrice: price,
      qty: qty,
      lowStockThreshold: 2,
    );

Widget _wrap(Widget child, {List<Override> overrides = const []}) =>
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: ShopTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    );

Future<void> _pumpWizard(
  WidgetTester tester, {
  List<Product> products = const [],
  List<Category> categories = const [],
}) async {
  await tester.pumpWidget(
    _wrap(
      const Scaffold(body: NewSaleWizard()),
      overrides: [
        authProfileProvider.overrideWith(_TestProfileNotifier.new),
        stockControllerProvider.overrideWith(
          () => _FakeStockController(products),
        ),
        categoriesProvider.overrideWith((ref) async => categories),
        productImageStorageProvider.overrideWithValue(_testStorage()),
      ],
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('wizard shows products as tap-to-add cards and counts the cart', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpWizard(
      tester,
      products: [
        _product('p1', 'Samsung A12 panel', price: 1200),
        _product('p2', 'Type-C port', price: 300),
      ],
      categories: const [Category(id: 'c1', name: 'Screens', sortOrder: 0)],
    );

    // Step 1 labels and both products visible.
    expect(find.text('Add items'), findsOneWidget);
    expect(find.text('Review sale'), findsOneWidget);
    expect(find.byType(ProductCard), findsNWidgets(2));
    expect(find.text('Samsung A12 panel'), findsOneWidget);
    expect(find.text('Type-C port'), findsOneWidget);

    // Tap to add — cart bar counts 1 and shows the total.
    await tester.tap(find.text('Samsung A12 panel'));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Rs 1,200'), findsWidgets);

    // Tap again to make it 2 — the cart total is now unique to the cart bar.
    await tester.tap(find.text('Samsung A12 panel'));
    await tester.pump();
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Rs 2,400'), findsOneWidget);
  });

  testWidgets('wizard filters by search and category', (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpWizard(
      tester,
      products: [
        _product('p1', 'Samsung A12 panel'),
        _product('p2', 'Type-C port'),
      ],
      categories: const [Category(id: 'c1', name: 'Screens', sortOrder: 0)],
    );

    // Search narrows to the panel only.
    await tester.enterText(find.byType(TextField).first, 'A12');
    await tester.pump();
    expect(find.byType(ProductCard), findsOneWidget);
    expect(find.text('Samsung A12 panel'), findsOneWidget);
    expect(find.text('Type-C port'), findsNothing);

    // Clear search.
    await tester.tap(find.byTooltip('Delete'));
    await tester.pump();
    expect(find.byType(ProductCard), findsNWidgets(2));

    // Category filter: no product is in 'Screens', so nothing matches.
    await tester.tap(find.text('Screens'));
    await tester.pump();
    expect(find.byType(ProductCard), findsNothing);
    expect(find.text('No products match your search.'), findsOneWidget);
  });

  testWidgets('wizard review step lists items, keeps state on back, and confirms', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var recorded = <Map<String, dynamic>>[];
    final sales = _RecordingSalesRepository(record: (items) => recorded = items);

    await tester.pumpWidget(
      _wrap(
        const Scaffold(body: NewSaleWizard()),
        overrides: [
          authProfileProvider.overrideWith(_TestProfileNotifier.new),
          stockControllerProvider.overrideWith(
            () => _FakeStockController([
              _product('p1', 'Samsung A12 panel', price: 1200),
            ]),
          ),
          categoriesProvider.overrideWith((ref) async => const <Category>[]),
          productImageStorageProvider.overrideWithValue(_testStorage()),
          salesRepositoryProvider.overrideWithValue(sales),
          paymentMethodsProvider.overrideWith(
            (ref) async => const [
              PaymentMethod(id: 'pm-cash', name: 'Cash', isCredit: false),
            ],
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    // Add one product, go to review.
    await tester.tap(find.text('Samsung A12 panel'));
    await tester.pump();
    await tester.tap(find.text('Review sale (1)'));
    await tester.pumpAndSettle();

    // Review shows the item with qty/price and the confirm button.
    expect(find.text('Samsung A12 panel'), findsOneWidget);
    expect(find.text('Confirm sale · Rs 1,200'), findsOneWidget);

    // Back to items keeps the cart, then forward again keeps review state.
    await tester.tap(find.byTooltip('Back to items'));
    await tester.pumpAndSettle();
    expect(find.text('Add items'), findsOneWidget);
    expect(find.text('2'), findsNothing);

    await tester.tap(find.text('Review sale (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm sale · Rs 1,200'), findsOneWidget);

    // Confirm sends the item with the product id and qty.
    await tester.tap(find.text('Confirm sale · Rs 1,200'));
    await tester.pumpAndSettle();

    expect(recorded, hasLength(1));
    expect(recorded.single['product_id'], 'p1');
    expect(recorded.single['qty'], 1);
    expect(recorded.single['unit_price'], 1200);
  });
}

class _RecordingSalesRepository extends SalesRepository {
  _RecordingSalesRepository({required this.record})
    : super(
        SupabaseClient(
          'https://example.supabase.co',
          'test-anon-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      );

  final void Function(List<Map<String, dynamic>> items) record;

  @override
  Future<String> recordSale({
    required String clientRef,
    required String paymentMethodId,
    required List<Map<String, dynamic>> items,
    String? customerId,
    String? customerName,
    String? customerPhone,
    String? note,
    String? nextReminderDate,
    String? reminderNote,
    double downPayment = 0,
    String? downPaymentMethodId,
    int? emiMonths,
    String? emiFirstDue,
  }) async {
    record(items);
    return 'sale-1';
  }
}
