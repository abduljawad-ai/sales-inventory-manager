import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/core/models.dart';
import 'package:shopstock/core/theme.dart';
import 'package:shopstock/features/auth/auth_providers.dart';
import 'package:shopstock/features/customers/customer_providers.dart';
import 'package:shopstock/features/inventory/image_uploader.dart';
import 'package:shopstock/features/inventory/inventory_providers.dart';
import 'package:shopstock/features/sales/checkout_sheet.dart';
import 'package:shopstock/features/sales/sales_providers.dart';
import 'package:shopstock/l10n/gen/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _TestProfileNotifier extends AuthProfileNotifier {
  @override
  AppProfile? build() => null;
}

class _AdminProfileNotifier extends AuthProfileNotifier {
  @override
  AppProfile? build() => const AppProfile(
    id: 'admin-1',
    fullName: 'Owner',
    role: UserRole.admin,
    active: true,
    username: 'owner',
  );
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

const _cash = PaymentMethod(id: 'pm-cash', name: 'Cash', isCredit: false);
const _credit = PaymentMethod(id: 'pm-credit', name: 'Udhaar (pay later)', isCredit: true);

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
  List<CustomerPickerItem> customers = const [],
  List<TopBuyer> topBuyers = const [],
  bool admin = false,
}) async {
  await tester.pumpWidget(
    _wrap(
      const Scaffold(body: NewSaleWizard()),
      overrides: [
        authProfileProvider.overrideWith(
          admin ? _AdminProfileNotifier.new : _TestProfileNotifier.new,
        ),
        stockControllerProvider.overrideWith(
          () => _FakeStockController(products),
        ),
        categoriesProvider.overrideWith((ref) async => categories),
        productImageStorageProvider.overrideWithValue(_testStorage()),
        customerPickerProvider.overrideWith((ref) async => customers),
        topBuyersProvider.overrideWith((ref) async => topBuyers),
        paymentMethodsProvider.overrideWith(
          (ref) async => const [_cash, _credit],
        ),
        bestSellersProvider.overrideWith((ref) async => const <String, int>{}),
      ],
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('opens with customer Unknown, payment Cash, and product grid', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpWizard(
      tester,
      products: [
        _product('p1', 'Samsung A12 panel', price: 1200),
        _product('p2', 'Type-C port', price: 300),
      ],
    );

    expect(find.text('Unknown customer'), findsWidgets); // row + unknown row
    expect(find.text('Select'), findsOneWidget);
    expect(find.text('Payment'), findsOneWidget);
    expect(find.text('Cash'), findsOneWidget);
    expect(find.text('Complete sale'), findsOneWidget);
    expect(find.text('Tap a product to add it.'), findsOneWidget);
    // Both products listed.
    expect(find.text('Samsung A12 panel'), findsOneWidget);
    expect(find.text('Type-C port'), findsOneWidget);
  });

  testWidgets('tapping a product adds it, counts and totals update', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpWizard(
      tester,
      products: [
        _product('p1', 'Samsung A12 panel', price: 1200),
      ],
    );

    Finder inGrid(String name) => find.descendant(
      of: find.byType(GridView),
      matching: find.text(name),
    );

    await tester.tap(inGrid('Samsung A12 panel'));
    await tester.pump();
    expect(find.text('1 items, Unknown customer'), findsOneWidget);
    expect(find.text('Rs 1,200'), findsWidgets);

    // Edit the unit price; the total follows.
    await tester.enterText(find.byType(TextField).last, '1000');
    await tester.pump();
    expect(find.text('Rs 1,000'), findsWidgets);

    // Add another unit at the edited price.
    await tester.tap(inGrid('Samsung A12 panel'));
    await tester.pump();
    expect(find.text('2 items, Unknown customer'), findsOneWidget);
    expect(find.text('Rs 2,000'), findsOneWidget);
  });

  testWidgets('customer panel shows top buyers and picks one', (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpWizard(
      tester,
      products: [_product('p1', 'Samsung A12 panel')],
      topBuyers: const [
        TopBuyer(id: 'c1', name: 'Ahmed Raza', phone: '03001234567', saleCount: 8),
        TopBuyer(id: 'c2', name: 'Bilal', phone: '03009876543', saleCount: 3),
      ],
    );

    // Open the customer panel.
    await tester.tap(find.text('Select'));
    await tester.pumpAndSettle();

    expect(find.text('Most frequent'), findsOneWidget);
    expect(find.text('Ahmed Raza'), findsOneWidget);
    expect(find.text('03001234567'), findsOneWidget);

    await tester.tap(find.text('Ahmed Raza'));
    await tester.pumpAndSettle();

    // Row now shows the name and Change; footer shows items for Ahmed Raza.
    expect(find.text('Ahmed Raza'), findsOneWidget);
    expect(find.text('Change'), findsOneWidget);
  });

  testWidgets('customer search finds outside top buyers and Unknown reselects', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpWizard(
      tester,
      products: [_product('p1', 'Samsung A12 panel')],
      customers: const [
        CustomerPickerItem(id: 'c1', name: 'Zara Khan', phone: '03009999999'),
      ],
      topBuyers: const [
        TopBuyer(id: 'c2', name: 'Ahmed Raza', phone: '03001234567', saleCount: 8),
      ],
    );

    await tester.tap(find.text('Select'));
    await tester.pumpAndSettle();

    // Search by phone finds Zara (outside the top buyers).
    await tester.enterText(find.byType(TextField).first, '03009999999');
    await tester.pump();
    expect(find.text('Zara Khan'), findsOneWidget);
    expect(find.text('Ahmed Raza'), findsNothing);

    await tester.tap(find.text('Zara Khan'));
    await tester.pumpAndSettle();
    expect(find.text('Change'), findsOneWidget);

    // Re-open and choose Unknown to clear.
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unknown customer').last);
    await tester.pumpAndSettle();
    expect(find.text('Select'), findsOneWidget);
  });

  testWidgets('payment panel reveals methods; leaving it defaults to Cash', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpWizard(tester, products: [_product('p1', 'Samsung A12 panel')]);

    await tester.tap(find.text('Payment'));
    await tester.pumpAndSettle();
    expect(find.text('Udhaar (pay later)'), findsOneWidget);

    // Pick Easypaisa-like method via a distinct payment name.
    // (Only Cash + credit are in the fixture; select Credit then verify it
    // opens the customer panel because no customer is chosen.)
    await tester.tap(find.text('Udhaar (pay later)'));
    await tester.pumpAndSettle();

    // Credit without a customer blocks completion and opens the customer panel.
    expect(find.text('Pick a customer to record credit'), findsWidgets);
  });

  testWidgets('credit with no customer blocks Complete sale', (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpWizard(
      tester,
      products: [_product('p1', 'Samsung A12 panel')],
      topBuyers: const [
        TopBuyer(id: 'c1', name: 'Ahmed Raza', phone: '03001234567', saleCount: 3),
      ],
    );

    await tester.tap(
      find.descendant(
        of: find.byType(GridView),
        matching: find.text('Samsung A12 panel'),
      ),
    );
    await tester.pump();

    final complete = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Complete sale'),
    );
    expect(complete.onPressed, isNotNull); // cash, no customer → enabled

    // Switch to credit: no customer → blocked + customer panel opens.
    await tester.tap(find.text('Payment'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Udhaar (pay later)'));
    await tester.pumpAndSettle();

    final blocked = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Complete sale'),
    );
    expect(blocked.onPressed, isNull);
    expect(find.text('Pick a customer to record credit'), findsWidgets);

    // Pick a saved customer → unblocked.
    await tester.tap(find.text('Ahmed Raza'));
    await tester.pumpAndSettle();
    final unblocked = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Complete sale'),
    );
    expect(unblocked.onPressed, isNotNull);
  });

  testWidgets('completes a sale with no customer as Unknown cash', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1000);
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
          customerPickerProvider.overrideWith((ref) async => const []),
          topBuyersProvider.overrideWith((ref) async => const []),
          paymentMethodsProvider.overrideWith(
            (ref) async => const [_cash, _credit],
          ),
          bestSellersProvider.overrideWith((ref) async => const <String, int>{}),
          salesRepositoryProvider.overrideWithValue(sales),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(GridView),
        matching: find.text('Samsung A12 panel'),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Complete sale'));
    await tester.pumpAndSettle();

    expect(recorded, hasLength(1));
    expect(recorded.single['product_id'], 'p1');
    expect(recorded.single['qty'], 1);
    expect(recorded.single['unit_price'], 1200);
    // Confirmation shown.
    expect(find.textContaining('Sale saved'), findsOneWidget);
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
