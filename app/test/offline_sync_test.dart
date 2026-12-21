import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopstock/core/models.dart';
import 'package:shopstock/core/offline_cache.dart';
import 'package:shopstock/core/supabase_provider.dart';
import 'package:shopstock/features/auth/auth_providers.dart';
import 'package:shopstock/features/sales/offline_sale_queue.dart';
import 'package:shopstock/features/sales/sales_providers.dart';
import 'package:shopstock/features/udhaar/udhaar_providers.dart';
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

typedef _SaleCall = Map<String, dynamic>;

class _FakeSalesRepository extends SalesRepository {
  _FakeSalesRepository(this.onRecord) : super(_testClient());

  final Future<String> Function(_SaleCall call) onRecord;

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
  }) {
    return onRecord({
      'client_ref': clientRef,
      'payment_method_id': paymentMethodId,
      'items': items,
      'customer_id': customerId,
      'customer_name': customerName,
      'down_payment': downPayment,
      'down_payment_method_id': downPaymentMethodId,
      'emi_months': emiMonths,
      'emi_first_due': emiFirstDue,
      'installment_amounts': installmentAmounts,
    });
  }
}

typedef _PaymentCall = Map<String, dynamic>;

class _FakeUdhaarRepository extends UdhaarRepository {
  _FakeUdhaarRepository(this.onRecord) : super(_testClient());

  final Future<String> Function(_PaymentCall call) onRecord;

  @override
  Future<String> recordCustomerPayment({
    required String clientRef,
    required String customerId,
    required double amount,
    required String paymentMethodId,
    String? note,
    String? paidDate,
  }) {
    return onRecord({
      'client_ref': clientRef,
      'customer_id': customerId,
      'amount': amount,
      'payment_method_id': paymentMethodId,
      'note': note,
      'paid_date': paidDate,
    });
  }
}

QueuedSale _sale({
  required String ref,
  required DateTime at,
  String methodId = 'pm-cash',
  String methodName = 'Cash',
  int? emiMonths,
  List<double>? installmentAmounts,
  bool legacyEmi = false,
}) {
  return QueuedSale(
    clientRef: ref,
    paymentMethodId: methodId,
    paymentMethodName: methodName,
    items: const [
      QueuedSaleItem(
        productId: 'p1',
        productName: 'Samsung A12',
        qty: 1,
        unitPrice: 12000,
      ),
    ],
    createdAt: at,
    customerId: 'c1',
    customerName: 'Ali',
    downPayment: emiMonths == null ? 0 : 2000,
    downPaymentMethodId: emiMonths == null ? null : 'pm-cash',
    emiMonths: emiMonths,
    emiFirstDue: emiMonths == null ? null : '2026-02-15',
    installmentAmounts: installmentAmounts,
    legacyEmi: legacyEmi,
  );
}

QueuedPayment _payment({
  required String ref,
  required DateTime at,
  double amount = 1000,
}) {
  return QueuedPayment(
    clientRef: ref,
    customerId: 'c1',
    customerName: 'Ali',
    amount: amount,
    paymentMethodId: 'pm-cash',
    paymentMethodName: 'Cash',
    paidDate: '2026-01-20',
    createdAt: at,
  );
}

