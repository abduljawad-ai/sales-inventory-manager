import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopstock/core/connectivity_provider.dart';
import 'package:shopstock/core/errors.dart';
import 'package:shopstock/core/formatters.dart';
import 'package:shopstock/core/models.dart';
import 'package:shopstock/core/offline_actions.dart';
import 'package:shopstock/core/offline_cache.dart';
import 'package:shopstock/core/theme.dart';
import 'package:shopstock/features/auth/auth_controller.dart';
import 'package:shopstock/features/auth/auth_providers.dart';
import 'package:shopstock/features/customers/customer_form_dialog.dart';
import 'package:shopstock/features/customers/customer_profile_screen.dart';
import 'package:shopstock/features/customers/customer_providers.dart';
import 'package:shopstock/features/installments/installment_providers.dart';
import 'package:shopstock/features/installments/plan_detail_screen.dart';
import 'package:shopstock/features/inventory/image_uploader.dart';
import 'package:shopstock/features/inventory/inventory_providers.dart';
import 'package:shopstock/features/sales/admin_sales_providers.dart';
import 'package:shopstock/features/sales/offline_sale_queue.dart';
import 'package:shopstock/features/sales/sales_providers.dart';
import 'package:shopstock/features/sales/sales_screen.dart';
import 'package:shopstock/features/udhaar/udhaar_customer_screen.dart';
import 'package:shopstock/l10n/gen/app_localizations.dart';
import 'package:shopstock/shared/widgets/app_connectivity.dart';
import 'package:shopstock/shared/widgets/offline_sync_widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _admin = AppProfile(
  id: 'u1',
  fullName: 'Owner',
  role: UserRole.admin,
  active: true,
);

SupabaseClient _testClient() => SupabaseClient(
  'https://example.supabase.co',
  'test-anon-key',
  authOptions: const AuthClientOptions(autoRefreshToken: false),
);

class _FixedProfileNotifier extends AuthProfileNotifier {
  _FixedProfileNotifier(this.profile);

  final AppProfile? profile;

  @override
  AppProfile? build() => profile;
}

class _FakeAuthController extends AuthController {
  _FakeAuthController(this._profile) : super(_testClient());

  final AppProfile? _profile;
  int signOutCalls = 0;
  int revalidateCalls = 0;

  @override
  AuthStatus get status => AuthStatus.signedIn;

  @override
  AppProfile? get profile => _profile;

  @override
  Future<void> revalidateProfile() async {
    revalidateCalls++;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }
}

class _FakeOutboxController extends OfflineOutboxController {
  _FakeOutboxController(this.initial);

  final OutboxState initial;

  final List<String> retried = [];
  final List<String> removed = [];
  final List<QueuedPayment> enqueuedPayments = [];
  int retryAllCalls = 0;

  @override
  Future<OutboxState> build() async => initial;

  @override
  Future<void> retryAll() async {
    retryAllCalls++;
  }

  @override
  Future<void> retryOne(String clientRef) async {
    retried.add(clientRef);
  }

  @override
  Future<void> remove(String clientRef) async {
    removed.add(clientRef);
  }

  @override
  Future<void> enqueuePayment(QueuedPayment payment) async {
    enqueuedPayments.add(payment);
  }
}

class _FakeCustomerRepository extends CustomerRepository {
  _FakeCustomerRepository({this.error}) : super(_testClient());

  final Object? error;
  int createCalls = 0;
  int updateCalls = 0;

  @override
  Future<String> adminCreateCustomer(Map<String, dynamic> fields) async {
    createCalls++;
    if (error != null) throw error!;
    return 'c-new';
  }

  @override
  Future<void> adminUpdateCustomer(
    String id,
    Map<String, dynamic> fields,
  ) async {
    updateCalls++;
    if (error != null) throw error!;
  }
}

class _FakeAdminSalesController extends AdminSalesController {
  _FakeAdminSalesController(this.sales);

  final List<SaleSummary> sales;

  @override
  Future<List<SaleSummary>> build() async => sales;

  @override
  Future<void> refresh() async {}
}

QueuedSale _queuedSale({
  String ref = 'q-sale-1',
  String customerId = 'c1',
  String customerName = 'Ali Raza',
  String itemName = 'Pending Phone',
  double amount = 1200,
  String status = QueuedSale.queuedPending,
  String? error,
}) {
  return QueuedSale(
    clientRef: ref,
    paymentMethodId: 'pm-cash',
    paymentMethodName: 'Cash',
    items: [
      QueuedSaleItem(
        productId: 'p1',
        productName: itemName,
        qty: 1,
        unitPrice: amount,
      ),
    ],
    createdAt: DateTime.utc(2026, 12, 21, 10),
    customerId: customerId,
    customerName: customerName,
    status: status,
    error: error,
  );
}

