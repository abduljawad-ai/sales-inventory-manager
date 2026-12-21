import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/core/models.dart';
import 'package:shopstock/core/theme.dart';
import 'package:shopstock/features/inventory/image_uploader.dart';
import 'package:shopstock/features/inventory/inventory_providers.dart';
import 'package:shopstock/features/inventory/stock_lookup_providers.dart';
import 'package:shopstock/features/inventory/stock_lookup_screen.dart';
import 'package:shopstock/features/inventory/stock_screen.dart';
import 'package:shopstock/features/phones/buy_phone_screen.dart';
import 'package:shopstock/features/phones/phone_fields.dart';
import 'package:shopstock/features/phones/phone_form_screen.dart';
import 'package:shopstock/features/phones/phone_history_screen.dart';
import 'package:shopstock/features/phones/phone_providers.dart';
import 'package:shopstock/features/phones/phones_screen.dart';
import 'package:shopstock/l10n/gen/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeStockController extends StockController {
  _FakeStockController(this.products);

  final List<Product> products;

  @override
  Future<List<Product>> build() async => products;
}

Product _phone(
  String id,
  String name, {
  required String imei,
  String? imei2,
  int qty = 1,
  double price = 25000,
  double? cost,
}) => Product(
  id: id,
  name: name,
  trackMode: TrackMode.unit,
  imei: imei,
  imei2: imei2,
  salePrice: price,
  costPrice: cost,
  qty: qty,
  lowStockThreshold: 0,
);

Product _item(String id, String name, {int qty = 5}) => Product(
  id: id,
  name: name,
  trackMode: TrackMode.quantity,
  salePrice: 500,
  qty: qty,
  lowStockThreshold: 2,
);

ProductImageStorage _testStorage() => ProductImageStorage(
  SupabaseClient(
    'https://example.supabase.co',
    'test-anon-key',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  ),
);

Widget _wrap(Widget child, {List<Override> overrides = const []}) =>
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: ShopTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      ),
    );

