import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shopstock/core/connectivity_provider.dart';
import 'package:shopstock/core/models.dart';
import 'package:shopstock/core/theme.dart';
import 'package:shopstock/features/inventory/stock_lookup_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopstock/features/auth/auth_providers.dart';
import 'package:shopstock/features/customers/customer_providers.dart';
import 'package:shopstock/features/inventory/image_uploader.dart';
import 'package:shopstock/features/inventory/inventory_providers.dart';
import 'package:shopstock/features/sales/checkout_sheet.dart';
import 'package:shopstock/features/sales/offline_sale_queue.dart';
import 'package:shopstock/features/sales/sale_detail_screen.dart';
import 'package:shopstock/features/sales/sales_providers.dart';
import 'package:shopstock/l10n/gen/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _TestProfileNotifier extends AuthProfileNotifier {
  @override
  AppProfile? build() => const AppProfile(
    id: 'emp-1',
    fullName: 'Staff',
    role: UserRole.employee,
    active: true,
    username: 'staff',
  );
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
const _installment = PaymentMethod(
  id: 'pm-inst',
  name: 'Installment',
  isCredit: true,
  isInstallment: true,
);

class _FakeAdminCustomersController extends AdminCustomersController {
  _FakeAdminCustomersController(this.records);

  final List<CustomerRecord> records;

  @override
  Future<List<CustomerRecord>> build() async => records;
}

class _FakeCustomerRepository extends CustomerRepository {
  _FakeCustomerRepository()
    : super(
        SupabaseClient(
          'https://example.supabase.co',
          'test-anon-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      );

  String? updatedId;
  Map<String, dynamic>? updatedFields;

  @override
  Future<void> adminUpdateCustomer(
    String id,
    Map<String, dynamic> fields,
  ) async {
    updatedId = id;
    updatedFields = fields;
  }
}

Widget _wrap(Widget child, {List<Override> overrides = const []}) =>
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: ShopTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Consumer(
          builder: (context, ref, _) {
            // AppConnectivityFrame watches connectivity app-wide; mirror it so
            // the offline check in checkout sees a loaded value.
            ref.watch(connectivityProvider);
            return child;
          },
        ),
      ),
    );

Future<void> _pumpWizard(
  WidgetTester tester, {
  List<Product> products = const [],
  List<Category> categories = const [],
  List<CustomerPickerItem> customers = const [],
  List<TopBuyer> topBuyers = const [],
  List<PaymentMethod> methods = const [_cash, _credit],
  List<CustomerRecord> adminCustomers = const [],
  CustomerRepository? customerRepository,
  SalesRepository? salesRepository,
  bool admin = false,
  bool offline = false,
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
        employeeStockProvider.overrideWith((ref) async => products),
        categoriesProvider.overrideWith((ref) async => categories),
        productImageStorageProvider.overrideWithValue(_testStorage()),
        customerPickerProvider.overrideWith((ref) async => customers),
        topBuyersProvider.overrideWith((ref) async => topBuyers),
        paymentMethodsProvider.overrideWith((ref) async => methods),
        bestSellersProvider.overrideWith((ref) async => const <String, int>{}),
        if (admin)
          adminCustomersProvider.overrideWith(
            () => _FakeAdminCustomersController(adminCustomers),
          ),
        if (customerRepository != null)
          customerRepositoryProvider.overrideWithValue(customerRepository),
        if (salesRepository != null)
          salesRepositoryProvider.overrideWithValue(salesRepository),
        outboxAfterSyncProvider.overrideWithValue(() async {}),
        if (offline)
          connectivityProvider.overrideWith(
            (ref) => Stream.value(const [ConnectivityResult.none]),
          ),
      ],
    ),
  );
  await tester.pumpAndSettle();
}

Finder _hintField(String hint) => find.byWidgetPredicate(
  (w) => w is TextField && w.decoration?.hintText == hint,
);

Finder _labelField(String label) => find.byWidgetPredicate(
  (w) => w is TextField && w.decoration?.labelText == label,
);

Future<void> _addProduct(WidgetTester tester, String name) async {
  final finder = find.text(name).first;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
}