QueuedPayment _queuedPayment({
  String ref = 'q-pay-1',
  String customerId = 'c1',
  String customerName = 'Ali Raza',
  double amount = 500,
  String status = QueuedSale.queuedPending,
  String? error,
}) {
  return QueuedPayment(
    clientRef: ref,
    customerId: customerId,
    customerName: customerName,
    amount: amount,
    paymentMethodId: 'pm-cash',
    paymentMethodName: 'Cash',
    paidDate: '2026-12-21',
    createdAt: DateTime.utc(2026, 12, 21, 11),
    status: status,
    error: error,
  );
}

ProductImageStorage _testStorage() => ProductImageStorage(_testClient());

Widget _wrap(Widget child, {List<Override> overrides = const []}) =>
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: overrides,
      child: MaterialApp(
        theme: ShopTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) {
              // AppConnectivityFrame watches connectivity app-wide; mirror it
              // so sync offline checks have a loaded value in these tests.
              ref.watch(connectivityProvider);
              return child;
            },
          ),
        ),
      ),
    );

Stream<List<ConnectivityResult>> _connectivity(List<ConnectivityResult> r) =>
    Stream.value(r);

class _SignOutHarness extends ConsumerWidget {
  const _SignOutHarness();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // AppConnectivityFrame watches the outbox app-wide; mirror it so the
    // sign-out guard sees the loaded state.
    ref.watch(offlineOutboxProvider);
    return Center(
      child: TextButton(
        onPressed: () => unawaited(signOutWithOutboxGuard(context, ref)),
        child: const Text('sign out'),
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final l10n = lookupAppLocalizations(const Locale('en'));

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('offline wording and cache safety', () {
    test('offline banner shows the saved time, or plain text without one', () {
      expect(offlineSavedAtMessage(null, l10n), l10n.offlineBanner);

      final shopNow = toShopTime(DateTime.now().toUtc());
      final sameDay = DateTime.utc(
        shopNow.year,
        shopNow.month,
        shopNow.day,
        10,
        30,
      ).subtract(kShopUtcOffset);
      expect(
        offlineSavedAtMessage(sameDay, l10n),
        l10n.offlineShowingSavedAt(formatShopTime(sameDay)),
      );

      final earlier = sameDay.subtract(const Duration(days: 1));
      expect(
        offlineSavedAtMessage(earlier, l10n),
        l10n.offlineShowingSavedAt(
          '${formatShopDate(earlier)}, ${formatShopTime(earlier)}',
        ),
      );
    });

    test('queued sale and payment refusals become plain English', () {
      final stockEntry = OutboxEntry(
        kind: OutboxKind.sale,
        clientRef: 's1',
        createdAt: DateTime.utc(2026, 1, 1),
        status: QueuedSale.queuedNeedsFixing,
        amount: 1000,
        title: 'Samsung A12',
        error: 'insufficient stock for Samsung A12',
        sale: _queuedSale(
          status: QueuedSale.queuedNeedsFixing,
          error: 'insufficient stock for Samsung A12',
        ),
      );
      expect(
        outboxEntryErrorText(stockEntry, l10n),
        l10n.notEnoughStockSimple('Samsung A12'),
      );

      final payEntry = OutboxEntry(
        kind: OutboxKind.payment,
        clientRef: 'p1',
        createdAt: DateTime.utc(2026, 1, 1),
        status: QueuedSale.queuedNeedsFixing,
        amount: 9000,
        title: 'Ali',
        error: 'amount cannot be greater than customer balance',
        payment: _queuedPayment(
          status: QueuedSale.queuedNeedsFixing,
          error: 'amount cannot be greater than customer balance',
        ),
      );
      expect(
        outboxEntryErrorText(payEntry, l10n),
        l10n.udhaarAmountTooBig,
      );
      expect(
        queuedPaymentErrorText('PostgrestException: odd', l10n),
        l10n.somethingWentWrong,
      );
      expect(queuedPaymentErrorText(null, l10n), l10n.somethingWentWrong);
      expect(
        queuedPaymentErrorText('Payment must not exceed limit', l10n),
        'Payment must not exceed limit',
      );
    });

    test('safe payment methods hide Installment from employees only', () {
      final raw = [
        {
          'id': 'pm-cash',
          'name': 'Cash',
          'sort_order': 1,
          'active': true,
          'is_credit': false,
          'is_installment': false,
        },
        {
          'id': 'pm-udhaar',
          'name': 'Udhaar (pay later)',
          'sort_order': 2,
          'active': true,
          'is_credit': true,
          'is_installment': false,
        },
        {
          'id': 'pm-inst',
          'name': 'Installment',
          'sort_order': 6,
          'active': true,
          'is_credit': true,
          'is_installment': true,
        },
      ];

      final employeeMethods = safePaymentMethodsFromRaw(raw, isAdmin: false);
      expect(employeeMethods.map((m) => m.name), ['Cash', 'Udhaar (pay later)']);
      expect(employeeMethods.any((m) => m.isInstallment), isFalse);

      final adminMethods = safePaymentMethodsFromRaw(raw, isAdmin: true);
      expect(adminMethods, hasLength(3));
      expect(adminMethods.last.isInstallment, isTrue);
    });

    test('cachedRaw falls back to saved data and never hides server errors', () async {
      Future<Object?> offlineFetch() async {
        throw Exception('SocketException: Failed host lookup');
      }

      await expectLater(
        cachedRaw(userId: 'u1', key: 'products', fetch: offlineFetch),
        throwsA(isA<OfflineUnavailableException>()),
      );
      expect(
        friendlyError(const OfflineUnavailableException(), l10n),
        l10n.offlineNoSavedData,
      );

      await OfflineCacheStore.write('u1', 'products', [
        {'id': 'p1'},
      ]);
      expect(
        await cachedRaw(userId: 'u1', key: 'products', fetch: offlineFetch),
        [
          {'id': 'p1'},
        ],
      );

      await expectLater(
        cachedRaw(
          userId: 'u1',
          key: 'products',
          fetch: () async {
            throw const PostgrestException(message: 'permission denied');
          },
        ),
        throwsA(isA<PostgrestException>()),
      );
    });

    test('setupError uses the online-only sentence for network failures', () {
      expect(
        setupError(Exception('SocketException: Failed host lookup'), l10n),
        l10n.offlineOnlineOnly,
      );
      expect(
        setupError(const OfflineUnavailableException(), l10n),
        l10n.offlineNoSavedData,
      );
      expect(
        setupError(const PostgrestException(message: 'CNIC already used'), l10n),
        'CNIC already used',
      );
    });
  });

  group('pending queue UI', () {
    testWidgets('queue sheet shows pending and needs-fixing rows with actions', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final outbox = _FakeOutboxController(
        OutboxState(
          sales: [
            _queuedSale(
              ref: 'sale-bad',
              status: QueuedSale.queuedNeedsFixing,
              error: 'insufficient stock for Samsung A12',
            ),
          ],
          payments: [_queuedPayment(ref: 'pay-ok')],
        ),
      );
      await tester.pumpWidget(
        _wrap(
          const PendingQueueSheet(),
          overrides: [
            offlineOutboxProvider.overrideWith(() => outbox),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(l10n.offlinePendingQueueTitle), findsOneWidget);
      expect(find.text(l10n.needsFixing), findsOneWidget);
      expect(find.text(l10n.offlinePendingTag), findsOneWidget);
      expect(
        find.text(
          l10n.offlineQueuedNeedsFix(l10n.notEnoughStockSimple('Samsung A12')),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Pending Phone · Ali Raza'), findsOneWidget);
      expect(find.text(l10n.removeItem), findsNWidgets(2));
      expect(find.text(l10n.offlineRetry), findsNWidgets(2));

      await tester.tap(find.text(l10n.offlineRetry).first);
      await tester.pump();
      await tester.tap(find.text(l10n.removeItem).last);
      await tester.pump();

      expect(outbox.retried, ['pay-ok']);
      expect(outbox.removed, ['sale-bad']);
    });

    testWidgets('sync strip shows pending count online and hides offline', (
      tester,
    ) async {
      final outbox = _FakeOutboxController(
        OutboxState(sales: [_queuedSale()]),
      );
      await tester.pumpWidget(
        _wrap(
          const OfflineSyncStrip(),
          overrides: [
            offlineOutboxProvider.overrideWith(() => outbox),
            connectivityProvider.overrideWith(
              (ref) => _connectivity(const [ConnectivityResult.wifi]),
            ),
          ],
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text(l10n.offlinePendingCount(1)), findsOneWidget);
      await tester.tap(find.text(l10n.offlineSyncNow));
      await tester.pump();
      expect(outbox.retryAllCalls, 1);

      await tester.pumpWidget(
        _wrap(
          const OfflineSyncStrip(),
          overrides: [
            offlineOutboxProvider.overrideWith(() => outbox),
            connectivityProvider.overrideWith(
              (ref) => _connectivity(const [ConnectivityResult.none]),
            ),
          ],
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text(l10n.offlinePendingCount(1)), findsNothing);
      expect(find.text(l10n.offlineSyncNow), findsNothing);
    });

    testWidgets('offline shell banner shows saved snapshot time', (
      tester,
    ) async {
      final savedAt = DateTime.now().toUtc();
      SharedPreferences.setMockInitialValues({
        'cache_v1_u1_products': jsonEncode({
          'v': 1,
          'saved_at': savedAt.toIso8601String(),
          'data': <Object>[],
        }),
      });

      final auth = _FakeAuthController(_admin);
      final outbox = _FakeOutboxController(OutboxState.empty);
      await tester.pumpWidget(
        _wrap(
          const AppConnectivityFrame(child: Text('Cached home')),
          overrides: [
            authControllerProvider.overrideWithValue(auth),
            authProfileProvider.overrideWith(() => _FixedProfileNotifier(_admin)),
            offlineOutboxProvider.overrideWith(() => outbox),
            connectivityProvider.overrideWith(
              (ref) => _connectivity(const [ConnectivityResult.none]),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cached home'), findsOneWidget);
      expect(
        find.text(offlineSavedAtMessage(savedAt, l10n)),
        findsOneWidget,
      );
    });
  });

  group('online-only setup guards', () {
    Future<void> openCustomerForm(
      WidgetTester tester, {
      required bool offline,
      required _FakeCustomerRepository repo,
    }) async {
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => showCustomerFormDialog(context),
                child: const Text('open'),
              ),
            ),
          ),
          overrides: [
            if (offline)
              connectivityProvider.overrideWith(
                (ref) => _connectivity(const [ConnectivityResult.none]),
              ),
            customerRepositoryProvider.overrideWithValue(repo),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'Ali Raza');
      await tester.enterText(find.byType(TextField).at(1), '35202-1234567-1');
    }

    testWidgets('saving setup while offline shows message and keeps input', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1300);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeCustomerRepository();
      await openCustomerForm(tester, offline: true, repo: repo);

      await tester.tap(find.text(l10n.saveButton));
      await tester.pumpAndSettle();

      expect(repo.createCalls, 0);
      expect(find.text(l10n.offlineOnlineOnly), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
      final nameField = tester.widget<TextField>(find.byType(TextField).at(0));
      expect(nameField.controller?.text, 'Ali Raza');
      final cnicField = tester.widget<TextField>(find.byType(TextField).at(1));
      expect(cnicField.controller?.text, '35202-1234567-1');
    });

    testWidgets('network failure saving setup uses the same online-only line', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1300);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeCustomerRepository(
        error: Exception('SocketException: Failed host lookup'),
      );
      await openCustomerForm(tester, offline: false, repo: repo);

      await tester.tap(find.text(l10n.saveButton));
      await tester.pumpAndSettle();

      expect(repo.createCalls, 1);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text(l10n.offlineOnlineOnly), findsOneWidget);
      final nameField = tester.widget<TextField>(find.byType(TextField).at(0));
      expect(nameField.controller?.text, 'Ali Raza');
    });

    testWidgets('sign-out is blocked while outbox has items', (tester) async {
      final auth = _FakeAuthController(_admin);
      final outbox = _FakeOutboxController(
        OutboxState(sales: [_queuedSale()]),
      );
      await tester.pumpWidget(
        _wrap(
          const _SignOutHarness(),
          overrides: [
            authControllerProvider.overrideWithValue(auth),
            authProfileProvider.overrideWith(() => _FixedProfileNotifier(_admin)),
            offlineOutboxProvider.overrideWith(() => outbox),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('sign out'));
      await tester.pumpAndSettle();

      expect(auth.signOutCalls, 0);
      expect(find.text(l10n.offlineSignOutBlocked), findsOneWidget);

      await tester.pumpWidget(
        _wrap(
          const _SignOutHarness(),
          overrides: [
            authControllerProvider.overrideWithValue(auth),
            authProfileProvider.overrideWith(() => _FixedProfileNotifier(_admin)),
            offlineOutboxProvider.overrideWith(
              () => _FakeOutboxController(OutboxState.empty),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('sign out'));
      await tester.pumpAndSettle();
      expect(auth.signOutCalls, 1);
    });
  });

  group('customer payment sheet outbox-first', () {
    const customer = UdhaarCustomer(
      id: 'c1',
      name: 'Ali Raza',
      phone: '03001234567',
      balance: 5000,
    );

    Future<PaymentSheetOutcome?> Function() openSheet(
      WidgetTester tester, {
      required _FakeOutboxController outbox,
      required List<ConnectivityResult> connectivity,
    }) {
      PaymentSheetOutcome? outcome;
      var opened = false;
      return () async {
        if (!opened) {
          opened = true;
          await tester.pumpWidget(
            _wrap(
              Builder(
                builder: (context) => Center(
                  child: TextButton(
                    onPressed: () async {
                      outcome = await showCustomerPaidSheet(context, customer);
                    },
                    child: const Text('open-sheet'),
                  ),
                ),
              ),
              overrides: [
                offlineOutboxProvider.overrideWith(() => outbox),
                connectivityProvider.overrideWith(
                  (ref) => _connectivity(connectivity),
                ),
                paymentMethodsProvider.overrideWith(
                  (ref) async => const [
                    PaymentMethod(id: 'pm-cash', name: 'Cash'),
                    PaymentMethod(
                      id: 'pm-credit',
                      name: 'Udhaar (pay later)',
                      isCredit: true,
                    ),
                  ],
                ),
              ],
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('open-sheet'));
          await tester.pumpAndSettle();
        }
        return outcome;
      };
    }

    testWidgets('offline payment is saved as pending in the outbox', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final outbox = _FakeOutboxController(OutboxState.empty);
      final readOutcome = openSheet(
        tester,
        outbox: outbox,
        connectivity: const [ConnectivityResult.none],
      );
      await readOutcome();

      expect(find.text(l10n.udhaarCustomerPaid), findsOneWidget);
      await tester.tap(find.text(l10n.udhaarRecordPaymentPlain));
      await tester.pumpAndSettle();

      expect(await readOutcome(), PaymentSheetOutcome.pending);
      expect(outbox.enqueuedPayments, hasLength(1));
      expect(outbox.enqueuedPayments.single.amount, 5000);
      expect(outbox.enqueuedPayments.single.customerId, 'c1');
      expect(outbox.enqueuedPayments.single.paymentMethodId, 'pm-cash');
      expect(find.text(l10n.udhaarCustomerPaid), findsNothing);
    });

    testWidgets('payment pre-check subtracts pending outbox payments', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final outbox = _FakeOutboxController(
        OutboxState(payments: [_queuedPayment(amount: 3000)]),
      );
      await openSheet(
        tester,
        outbox: outbox,
        connectivity: const [ConnectivityResult.wifi],
      )();

      // Balance is 5,000, but 3,000 is already waiting to sync, so only 2,000
      // may be recorded now. Entering 3,000 would have passed without the
      // pending subtraction.
      await tester.enterText(find.byType(TextField).first, '3000');
      await tester.tap(find.text(l10n.udhaarRecordPaymentPlain));
      await tester.pumpAndSettle();

      expect(outbox.enqueuedPayments, isEmpty);
      expect(find.text(l10n.udhaarAmountTooBig), findsOneWidget);
    });

    testWidgets('online payment still enqueues first and returns saved', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final outbox = _FakeOutboxController(OutboxState.empty);
      final readOutcome = openSheet(
        tester,
        outbox: outbox,
        connectivity: const [ConnectivityResult.wifi],
      );
      await readOutcome();

      await tester.tap(find.text(l10n.udhaarRecordPaymentPlain));
      await tester.pumpAndSettle();

      expect(await readOutcome(), PaymentSheetOutcome.saved);
      expect(outbox.enqueuedPayments, hasLength(1));
      expect(outbox.enqueuedPayments.single.amount, 5000);
    });
  });

  group('pending rows stay separate from server totals', () {
    testWidgets('admin Sales KPI excludes queued sales but lists them', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1400, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final serverSale = SaleSummary(
        id: 's1',
        createdAt: DateTime.utc(2026, 12, 21, 9),
        total: 1000,
        voided: false,
        paymentMethodName: 'Cash',
        soldByName: 'Owner',
        lines: const [
          SaleLine(
            productName: 'Phone Case',
            qty: 1,
            unitPrice: 1000,
            unitCost: 400,
          ),
        ],
      );
      final pending = _queuedSale(itemName: 'Pending Phone', amount: 1200);

      await tester.pumpWidget(
        _wrap(
          const SalesScreen(),
          overrides: [
            authProfileProvider.overrideWith(
              () => _FixedProfileNotifier(_admin),
            ),
            adminSalesControllerProvider.overrideWith(
              () => _FakeAdminSalesController([serverSale]),
            ),
            offlineOutboxProvider.overrideWith(
              () => _FakeOutboxController(OutboxState(sales: [pending])),
            ),
            allPaymentMethodsProvider.overrideWith(
              (ref) async => const [PaymentMethod(id: 'pm-cash', name: 'Cash')],
            ),
            salesStaffProvider.overrideWith((ref) async => const []),
            productImageStorageProvider.overrideWithValue(_testStorage()),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(l10n.offlinePendingSales), findsOneWidget);
      expect(find.text('Pending Phone'), findsOneWidget);
      expect(find.text(l10n.waitingForInternet), findsOneWidget);
      // Server grand total is 1,000; the 1,200 queued sale is not added yet.
      expect(find.text(formatMoney(2200)), findsNothing);
      expect(find.text(formatMoney(1000)), findsWidgets);
    });

    testWidgets('plan detail merges pending payments into history', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final today = shopToday();
      final plan = EmiPlan(
        id: 'pl1',
        saleId: 's1',
        customerId: 'c1',
        totalPrice: 3000,
        downPayment: 0,
        financedAmount: 3000,
        months: 1,
        firstDueDate: today.add(const Duration(days: 10)),
        status: 'active',
        createdAt: DateTime.utc(2026, 12, 21),
        installments: [
          Installment(
            id: 'i1',
            planId: 'pl1',
            seq: 1,
            dueDate: today.add(const Duration(days: 10)),
            amount: 3000,
          ),
        ],
      );
      final detail = InstallmentPlanDetail(
        plan: plan,
        customerName: 'Ali Raza',
        customerCnic: '3520212345671',
        customerPhone: '03001234567',
        saleLines: const [
          SaleLine(productName: 'Samsung A12', qty: 1, unitPrice: 3000),
        ],
        customerBalance: 3000,
        customerInstallmentUnpaid: 3000,
        payments: const [],
      );
      final outbox = _FakeOutboxController(
        OutboxState(payments: [_queuedPayment(amount: 500)]),
      );

      await tester.pumpWidget(
        _wrap(
          const PlanDetailScreen(planId: 'pl1'),
          overrides: [
            installmentPlanDetailProvider('pl1').overrideWith(
              (ref) async => detail,
            ),
            offlineOutboxProvider.overrideWith(() => outbox),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(l10n.installmentsPlanNoPayments), findsNothing);
      expect(find.text(l10n.offlinePendingTag), findsOneWidget);
      expect(find.text(formatMoney(500)), findsWidgets);
      expect(find.textContaining('Cash'), findsOneWidget);
    });

    testWidgets('customer profile shows pending sales and payments', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1100, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime.utc(2026, 12, 21);
      final data = CustomerProfileData(
        customer: CustomerRecord(
          id: 'c1',
          name: 'Ali Raza',
          phone: '03001234567',
          cnic: '3520212345671',
          balance: 5000,
          createdAt: now,
          updatedAt: now,
        ),
        sales: const [],
        payments: const [],
        plans: const [],
      );
      final outbox = _FakeOutboxController(
        OutboxState(
          sales: [_queuedSale(itemName: 'Pending Phone', amount: 1200)],
          payments: [_queuedPayment(amount: 500)],
        ),
      );

      await tester.pumpWidget(
        _wrap(
          const CustomerProfileScreen(customerId: 'c1'),
          overrides: [
            customerProfileProvider('c1').overrideWith((ref) async => data),
            offlineOutboxProvider.overrideWith(() => outbox),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pending Phone'), findsOneWidget);
      expect(find.text(formatMoney(1200)), findsWidgets);
      expect(find.text(formatMoney(500)), findsWidgets);
      expect(find.text(l10n.offlinePendingTag), findsNWidgets(2));
    });
  });
}