void _desktop(WidgetTester tester) {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('Phones list hides sold phones until Show sold phones is on', (
    tester,
  ) async {
    _desktop(tester);
    final products = [
      _phone('p1', 'Samsung A12', imei: '111111', imei2: '999-888'),
      _phone('p2', 'iPhone 13', imei: '222222', qty: 0),
    ];
    await tester.pumpWidget(
      _wrap(
        const PhonesScreen(),
        overrides: [
          stockControllerProvider.overrideWith(
            () => _FakeStockController(products),
          ),
          productImageStorageProvider.overrideWithValue(_testStorage()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Samsung A12'), findsOneWidget);
    expect(find.text('iPhone 13'), findsNothing);

    await tester.tap(find.text('Show sold phones'));
    await tester.pumpAndSettle();
    expect(find.text('iPhone 13'), findsOneWidget);

    // Search matches IMEI 2 with or without dashes.
    await tester.enterText(find.byType(TextField), '999888');
    await tester.pumpAndSettle();
    expect(find.text('Samsung A12'), findsOneWidget);
    expect(find.text('iPhone 13'), findsNothing);
  });

  testWidgets('Phone form shares the IMEI pair validation rules', (
    tester,
  ) async {
    _desktop(tester);
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(validatePhoneImeis('', '', l10n), l10n.phoneImeiRequired);
    expect(validatePhoneImeis('123', '', l10n), isNull);
    expect(validatePhoneImeis('', '456', l10n), isNull);
    expect(validatePhoneImeis('12-3', '123', l10n), l10n.phoneImeiDifferent);

    await tester.pumpWidget(
      _wrap(
        const PhoneFormScreen(),
        overrides: [
          productImageStorageProvider.overrideWithValue(_testStorage()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save').first);
    await tester.pumpAndSettle();
    expect(find.text(l10n.phoneNameRequired), findsOneWidget);
    expect(find.text(l10n.phoneImeiRequired), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Samsung A12');
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(1), '12345');
    await tester.enterText(fields.at(2), '123-45');
    await tester.tap(find.text('Save').first);
    await tester.pumpAndSettle();
    expect(find.text(l10n.phoneImeiDifferent), findsOneWidget);
  });

  testWidgets('Buy phone requires seller contact, phone name and IMEI', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final l10n = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      _wrap(
        const BuyPhoneScreen(),
        overrides: [
          categoriesProvider.overrideWith((ref) async => const <Category>[]),
          productImageStorageProvider.overrideWithValue(_testStorage()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(l10n.saveButton).first);
    await tester.pumpAndSettle();
    expect(find.text(l10n.buySellerNameRequired), findsOneWidget);
    expect(find.text(l10n.phoneNameRequired), findsOneWidget);
    expect(find.text(l10n.phoneImeiRequired), findsOneWidget);
    expect(find.text(l10n.phoneBuyingPriceRequired), findsOneWidget);
    expect(find.text(l10n.buySellerContactRequired), findsOneWidget);
  });

  testWidgets('Inventory keeps phones and hides out-of-stock by default', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final products = [
      _phone('p1', 'Samsung A12', imei: '111111'),
      _phone('p2', 'Sold Phone', imei: '222222', qty: 0),
      _item('p3', 'Charger'),
    ];
    await tester.pumpWidget(
      _wrap(
        const StockScreen(),
        overrides: [
          stockControllerProvider.overrideWith(
            () => _FakeStockController(products),
          ),
          categoriesProvider.overrideWith((ref) async => const <Category>[]),
          productImageStorageProvider.overrideWithValue(_testStorage()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Samsung A12'), findsOneWidget);
    expect(find.text('Charger'), findsOneWidget);
    expect(find.text('Sold Phone'), findsNothing);

    await tester.tap(find.text('Show all'));
    await tester.pumpAndSettle();
    expect(find.text('Sold Phone'), findsOneWidget);
  });

  testWidgets('Stock lookup hides out-of-stock behind its toggle', (
    tester,
  ) async {
    _desktop(tester);
    final products = [
      _phone('p1', 'Samsung A12', imei: '111111'),
      _phone('p2', 'Sold Phone', imei: '222222', qty: 0),
    ];
    await tester.pumpWidget(
      _wrap(
        const StockLookupScreen(),
        overrides: [
          employeeStockProvider.overrideWith((ref) async => products),
          categoriesProvider.overrideWith((ref) async => const <Category>[]),
          productImageStorageProvider.overrideWithValue(_testStorage()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Samsung A12'), findsOneWidget);
    expect(find.text('Sold Phone'), findsNothing);

    await tester.tap(find.text('Show out of stock'));
    await tester.pumpAndSettle();
    expect(find.text('Sold Phone'), findsOneWidget);
  });

  testWidgets('Phone history shows both IMEIs, totals and links', (
    tester,
  ) async {
    _desktop(tester);
    final phone = _phone(
      'p1',
      'Samsung A12',
      imei: '111111',
      imei2: '222222',
      cost: 18000,
    );
    final history = PhoneHistory(
      product: phone,
      events: [
        PhoneHistoryEvent(
          id: 'e1',
          kind: PhoneEventKind.purchase,
          date: DateTime(2026, 1, 1),
          amount: 18000,
          purchaseKind: 'buyback',
          sellerName: 'Ali',
          customerId: 'c1',
        ),
        PhoneHistoryEvent(
          id: 'e2',
          kind: PhoneEventKind.sale,
          date: DateTime(2026, 1, 2),
          amount: 25000,
          buyerName: 'Sara',
          customerId: 'c2',
          saleId: 's1',
          unitCost: 18000,
          paymentMethodName: 'Cash',
        ),
      ],
    );

    await tester.pumpWidget(
      _wrap(
        const PhoneHistoryScreen(productId: 'p1'),
        overrides: [
          phoneHistoryProvider('p1').overrideWith((ref) async => history),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('111111'), findsOneWidget);
    expect(find.text('222222'), findsOneWidget);
    expect(find.text('Times bought'), findsOneWidget);
    expect(find.text('Times sold'), findsOneWidget);
    expect(find.text('Total profit'), findsOneWidget);
    expect(find.text('Rs 7,000'), findsOneWidget); // 25000 - 18000
    expect(find.byTooltip('Edit'), findsOneWidget);
    expect(find.byTooltip('Customer profile'), findsNWidgets(2));
    expect(find.byTooltip('View sale'), findsOneWidget);
  });
}
