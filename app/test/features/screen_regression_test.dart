import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/core/models.dart';
import 'package:shopstock/core/theme.dart';
import 'package:shopstock/features/auth/auth_providers.dart';
import 'package:shopstock/features/inventory/image_uploader.dart';
import 'package:shopstock/features/inventory/inventory_providers.dart';
import 'package:shopstock/features/inventory/stock_lookup_providers.dart';
import 'package:shopstock/features/phones/phone_history_screen.dart';
import 'package:shopstock/features/sales/my_sales_screen.dart';
import 'package:shopstock/features/sales/offline_sale_queue.dart';
import 'package:shopstock/features/sales/sale_detail_screen.dart';
import 'package:shopstock/features/sales/sales_providers.dart';
import 'package:shopstock/features/sales/sell_screen.dart';
import 'package:shopstock/l10n/gen/app_localizations.dart';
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

class _FakeMySalesController extends MySalesController {
  _FakeMySalesController(this.sales);

  final List<SaleSummary> sales;

  @override
  Future<List<SaleSummary>> build() async => sales;
}

class _FakeOfflineQueueController extends OfflineOutboxController {
  _FakeOfflineQueueController(this.items);

  final List<QueuedSale> items;

  @override
  Future<OutboxState> build() async => OutboxState(sales: items);
}

Product _product(String id, String name, {double price = 100, int qty = 5}) =>
    Product(
      id: id,
      name: name,
      trackMode: TrackMode.quantity,
      salePrice: price,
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

void main() {
  testWidgets('phone history tells empty stock apart from empty search', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const PhoneHistoryScreen(),
        overrides: [
          stockControllerProvider.overrideWith(
            () => _FakeStockController(const []),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No used phones yet.'), findsOneWidget);
    expect(find.text('No phones match your search.'), findsNothing);

    await tester.enterText(find.byType(TextField), 'iphone');
    await tester.pump();

    expect(find.text('No phones match your search.'), findsOneWidget);
    expect(find.text('No used phones yet.'), findsNothing);
  });

  testWidgets(
    'employee Sell screen quick price check lists and filters stock',
    (tester) async {
      final products = [
        _product('p1', 'Samsung A12 panel'),
        _product('p2', 'Battery'),
      ];
      await tester.pumpWidget(
        _wrap(
          const SellScreen(),
          overrides: [
            authProfileProvider.overrideWith(_TestProfileNotifier.new),
            employeeStockProvider.overrideWith((ref) async => products),
            mySalesControllerProvider.overrideWith(
              () => _FakeMySalesController(const []),
            ),
            productImageStorageProvider.overrideWithValue(_testStorage()),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Samsung A12 panel'), findsOneWidget);
      expect(find.text('Battery'), findsOneWidget);
      expect(find.text('Bill'), findsNWidgets(2));

      await tester.enterText(find.byType(TextField), 'battery');
      await tester.pumpAndSettle();

      expect(find.text('Samsung A12 panel'), findsNothing);
      expect(find.text('Battery'), findsOneWidget);
    },
  );

  testWidgets('queued sale row shows the saved customer name', (tester) async {
    final queued = QueuedSale(
      clientRef: 'q1',
      paymentMethodId: 'pm1',
      paymentMethodName: 'Udhaar (pay later)',
      items: const [
        QueuedSaleItem(
          productId: 'p1',
          productName: 'Samsung A12 panel',
          qty: 1,
          unitPrice: 1200,
        ),
      ],
      createdAt: DateTime.utc(2026, 12, 19, 10),
      onCredit: true,
      customerId: 'c1',
      customerName: 'Ali',
      customerPhone: '03001234567',
    );
    await tester.pumpWidget(
      _wrap(
        const MySalesScreen(),
        overrides: [
          authProfileProvider.overrideWith(_TestProfileNotifier.new),
          mySalesControllerProvider.overrideWith(
            () => _FakeMySalesController(const []),
          ),
          offlineOutboxProvider.overrideWith(
            () => _FakeOfflineQueueController([queued]),
          ),
          productImageStorageProvider.overrideWithValue(_testStorage()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Samsung A12 panel'), findsOneWidget);
    expect(find.textContaining('Ali'), findsOneWidget);
    expect(find.textContaining('Udhaar (pay later)'), findsOneWidget);
  });

  testWidgets('cancel sale dialog stays disabled while EMI check runs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final blocked = Completer<bool>();
    final sale = SaleDetail(
      id: 's1',
      createdAt: DateTime.utc(2026, 12, 19, 10),
      total: 1000,
      voided: false,
      paymentMethodName: 'Cash',
      lines: const [],
      soldByName: 'Owner',
    );

    await tester.pumpWidget(
      _wrap(
        Scaffold(body: SaleDetailBody(sale: sale, admin: true)),
        overrides: [
          authProfileProvider.overrideWith(_TestProfileNotifier.new),
          saleVoidBlockedProvider.overrideWith((ref, id) => blocked.future),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel sale'));
    await tester.pumpAndSettle();

    TextField reasonField() => tester.widget<TextField>(find.byType(TextField));
    FilledButton confirmButton() => tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Cancel sale'),
    );

    expect(reasonField().enabled, isFalse);
    expect(confirmButton().onPressed, isNull);

    blocked.complete(false);
    await tester.pumpAndSettle();

    expect(reasonField().enabled, isTrue);
    expect(confirmButton().onPressed, isNotNull);
  });

  testWidgets('cancel sale dialog explains why an EMI sale is blocked', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final blocked = Completer<bool>();
    final sale = SaleDetail(
      id: 's2',
      createdAt: DateTime.utc(2026, 12, 19, 10),
      total: 5000,
      voided: false,
      paymentMethodName: 'Udhaar (pay later)',
      lines: const [],
      onCredit: true,
    );

    await tester.pumpWidget(
      _wrap(
        Scaffold(body: SaleDetailBody(sale: sale, admin: true)),
        overrides: [
          authProfileProvider.overrideWith(_TestProfileNotifier.new),
          saleVoidBlockedProvider.overrideWith((ref, id) => blocked.future),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel sale'));
    await tester.pumpAndSettle();

    blocked.complete(true);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'This sale has EMI payments. Handle the refund before cancelling.',
      ),
      findsOneWidget,
    );
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Cancel sale'),
          )
          .onPressed,
      isNull,
    );
  });
}