Future<void> _pickAdminCustomerByCnic(
  WidgetTester tester,
  String cnic,
  String name,
) async {
  final field = _hintField('Search by name, phone or CNIC').first;
  await tester.ensureVisible(field);
  await tester.enterText(field, cnic);
  await tester.pump();
  final tile = find.text(name).last;
  await tester.ensureVisible(tile);
  await tester.tap(tile);
  await tester.pumpAndSettle();
}

Future<void> _selectAdminInstallment(
  WidgetTester tester, {
  required String cnic,
  required String customerName,
}) async {
  await tester.ensureVisible(find.text('Installment'));
  await tester.tap(find.text('Installment'));
  await tester.pumpAndSettle();
  await _pickAdminCustomerByCnic(tester, cnic, customerName);
}

Finder _completeButton() => find.ancestor(
  of: find.textContaining('Complete sale'),
  matching: find.byType(FilledButton),
);

Future<void> _tapComplete(WidgetTester tester) async {
  final button = _completeButton();
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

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

  testWidgets('product picker only lists in-stock items and searches IMEI 2', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpWizard(
      tester,
      products: [
        const Product(
          id: 'p1',
          name: 'Samsung A12',
          trackMode: TrackMode.unit,
          imei: '111111',
          imei2: '222-333',
          salePrice: 25000,
          qty: 1,
          lowStockThreshold: 0,
        ),
        _product('p2', 'Sold Phone', qty: 0),
      ],
    );

    expect(find.text('Samsung A12'), findsOneWidget);
    expect(find.text('Sold Phone'), findsNothing);

    await tester.enterText(find.byType(TextField).first, '222333');
    await tester.pump();
    expect(find.text('Samsung A12'), findsOneWidget);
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

    final blocked = tester.widget<FilledButton>(_completeButton());
    expect(blocked.onPressed, isNull);
    expect(find.text('Pick a customer to record credit'), findsWidgets);

    // Pick a saved customer → unblocked.
    await tester.tap(find.text('Ahmed Raza'));
    await tester.pumpAndSettle();
    final unblocked = tester.widget<FilledButton>(_completeButton());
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
          employeeStockProvider.overrideWith(
            (ref) async => [_product('p1', 'Samsung A12 panel', price: 1200)],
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
          outboxAfterSyncProvider.overrideWithValue(() async {}),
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

  testWidgets('offline sale stays Pending and says it is waiting for internet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _RecordingSalesRepository(
      error: Exception('SocketException: Failed host lookup'),
    );
    await _pumpWizard(
      tester,
      offline: true,
      salesRepository: repo,
      products: [_product('p1', 'Samsung A12 panel', price: 1200)],
    );

    await _addProduct(tester, 'Samsung A12 panel');
    await tester.tap(find.text('Complete sale'));
    await tester.pumpAndSettle();

    expect(find.text('Sale saved. Waiting for internet.'), findsOneWidget);
    expect(repo.calls, 1);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(NewSaleWizard)),
    );
    final pending = container.read(offlineOutboxProvider).value;
    expect(pending?.sales, hasLength(1));
    expect(pending!.sales.single.status, QueuedSale.queuedPending);
    expect(pending.sales.single.items.single.productName, 'Samsung A12 panel');
    expect(pending.sales.single.clientRef, repo.lastCall!['clientRef']);
  });

  testWidgets('online sale waits in the outbox until the server accepts it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final gate = Completer<String>();
    final repo = _RecordingSalesRepository(gate: gate);
    await _pumpWizard(
      tester,
      salesRepository: repo,
      products: [_product('p1', 'Samsung A12 panel', price: 1200)],
    );

    await _addProduct(tester, 'Samsung A12 panel');
    await tester.tap(find.text('Complete sale'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Sale saved'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(NewSaleWizard)),
    );
    final pending = container.read(offlineOutboxProvider).value;
    expect(pending?.sales, hasLength(1));
    expect(repo.calls, 1);
    final clientRef = pending!.sales.single.clientRef;
    expect(repo.lastCall!['clientRef'], clientRef);

    gate.complete('sale-1');
    await tester.pumpAndSettle();

    expect(container.read(offlineOutboxProvider).value?.sales, isEmpty);
    expect(repo.calls, 1);
  });

  testWidgets('employee never sees the Installment payment method', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpWizard(
      tester,
      products: [_product('p1', 'Test Phone', price: 10000)],
      methods: const [_cash, _credit, _installment],
    );

    await tester.tap(find.text('Payment'));
    await tester.pumpAndSettle();
    expect(find.text('Udhaar (pay later)'), findsOneWidget);
    expect(find.text('Installment'), findsNothing);
  });

  testWidgets('admin sees Installment; Udhaar keeps plan fields hidden', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpWizard(
      tester,
      admin: true,
      products: [_product('p1', 'Test Phone', price: 10000)],
      methods: const [_cash, _credit, _installment],
    );

    expect(find.text('Installment'), findsOneWidget);

    await _addProduct(tester, 'Test Phone');
    await tester.ensureVisible(find.text('Udhaar (pay later)'));
    await tester.tap(find.text('Udhaar (pay later)'));
    await tester.pumpAndSettle();

    expect(find.text('Installment plan'), findsNothing);
    expect(find.text('Advance'), findsNothing);
    expect(find.text('Months'), findsNothing);
  });

  testWidgets(
    'Installment requires a saved customer with CNIC and searches by CNIC',
    (tester) async {
      tester.view.physicalSize = const Size(420, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpWizard(
        tester,
        admin: true,
        products: [_product('p1', 'Test Phone', price: 10000)],
        methods: const [_cash, _credit, _installment],
        customers: const [
          CustomerPickerItem(
            id: 'c1',
            name: 'Ahmed Raza',
            phone: '03001234567',
            cnic: '42101-1234567-1',
          ),
        ],
      );

      await _addProduct(tester, 'Test Phone');
      await tester.ensureVisible(find.text('Installment'));
      await tester.tap(find.text('Installment'));
      await tester.pumpAndSettle();

      expect(
        find.text('Choose a saved customer with a CNIC for Installment.'),
        findsWidgets,
      );
      expect(find.text('Choose customer'), findsOneWidget);
      final blocked = tester.widget<FilledButton>(_completeButton());
      expect(blocked.onPressed, isNull);

      // Search by normalized CNIC (spaces/dashes ignored).
      await _pickAdminCustomerByCnic(tester, '4210112345671', 'Ahmed Raza');

      expect(
        find.text('Choose a saved customer with a CNIC for Installment.'),
        findsNothing,
      );
      expect(find.text('Installment plan'), findsOneWidget);
      final unblocked = tester.widget<FilledButton>(_completeButton());
      expect(unblocked.onPressed, isNotNull);

      await _tapComplete(tester);
      expect(find.text('Please enter how many months.'), findsWidgets);

      final monthsField = _labelField('Months').first;
      await tester.ensureVisible(monthsField);
      await tester.enterText(monthsField, '3');
      await tester.pumpAndSettle();

      expect(find.text('Month 1'), findsOneWidget);
      expect(find.text('Month 3'), findsOneWidget);
      expect(
        find.text('Advance Rs 0 + 3 monthly payments = Rs 10,000'),
        findsOneWidget,
      );
    },
  );

  testWidgets('Installment month edit rebalances and sends schedule payload', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _RecordingSalesRepository();
    await _pumpWizard(
      tester,
      admin: true,
      salesRepository: repo,
      products: [_product('p1', 'Test Phone', price: 10000)],
      methods: const [_cash, _credit, _installment],
      customers: const [
        CustomerPickerItem(
          id: 'c1',
          name: 'Ahmed Raza',
          phone: '03001234567',
          cnic: '4210112345671',
        ),
      ],
    );

    await _addProduct(tester, 'Test Phone');
    await _selectAdminInstallment(
      tester,
      cnic: '4210112345671',
      customerName: 'Ahmed Raza',
    );

    final advanceField = _labelField('Advance').first;
    await tester.ensureVisible(advanceField);
    await tester.enterText(advanceField, '1000');
    await tester.pumpAndSettle();
    expect(find.text('Advance paid with'), findsOneWidget);

    final monthsField = _labelField('Months').first;
    await tester.ensureVisible(monthsField);
    await tester.enterText(monthsField, '3');
    await tester.pumpAndSettle();

    expect(find.text('Rs 3,000'), findsNWidgets(3));

    final month1 = find.text('Month 1');
    await tester.ensureVisible(month1);
    await tester.tap(month1);
    await tester.pumpAndSettle();

    expect(find.text('Change month 1'), findsOneWidget);
    final amountField = _labelField('Amount').first;
    await tester.enterText(amountField, '4000');
    await tester.tap(find.widgetWithText(FilledButton, 'Update month'));
    await tester.pumpAndSettle();

    // 9000 financed, month 1 becomes 4000, the other two split 2500 each.
    expect(find.text('Rs 4,000'), findsWidgets);
    expect(find.text('Rs 2,500'), findsNWidgets(2));
    expect(find.text('Reset to equal split'), findsOneWidget);

    await _tapComplete(tester);

    expect(repo.lastCall, isNotNull);
    expect(repo.lastCall!['paymentMethodId'], 'pm-inst');
    expect(repo.lastCall!['customerId'], 'c1');
    expect(repo.lastCall!['downPayment'], 1000.0);
    expect(repo.lastCall!['downPaymentMethodId'], 'pm-cash');
    expect(repo.lastCall!['emiMonths'], 3);
    expect(repo.lastCall!['emiFirstDue'], isNotNull);
    expect(repo.lastCall!['installmentAmounts'], [4000.0, 2500.0, 2500.0]);
  });

  testWidgets('changing months resets an edited schedule to equal split', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpWizard(
      tester,
      admin: true,
      products: [_product('p1', 'Test Phone', price: 10000)],
      methods: const [_cash, _credit, _installment],
      customers: const [
        CustomerPickerItem(
          id: 'c1',
          name: 'Ahmed Raza',
          phone: '03001234567',
          cnic: '4210112345671',
        ),
      ],
    );

    await _addProduct(tester, 'Test Phone');
    await _selectAdminInstallment(
      tester,
      cnic: '4210112345671',
      customerName: 'Ahmed Raza',
    );

    final monthsField = _labelField('Months').first;
    await tester.ensureVisible(monthsField);
    await tester.enterText(monthsField, '3');
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Month 1'));
    await tester.tap(find.text('Month 1'));
    await tester.pumpAndSettle();
    await tester.enterText(_labelField('Amount').first, '4000');
    await tester.tap(find.widgetWithText(FilledButton, 'Update month'));
    await tester.pumpAndSettle();
    expect(find.text('Reset to equal split'), findsOneWidget);

    await tester.ensureVisible(find.text('6').first);
    await tester.tap(find.text('6').first);
    await tester.pumpAndSettle();

    expect(find.text('Month 6'), findsOneWidget);
    expect(find.text('Reset to equal split'), findsNothing);
    expect(find.text('Schedule reset'), findsOneWidget);
  });

  testWidgets('Installment Add CNIC flow updates the selected customer', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final customerRepo = _FakeCustomerRepository();
    final now = DateTime.utc(2026, 12, 20);
    await _pumpWizard(
      tester,
      admin: true,
      customerRepository: customerRepo,
      adminCustomers: [
        CustomerRecord(
          id: 'c1',
          name: 'Bilal',
          phone: '03009876543',
          createdAt: now,
          updatedAt: now,
        ),
      ],
      products: [_product('p1', 'Test Phone', price: 10000)],
      methods: const [_cash, _credit, _installment],
      customers: const [
        CustomerPickerItem(
          id: 'c1',
          name: 'Bilal',
          phone: '03009876543',
        ),
      ],
      topBuyers: const [
        TopBuyer(
          id: 'c1',
          name: 'Bilal',
          phone: '03009876543',
          saleCount: 2,
        ),
      ],
    );

    await _addProduct(tester, 'Test Phone');
    await tester.ensureVisible(find.text('Installment'));
    await tester.tap(find.text('Installment'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bilal').last);
    await tester.pumpAndSettle();

    expect(
      find.text('This customer needs a CNIC for Installment.'),
      findsOneWidget,
    );
    expect(find.text('Add CNIC'), findsOneWidget);
    final blocked = tester.widget<FilledButton>(_completeButton());
    expect(blocked.onPressed, isNull);

    await tester.ensureVisible(find.text('Add CNIC'));
    await tester.tap(find.text('Add CNIC'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    final cnicField = find
        .descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        )
        .at(1);
    await tester.enterText(cnicField, '42101-1234567-1');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(customerRepo.updatedId, 'c1');
    expect(customerRepo.updatedFields?['cnic'], '4210112345671');
    expect(
      find.text('This customer needs a CNIC for Installment.'),
      findsNothing,
    );
    expect(find.text('Installment plan'), findsOneWidget);
    final unblocked = tester.widget<FilledButton>(_completeButton());
    expect(unblocked.onPressed, isNotNull);
  });

  testWidgets('sale detail shows the installment plan summary and link', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final plan = EmiPlan(
      id: 'pl1',
      saleId: 's1',
      customerId: 'c1',
      totalPrice: 10000,
      downPayment: 1000,
      downPaymentMethodName: 'Cash',
      financedAmount: 9000,
      months: 3,
      firstDueDate: DateTime.utc(2027, 1, 15),
      status: 'active',
      createdAt: DateTime.utc(2026, 12, 20),
      installments: [
        Installment(
          id: 'i1',
          planId: 'pl1',
          seq: 1,
          dueDate: DateTime.utc(2027, 1, 15),
          amount: 3000,
          paidAmount: 1000,
          paidDate: DateTime.utc(2027, 1, 10),
        ),
        Installment(
          id: 'i2',
          planId: 'pl1',
          seq: 2,
          dueDate: DateTime.utc(2027, 2, 15),
          amount: 3000,
        ),
        Installment(
          id: 'i3',
          planId: 'pl1',
          seq: 3,
          dueDate: DateTime.utc(2027, 3, 15),
          amount: 3000,
        ),
      ],
    );
    final sale = SaleDetail(
      id: 's1',
      createdAt: DateTime.utc(2026, 12, 20, 10),
      total: 10000,
      voided: false,
      paymentMethodName: 'Installment',
      paymentMethodId: 'pm-inst',
      paymentMethodIsInstallment: true,
      onCredit: true,
      lines: const [],
      soldByName: 'Owner',
      customerName: 'Ahmed Raza',
      customerId: 'c1',
      downPayment: 1000,
      plan: plan,
    );

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(body: SaleDetailBody(sale: sale, admin: true)),
        ),
        GoRoute(
          path: '/installments/:id',
          builder: (_, state) =>
              Scaffold(body: Text('PLAN ${state.pathParameters['id']}')),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authProfileProvider.overrideWith(_AdminProfileNotifier.new)],
        child: MaterialApp.router(
          theme: ShopTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Payment plan'), findsOneWidget);
    expect(find.text('To pay in monthly payments'), findsOneWidget);
    expect(find.text('Rs 9,000'), findsOneWidget);
    expect(find.text('Remaining'), findsOneWidget);
    expect(find.text('Rs 8,000'), findsOneWidget);
    expect(find.text('Installment plan'), findsNWidgets(2));

    final open = find.text('Open');
    await tester.ensureVisible(open);
    await tester.tap(open);
    await tester.pumpAndSettle();
    expect(find.text('PLAN pl1'), findsOneWidget);
  });
}

class _RecordingSalesRepository extends SalesRepository {
  _RecordingSalesRepository({this.record, this.gate, this.error})
    : super(
        SupabaseClient(
          'https://example.supabase.co',
          'test-anon-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      );

  final void Function(List<Map<String, dynamic>> items)? record;
  final Completer<String>? gate;
  final Object? error;
  Map<String, dynamic>? lastCall;
  int calls = 0;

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
    List<double>? installmentAmounts,
  }) async {
    calls++;
    lastCall = {
      'clientRef': clientRef,
      'paymentMethodId': paymentMethodId,
      'items': items,
      'customerId': customerId,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'note': note,
      'nextReminderDate': nextReminderDate,
      'reminderNote': reminderNote,
      'downPayment': downPayment,
      'downPaymentMethodId': downPaymentMethodId,
      'emiMonths': emiMonths,
      'emiFirstDue': emiFirstDue,
      'installmentAmounts': installmentAmounts,
    };
    record?.call(items);
    if (error != null) throw error!;
    if (gate != null) return gate!.future;
    return 'sale-1';
  }
}
