import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/core/models.dart';
import 'package:shopstock/features/auth/auth_providers.dart';
import 'package:shopstock/features/sales/admin_sales_providers.dart';
import 'package:shopstock/features/sales/offline_sale_queue.dart';
import 'package:shopstock/features/settings/export_repository.dart';
import 'package:shopstock/features/settings/update_check.dart';
import 'package:shopstock/l10n/gen/app_localizations.dart';

class _TestProfileNotifier extends AuthProfileNotifier {
  @override
  AppProfile? build() => null;
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group('version check', () {
    test('compares dotted numbers and missing parts as zero', () {
      expect(compareVersions('1.2.10', '1.2.9'), 1);
      expect(compareVersions('1.2', '1.2.0'), 0);
      expect(compareVersions('1.10.0', '1.9.9'), 1);
      expect(compareVersions('0.1.0', '1.0.0'), -1);
      expect(compareVersions('v2.0.0', '2.0.0'), 0);
      expect(compareVersions('2.0.0+5', '2.0.0'), 0);
      expect(compareVersions('2.0.1-beta', '2.0.0'), 1);
    });

    test('download link only uses the current platform URL', () {
      const both = ShopSettings(
        shopName: 'Shop',
        defaultLowStock: 2,
        androidUrl: 'https://example.com/app.apk',
        windowsUrl: 'https://example.com/app.zip',
      );
      expect(
        downloadUrlForPlatform(both, TargetPlatform.android),
        'https://example.com/app.apk',
      );
      expect(
        downloadUrlForPlatform(both, TargetPlatform.windows),
        'https://example.com/app.zip',
      );
      expect(downloadUrlForPlatform(both, TargetPlatform.iOS), isNull);
      expect(downloadUrlForPlatform(both, TargetPlatform.linux), isNull);
      expect(downloadUrlForPlatform(both, TargetPlatform.macOS), isNull);
    });

    test('never falls back to the other platform installer', () {
      const androidOnly = ShopSettings(
        shopName: 'Shop',
        defaultLowStock: 2,
        androidUrl: 'https://example.com/app.apk',
      );
      expect(
        downloadUrlForPlatform(androidOnly, TargetPlatform.android),
        'https://example.com/app.apk',
      );
      expect(downloadUrlForPlatform(androidOnly, TargetPlatform.windows), isNull);

      const windowsOnly = ShopSettings(
        shopName: 'Shop',
        defaultLowStock: 2,
        windowsUrl: 'https://example.com/app.zip',
      );
      expect(
        downloadUrlForPlatform(windowsOnly, TargetPlatform.windows),
        'https://example.com/app.zip',
      );
      expect(downloadUrlForPlatform(windowsOnly, TargetPlatform.android), isNull);
    });

    test('missing or empty URLs return null', () {
      const none = ShopSettings(shopName: 'Shop', defaultLowStock: 2);
      expect(downloadUrlForPlatform(none, TargetPlatform.android), isNull);
      expect(downloadUrlForPlatform(none, TargetPlatform.windows), isNull);

      const empty = ShopSettings(
        shopName: 'Shop',
        defaultLowStock: 2,
        androidUrl: '',
        windowsUrl: '',
      );
      expect(downloadUrlForPlatform(empty, TargetPlatform.android), isNull);
      expect(downloadUrlForPlatform(empty, TargetPlatform.windows), isNull);
    });
  });