ProviderContainer _container({
  required Future<String> Function(_SaleCall) onSale,
  required Future<String> Function(_PaymentCall) onPayment,
  String installmentMethodId = 'pm-installment',
}) {
  final container = ProviderContainer(
    overrides: [
      supabaseProvider.overrideWithValue(_testClient()),
      authProfileProvider.overrideWith(() => _FixedProfileNotifier(_admin)),
      salesRepositoryProvider.overrideWithValue(
        _FakeSalesRepository(onSale),
      ),
      udhaarRepositoryProvider.overrideWithValue(
        _FakeUdhaarRepository(onPayment),
      ),
      outboxAfterSyncProvider.overrideWithValue(() async {}),
      legacyInstallmentMethodProvider.overrideWithValue(
        () async => installmentMethodId,
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<OutboxState> _loadOutbox(ProviderContainer container) =>
    container.read(offlineOutboxProvider.future);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OfflineCacheStore', () {
    test('namespaces snapshots per user and tracks saved time', () async {
      SharedPreferences.setMockInitialValues({});
      await OfflineCacheStore.write('u1', 'products', [
        {'id': 'p1'},
      ]);
      await OfflineCacheStore.write('u2', 'products', [
        {'id': 'p2'},
      ]);

      final one = await OfflineCacheStore.read('u1', 'products');
      final two = await OfflineCacheStore.read('u2', 'products');
      expect((one!.data as List).first['id'], 'p1');
      expect((two!.data as List).first['id'], 'p2');
      expect(one.savedAt.isUtc, isTrue);

      final latest = await OfflineCacheStore.latestSavedAt('u1');
      expect(latest, isNotNull);
      expect(await OfflineCacheStore.latestSavedAt('nobody'), isNull);
    });

    test('discards snapshots with an incompatible schema version', () async {
      SharedPreferences.setMockInitialValues({
        'cache_v1_u1_products': jsonEncode({
          'v': 0,
          'saved_at': DateTime.utc(2026).toIso8601String(),
          'data': [
            {'id': 'old'},
          ],
        }),
      });
      expect(await OfflineCacheStore.read('u1', 'products'), isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('cache_v1_u1_products'), isNull);
    });

    test('saves and reads the profile only for its own user', () async {
      SharedPreferences.setMockInitialValues({});
      await OfflineCacheStore.saveProfile(_admin);
      final loaded = await OfflineCacheStore.readProfile('u1');
      expect(loaded?.fullName, 'Owner');
      expect(loaded?.isAdmin, isTrue);
      expect(await OfflineCacheStore.readProfile('u2'), isNull);
    });

    test('clearUser removes cache, profile, outbox and legacy queue', () async {
      SharedPreferences.setMockInitialValues({
        'cache_v1_u1_products': '{}',
        'cache_v1_u2_products': '{}',
        'auth_profile_v1_u1': '{}',
        'outbox_v1_u1': '{}',
        'queued_sales_v1_u1': '[]',
        'unrelated': 'keep',
      });
      await OfflineCacheStore.clearUser('u1');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('cache_v1_u1_products'), isNull);
      expect(prefs.getString('auth_profile_v1_u1'), isNull);
      expect(prefs.getString('outbox_v1_u1'), isNull);
      expect(prefs.getString('queued_sales_v1_u1'), isNull);
      expect(prefs.getString('cache_v1_u2_products'), isNotNull);
      expect(prefs.getString('unrelated'), 'keep');
    });
  });

  group('Outbox model serialization', () {
    test('Installment sale keeps schedule and installments fields', () {
      final sale = _sale(
        ref: 's1',
        at: DateTime.utc(2026, 1, 1),
        methodId: 'pm-installment',
        methodName: 'Installment',
        emiMonths: 3,
        installmentAmounts: const [3000, 3500, 3500],
      );
      final copy = QueuedSale.fromMap(sale.toMap());
      expect(copy.clientRef, 's1');
      expect(copy.paymentMethodId, 'pm-installment');
      expect(copy.emiMonths, 3);
      expect(copy.emiFirstDue, '2026-02-15');
      expect(copy.installmentAmounts, [3000, 3500, 3500]);
      expect(copy.downPayment, 2000);
      expect(copy.downPaymentMethodId, 'pm-cash');
      expect(copy.status, QueuedSale.queuedPending);
    });

    test('QueuedPayment round-trips', () {
      final payment = _payment(ref: 'pay1', at: DateTime.utc(2026, 1, 2));
      final copy = QueuedPayment.fromMap(payment.toMap());
      expect(copy.clientRef, 'pay1');
      expect(copy.customerId, 'c1');
      expect(copy.amount, 1000);
      expect(copy.paymentMethodId, 'pm-cash');
      expect(copy.paidDate, '2026-01-20');
      expect(copy.note, isNull);
      expect(copy.status, QueuedSale.queuedPending);
    });
  });

  group('OfflineOutboxController', () {
    test('migrates legacy sales queue and converts old EMI to Installment', () async {
      final legacy = _sale(
        ref: 'legacy-1',
        at: DateTime.utc(2026, 1, 3),
        methodId: 'pm-udhaar',
        methodName: 'Udhaar (pay later)',
        emiMonths: 3,
        legacyEmi: true,
      );
      SharedPreferences.setMockInitialValues({
        'queued_sales_v1_u1': jsonEncode([
          {...legacy.toMap(), 'legacy_emi': false},
        ]),
      });
      final calls = <_SaleCall>[];
      final container = _container(
        onSale: (call) async {
          calls.add(call);
          return 'sale-id';
        },
        onPayment: (call) async => 'payment-id',
      );

      final loaded = await _loadOutbox(container);
      expect(loaded.sales, hasLength(1));
      expect(loaded.sales.first.legacyEmi, isTrue);
      expect(loaded.sales.first.installmentAmounts, isNull);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('queued_sales_v1_u1'), isNull);
      expect(prefs.getString('outbox_v1_u1'), isNotNull);

      await container.read(offlineOutboxProvider.notifier).retryAll();
      expect(calls, hasLength(1));
      expect(calls.first['client_ref'], 'legacy-1');
      expect(calls.first['payment_method_id'], 'pm-installment');
      expect(calls.first['emi_months'], 3);
      expect(calls.first['installment_amounts'], isNull);
      expect(calls.first['down_payment'], 2000);
      final after = container.read(offlineOutboxProvider).value!;
      expect(after.isEmpty, isTrue);
    });

    test('flushes oldest first, marks refusals and continues', () async {
      SharedPreferences.setMockInitialValues({
        'outbox_v1_u1': jsonEncode({
          'v': 1,
          'sales': [
            _sale(ref: 'sale-bad', at: DateTime.utc(2026, 1, 1, 10)).toMap(),
            _sale(ref: 'sale-later', at: DateTime.utc(2026, 1, 1, 11)).toMap(),
          ],
          'payments': [
            _payment(ref: 'pay-oldest', at: DateTime.utc(2026, 1, 1, 9)).toMap(),
          ],
        }),
      });
      final order = <String>[];
      final container = _container(
        onSale: (call) async {
          final ref = call['client_ref'] as String;
          order.add(ref);
          if (ref == 'sale-bad') {
            throw const PostgrestException(
              message: 'Not enough stock for Samsung A12',
              code: 'P0001',
            );
          }
          return 'ok';
        },
        onPayment: (call) async {
          order.add(call['client_ref'] as String);
          return 'ok';
        },
      );
      await _loadOutbox(container);
      await container.read(offlineOutboxProvider.notifier).retryAll();

      expect(order, ['pay-oldest', 'sale-bad', 'sale-later']);
      final after = container.read(offlineOutboxProvider).value!;
      expect(after.payments, isEmpty);
      expect(after.sales, hasLength(1));
      expect(after.sales.first.clientRef, 'sale-bad');
      expect(after.sales.first.needsFixing, isTrue);
      expect(after.sales.first.error, contains('Not enough stock'));
      expect(after.needsFixingCount, 1);
      expect(after.pendingCount, 0);
    });

    test('network failure stops the flush and keeps entries pending', () async {
      SharedPreferences.setMockInitialValues({});
      final order = <String>[];
      var offline = true;
      final container = _container(
        onSale: (call) async {
          order.add(call['client_ref'] as String);
          if (offline) {
            throw Exception('SocketException: Failed host lookup');
          }
          return 'ok';
        },
        onPayment: (call) async {
          order.add(call['client_ref'] as String);
          return 'ok';
        },
      );
      await _loadOutbox(container);
      // Seed the outbox directly so enqueue's auto-flush does not race us.
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'outbox_v1_u1',
        jsonEncode({
          'v': 1,
          'sales': [
            _sale(ref: 's1', at: DateTime.utc(2026, 1, 1, 9)).toMap(),
            _sale(ref: 's2', at: DateTime.utc(2026, 1, 1, 10)).toMap(),
          ],
          'payments': [_payment(ref: 'p1', at: DateTime.utc(2026, 1, 1, 11)).toMap()],
        }),
      );
      final reloaded = _container(
        onSale: (call) async {
          order.add(call['client_ref'] as String);
          if (offline) {
            throw Exception('SocketException: Failed host lookup');
          }
          return 'ok';
        },
        onPayment: (call) async {
          order.add(call['client_ref'] as String);
          if (offline) {
            throw Exception('SocketException: Failed host lookup');
          }
          return 'ok';
        },
      );
      final state = await _loadOutbox(reloaded);
      expect(state.totalCount, 3);

      await reloaded.read(offlineOutboxProvider.notifier).retryAll();
      expect(order, ['s1']);
      final pending = reloaded.read(offlineOutboxProvider).value!;
      expect(pending.pendingCount, 3);
      expect(pending.needsFixingCount, 0);

      offline = false;
      order.clear();
      await reloaded.read(offlineOutboxProvider.notifier).retryAll();
      expect(order, ['s1', 's2', 'p1']);
      expect(
        reloaded.read(offlineOutboxProvider).value!.isEmpty,
        isTrue,
      );
    });

    test('retry reuses the same client_ref (idempotent replay)', () async {
      SharedPreferences.setMockInitialValues({});
      final refs = <String>[];
      var fail = true;
      final container = _container(
        onSale: (call) async {
          refs.add(call['client_ref'] as String);
          if (fail) {
            throw const PostgrestException(message: 'Not allowed', code: '42501');
          }
          return 'ok';
        },
        onPayment: (call) async => 'ok',
      );
      await _loadOutbox(container);
      final notifier = container.read(offlineOutboxProvider.notifier);
      await notifier.enqueue(
        _sale(ref: 'stable-ref', at: DateTime.utc(2026, 1, 1)),
      );
      await Future<void>.delayed(Duration.zero);
      var state = container.read(offlineOutboxProvider).value!;
      expect(state.sales.first.needsFixing, isTrue);

      fail = false;
      await notifier.retryOne('stable-ref');
      state = container.read(offlineOutboxProvider).value!;
      expect(state.isEmpty, isTrue);
      expect(refs, ['stable-ref', 'stable-ref']);
    });
  });
}