  group('queued sale', () {
    final queued = QueuedSale(
      clientRef: 'b6f1d6a4-5c1f-4f4d-9d8d-1e2f3a4b5c6d',
      paymentMethodId: 'pm-1',
      paymentMethodName: 'Udhaar (pay later)',
      createdAt: DateTime.utc(2026, 12, 19, 10, 30),
      onCredit: true,
      customerName: 'Kashif',
      customerPhone: '03001234567',
      note: 'Friend of shop',
      items: const [
        QueuedSaleItem(
          productId: 'p-1',
          productName: 'Samsung A12 panel',
          qty: 2,
          unitPrice: 2250,
        ),
        QueuedSaleItem(
          productId: 'p-2',
          productName: 'Glass protector',
          qty: 1,
          unitPrice: 500,
        ),
      ],
    );

    test('serialises and parses back without losing details', () {
      final copy = QueuedSale.fromMap(queued.toMap());
      expect(copy.clientRef, queued.clientRef);
      expect(copy.paymentMethodId, queued.paymentMethodId);
      expect(copy.paymentMethodName, queued.paymentMethodName);
      expect(copy.items, hasLength(2));
      expect(copy.items.first.productName, 'Samsung A12 panel');
      expect(copy.items.first.qty, 2);
      expect(copy.items.first.unitPrice, 2250);
      expect(copy.createdAt, DateTime.utc(2026, 12, 19, 10, 30));
      expect(copy.onCredit, isTrue);
      expect(copy.customerName, 'Kashif');
      expect(copy.customerPhone, '03001234567');
      expect(copy.note, 'Friend of shop');
      expect(copy.status, QueuedSale.queuedPending);
      expect(copy.needsFixing, isFalse);
    });

    test('totals and title match the items', () {
      expect(queued.itemCount, 3);
      expect(queued.total, 5000);
      expect(queued.title, 'Samsung A12 panel + Glass protector');
    });

    test('missing fields fall back safely when loading old data', () {
      final parsed = QueuedSale.fromMap({
        'client_ref': 'abc',
        'items': [
          {'product_id': 'p', 'qty': 1, 'unit_price': 10},
        ],
      });
      expect(parsed.paymentMethodId, '');
      expect(parsed.status, QueuedSale.queuedPending);
      expect(parsed.onCredit, isFalse);
      expect(parsed.items.single.productName, '');
      expect(parsed.total, 10);
    });

    test('needs fixing status and error survive a round trip', () {
      final fixed = queued.copyWith(
        status: QueuedSale.queuedNeedsFixing,
        error: 'insufficient stock for Samsung A12 panel',
      );
      expect(fixed.needsFixing, isTrue);
      final copy = QueuedSale.fromMap(fixed.toMap());
      expect(copy.needsFixing, isTrue);
      expect(copy.error, 'insufficient stock for Samsung A12 panel');
    });

    test('refused sale errors become plain words', () {
      expect(
        queuedSaleErrorText('insufficient stock for Samsung A12 panel', l10n),
        'Not enough stock for Samsung A12 panel.',
      );
      expect(
        queuedSaleErrorText('product not found or inactive', l10n),
        'This product is no longer available.',
      );
      expect(
        queuedSaleErrorText('sale needs at least one item', l10n),
        'Please add something to the cart first.',
      );
      expect(
        queuedSaleErrorText('Please choose a saved customer for udhaar.', l10n),
        'Please choose a saved customer for udhaar.',
      );
      expect(
        queuedSaleErrorText('This sale has EMI payments. Handle the refund before cancelling.', l10n),
        'This sale has EMI payments. Handle the refund before cancelling.',
      );
      expect(
        queuedSaleErrorText('PostgrestException: something odd', l10n),
        'Something went wrong. Please try again.',
      );
      expect(
        queuedSaleErrorText('not allowed', l10n),
        'Something went wrong. Please try again.',
      );
      expect(
        queuedSaleErrorText(null, l10n),
        'Something went wrong. Please try again.',
      );
    });
  });

  group('admin sales filter', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer(
        overrides: [authProfileProvider.overrideWith(_TestProfileNotifier.new)],
      );
      addTearDown(container.dispose);
    });

    test('starts on today and edits/clears every filter', () {
      final notifier = container.read(adminSalesFilterProvider.notifier);
      expect(container.read(adminSalesFilterProvider).dateRange, SalesDateRange.today);

      notifier.setDateRange(SalesDateRange.month);
      notifier.setEmployee('emp-1');
      notifier.setPaymentMethod('pm-1');
      var filter = container.read(adminSalesFilterProvider);
      expect(filter.dateRange, SalesDateRange.month);
      expect(filter.employeeId, 'emp-1');
      expect(filter.paymentMethodId, 'pm-1');

      notifier.setEmployee(null);
      filter = container.read(adminSalesFilterProvider);
      expect(filter.employeeId, isNull);
      expect(filter.paymentMethodId, 'pm-1');

      notifier.setPaymentMethod(null);
      filter = container.read(adminSalesFilterProvider);
      expect(filter.paymentMethodId, isNull);
      expect(filter.dateRange, SalesDateRange.month);
    });
  });

  group('CSV export encoding', () {
    test('adds a UTF-8 BOM and quotes commas, quotes and new lines', () {
      final csv = encodeCsv([
        ['Name', 'Price'],
        ['Samsung A12, panel', '2250'],
        ['Phone "Pro"', '10'],
        ['Glass\nprotector', '500'],
      ]);
      expect(csv.startsWith('\uFEFF'), isTrue);
      expect(csv, contains('"Samsung A12, panel",2250\r\n'));
      expect(csv, contains('"Phone ""Pro""",10\r\n'));
      expect(csv, contains('"Glass\nprotector",500'));
    });

    test('keeps simple rows clean', () {
      final csv = encodeCsv([
        ['Name', 'Stock'],
        ['Battery', 4],
      ]);
      expect(csv, '\uFEFFName,Stock\r\nBattery,4');
    });
  });
}
