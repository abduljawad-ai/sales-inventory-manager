import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/offline_cache.dart';
import '../../core/supabase_provider.dart';
import '../auth/auth_providers.dart';

/// A repeat buyer row for the New Sale customer panel (id, name, phone and
/// their non-voided sale count in the ranking window).
class TopBuyer {
  const TopBuyer({
    required this.id,
    required this.name,
    this.phone,
    required this.saleCount,
  });

  final String id;
  final String name;
  final String? phone;
  final int saleCount;

  factory TopBuyer.fromMap(Map<String, dynamic> map) {
    return TopBuyer(
      id: map['customer_id'] as String,
      name: (map['name'] as String?) ?? '',
      phone: map['phone'] as String?,
      saleCount: (map['sale_count'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Top repeat buyers for the New Sale customer panel (last 90 days, fallback
/// to all-time when the days window is 0). Admins see the full ranking;
/// employees only see counts from their own sales (same security boundary as
/// `customer_picker()`).
final topBuyersProvider = FutureProvider<List<TopBuyer>>((ref) async {
  final client = ref.watch(supabaseProvider);

  Future<List<TopBuyer>> fetch(int days) async {
    final rows = await client.rpc(
      'top_buyers',
      params: {'p_days': days, 'p_limit': 5},
    );
    return (rows as List? ?? const [])
        .whereType<Map>()
        .map((r) => TopBuyer.fromMap(Map<String, dynamic>.from(r)))
        .toList();
  }

  try {
    final recent = await fetch(90);
    if (recent.length >= 5) return recent;
    // "Last 90 days, fall back to all-time": top up with all-time buyers when
    // there is not enough recent activity (a newer shop, or a quiet window).
    final allTime = await fetch(0);
    final seen = {for (final b in recent) b.id};
    final merged = [...recent];
    for (final b in allTime) {
      if (merged.length >= 5) break;
      if (seen.add(b.id)) merged.add(b);
    }
    return merged;
  } catch (_) {
    // Top buyers are a convenience; the picker still works without them.
    return const [];
  }
});

/// Limited saved-customer list for sale-time selection. Employees receive
/// id/name/phone from `customer_picker()` (never CNIC); admins read the
/// customer list so CNIC search works too. Cached per user on the device so
/// the picker still works offline.
final customerPickerProvider = FutureProvider<List<CustomerPickerItem>>((
  ref,
) async {
  final client = ref.watch(supabaseProvider);
  final profile = ref.watch(authProfileProvider);
  final isAdmin = profile?.isAdmin ?? false;
  final raw = await cachedRaw(
    userId: profile?.id,
    key: 'customer_picker',
    fetch: () async {
      if (isAdmin) {
        final rows = await client
            .from('customers')
            .select('id, name, phone, cnic')
            .order('name', ascending: true);
        return (rows as List? ?? const [])
            .whereType<Map>()
            .map((r) => Map<String, dynamic>.from(r))
            .toList();
      }
      final rows = await client.rpc('customer_picker');
      return (rows as List? ?? const [])
          .whereType<Map>()
          .map((r) => Map<String, dynamic>.from(r))
          .toList();
    },
  );
  return (raw as List? ?? const [])
      .whereType<Map>()
      .map((r) => CustomerPickerItem.fromMap(Map<String, dynamic>.from(r)))
      .toList();
});

/// Admin customer list, merged with live balances and next due date.
final adminCustomersProvider =
    AsyncNotifierProvider<AdminCustomersController, List<CustomerRecord>>(
      AdminCustomersController.new,
    );

class AdminCustomersController extends AsyncNotifier<List<CustomerRecord>> {
  RealtimeChannel? _customersChannel;
  RealtimeChannel? _paymentsChannel;
  RealtimeChannel? _salesChannel;
  RealtimeChannel? _plansChannel;
  RealtimeChannel? _installmentsChannel;
  AppLifecycleListener? _lifecycle;
  bool _refreshing = false;
  bool _pending = false;
  bool _disposed = false;

  @override
  Future<List<CustomerRecord>> build() async {
    final client = ref.watch(supabaseProvider);
    final profile = ref.watch(authProfileProvider);
    _disposed = false;
    _refreshing = false;
    _pending = false;
    if (profile == null || !profile.isAdmin) return const [];

    void onChange() => unawaited(refresh());

    _customersChannel = client
        .channel('admin-customers-${identityHashCode(this)}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'customers',
          callback: (_) => onChange(),
        )
        .subscribe();
    _paymentsChannel = client
        .channel('admin-customer-payments-${identityHashCode(this)}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'customer_payments',
          callback: (_) => onChange(),
        )
        .subscribe();
    _salesChannel = client
        .channel('admin-customer-sales-${identityHashCode(this)}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'sales',
          callback: (_) => onChange(),
        )
        .subscribe();
    _plansChannel = client
        .channel('admin-customer-plans-${identityHashCode(this)}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'installment_plans',
          callback: (_) => onChange(),
        )
        .subscribe();
    _installmentsChannel = client
        .channel('admin-customer-installments-${identityHashCode(this)}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'installments',
          callback: (_) => onChange(),
        )
        .subscribe();
    _lifecycle = AppLifecycleListener(onResume: onChange);
    ref.onDispose(() {
      _disposed = true;
      _lifecycle?.dispose();
      _lifecycle = null;
      final channels = [
        _customersChannel,
        _paymentsChannel,
        _salesChannel,
        _plansChannel,
        _installmentsChannel,
      ];
      _customersChannel = null;
      _paymentsChannel = null;
      _salesChannel = null;
      _plansChannel = null;
      _installmentsChannel = null;
      for (final ch in channels) {
        if (ch != null) unawaited(client.removeChannel(ch));
      }
    });

    return _fetch();
  }

  Future<List<CustomerRecord>> _fetch() async {
    final client = ref.read(supabaseProvider);
    final userId = ref.read(authProfileProvider)?.id;
    final raw = await cachedRaw(
      userId: userId,
      key: 'customers',
      fetch: () async {
        final results = await Future.wait<dynamic>([
          client.from('customers').select('*').order('name', ascending: true),
          client
              .from('customer_balances')
              .select('customer_id, balance, next_reminder_date'),
          client
              .from('installment_plans')
              .select(
                'customer_id, status, installments(due_date, amount, paid_amount)',
              )
              .eq('status', 'active'),
        ]);
        return results;
      },
    );
    final results = raw as List;
    final balances = <String, Map<String, dynamic>>{};
    for (final raw in results[1] as List) {
      final map = Map<String, dynamic>.from(raw as Map);
      balances[map['customer_id'] as String] = map;
    }
    final nextDue = <String, DateTime>{};
    for (final raw in results[2] as List) {
      final plan = Map<String, dynamic>.from(raw as Map);
      final customerId = plan['customer_id'] as String?;
      if (customerId == null) continue;
      final installments = plan['installments'];
      if (installments is! List) continue;
      for (final item in installments) {
        if (item is! Map) continue;
        final amount = (item['amount'] as num?)?.toDouble() ?? 0;
        final paid = (item['paid_amount'] as num?)?.toDouble() ?? 0;
        if (paid >= amount - 0.005) continue;
        final due = parseDateOnly(item['due_date']);
        if (due == null) continue;
        final current = nextDue[customerId];
        if (current == null || due.isBefore(current)) {
          nextDue[customerId] = due;
        }
      }
    }
    final list = <CustomerRecord>[];
    for (final raw in results[0] as List) {
      final map = Map<String, dynamic>.from(raw as Map);
      final id = map['id'] as String;
      final row = {...map};
      final bal = balances[id];
      if (bal != null) {
        row['balance'] = bal['balance'];
        if (bal['next_reminder_date'] != null) {
          row['next_reminder_date'] = bal['next_reminder_date'];
        }
      }
      final record = CustomerRecord.fromMap(row);
      final emiDue = nextDue[id];
      final simpleDue = record.nextReminderDate;
      final earliest = emiDue == null
          ? simpleDue
          : simpleDue == null
          ? emiDue
          : (emiDue.isBefore(simpleDue) ? emiDue : simpleDue);
      list.add(
        CustomerRecord(
          id: record.id,
          name: record.name,
          cnic: record.cnic,
          phone: record.phone,
          address: record.address,
          email: record.email,
          notes: record.notes,
          openingBalance: record.openingBalance,
          balance: record.balance,
          nextReminderDate: earliest,
          createdAt: record.createdAt,
          updatedAt: record.updatedAt,
        ),
      );
    }
    return list;
  }

  Future<void> refresh() async {
    if (_disposed) return;
    if (_refreshing) {
      _pending = true;
      return;
    }
    _refreshing = true;
    try {
      do {
        _pending = false;
        final list = await _fetch();
        if (_disposed) return;
        state = AsyncData(list);
      } while (_pending && !_disposed);
    } catch (_) {
      if (_disposed) return;
      if (!state.hasValue) rethrow;
    } finally {
      _refreshing = false;
    }
  }
}

/// Full admin customer profile: all sales, payments, plans, phones.
final customerProfileProvider = FutureProvider.autoDispose
    .family<CustomerProfileData, String>((ref, customerId) async {
      ref.watch(adminCustomersProvider);
      final client = ref.watch(supabaseProvider);
      final userId = ref.watch(authProfileProvider)?.id;

      final raw = await cachedRaw(
        userId: userId,
        key: 'customer_profile_$customerId',
        fetch: () async {
          return Future.wait<dynamic>([
            client
                .from('customers')
                .select('*')
                .eq('id', customerId)
                .maybeSingle(),
            client
                .from('customer_balances')
                .select('balance, next_reminder_date')
                .eq('customer_id', customerId)
                .maybeSingle(),
            client
                .from('sales')
                .select(
                  'id, created_at, total, voided, on_credit, note, '
                  'next_reminder_date, reminder_note, down_payment, '
                  'payment_methods!sales_payment_method_id_fkey(name), '
                  'sold_by_profile:profiles!sales_sold_by_fkey(full_name), '
                  'sale_reminder_logs(*), '
                  'sale_items(product_name, qty, unit_price, list_price, '
                  'products(id, thumb_path, track_mode, imei, imei2))',
                )
                .eq('customer_id', customerId)
                .order('created_at', ascending: false),
            client
                .from('customer_payments')
                .select(
                  'id, created_at, paid_date, amount, note, payment_methods(name)',
                )
                .eq('customer_id', customerId)
                .order('created_at', ascending: false),
            client
                .from('installment_plans')
                .select('*, payment_methods(name), installments(*)')
                .eq('customer_id', customerId)
                .order('created_at', ascending: false),
            client
                .from('phone_purchases')
                .select('*, products(name, imei, imei2)')
                .eq('seller_customer_id', customerId)
                .order('purchased_at', ascending: false),
          ]);
        },
      );
      final results = raw as List;

      final rawCustomer = results[0] as Map<String, dynamic>?;
      if (rawCustomer == null) throw StateError('customer_not_found');
      final customerRow = Map<String, dynamic>.from(rawCustomer);
      final bal = results[1] as Map<String, dynamic>?;
      if (bal != null) {
        customerRow['balance'] = bal['balance'];
        if (bal['next_reminder_date'] != null) {
          customerRow['next_reminder_date'] = bal['next_reminder_date'];
        }
      }
      final customer = CustomerRecord.fromMap(customerRow);

      final sales = <CustomerSaleRecord>[];
      final phonesSold = <CustomerPhoneEvent>[];
      for (final raw in results[2] as List) {
        final map = Map<String, dynamic>.from(raw as Map);
        final method = _embeddedMap(map['payment_methods']);
        final logs = <ReminderLogEntry>[];
        final rawLogs = map['sale_reminder_logs'];
        if (rawLogs is List) {
          for (final l in rawLogs) {
            if (l is Map) {
              logs.add(ReminderLogEntry.fromMap(Map<String, dynamic>.from(l)));
            }
          }
        }
        logs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final lines = _linesFrom(map['sale_items']);
        final saleId = map['id'] as String;
        final createdAt = DateTime.parse(map['created_at'] as String);
        final voided = (map['voided'] as bool?) ?? false;
        sales.add(
          CustomerSaleRecord(
            id: saleId,
            createdAt: createdAt,
            total: (map['total'] as num?)?.toDouble() ?? 0,
            voided: voided,
            onCredit: (map['on_credit'] as bool?) ?? false,
            paymentMethodName: (method?['name'] as String?) ?? '',
            soldByName: _fullNameFrom(
              map['sold_by_profile'] ?? map['profiles'],
            ),
            note: map['note'] as String?,
            lines: lines,
            nextReminderDate: parseDateOnly(map['next_reminder_date']),
            reminderNote: map['reminder_note'] as String?,
            downPayment: (map['down_payment'] as num?)?.toDouble() ?? 0,
            reminderLogs: logs,
          ),
        );
        for (final line in lines) {
          if (!line.isUnit) continue;
          phonesSold.add(
            CustomerPhoneEvent(
              productId: line.productId ?? '',
              productName: line.productName,
              imei: line.imei,
              imei2: line.imei2,
              date: createdAt,
              amount: line.unitPrice * line.qty,
              saleId: saleId,
              voided: voided,
            ),
          );
        }
      }

      final payments = <CustomerPaymentRecord>[];
      for (final raw in results[3] as List) {
        final map = Map<String, dynamic>.from(raw as Map);
        final method = _embeddedMap(map['payment_methods']);
        payments.add(
          CustomerPaymentRecord(
            id: map['id'] as String,
            createdAt: DateTime.parse(map['created_at'] as String),
            paidDate: parseDateOnly(map['paid_date']),
            amount: (map['amount'] as num?)?.toDouble() ?? 0,
            paymentMethodName: (method?['name'] as String?) ?? '',
            note: map['note'] as String?,
          ),
        );
      }

      final plans = <EmiPlan>[];
      for (final raw in results[4] as List) {
        final map = Map<String, dynamic>.from(raw as Map);
        final method = _embeddedMap(map['payment_methods']);
        plans.add(
          EmiPlan.fromMap(
            map,
            downPaymentMethodName: method?['name'] as String?,
          ),
        );
      }

      final phonesBought = <CustomerPhoneEvent>[];
      for (final raw in results[5] as List) {
        final map = Map<String, dynamic>.from(raw as Map);
        final product = _embeddedMap(map['products']);
        phonesBought.add(
          CustomerPhoneEvent(
            productId: map['product_id'] as String,
            productName: (product?['name'] as String?) ?? '',
            imei: product?['imei'] as String?,
            imei2: product?['imei2'] as String?,
            date:
                DateTime.tryParse((map['purchased_at'] as String?) ?? '') ??
                DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
            amount: (map['purchase_price'] as num?)?.toDouble() ?? 0,
          ),
        );
      }

      return CustomerProfileData(
        customer: customer,
        sales: sales,
        payments: payments,
        plans: plans,
        phonesBought: phonesBought,
        phonesSold: phonesSold,
      );
    });

Map<String, dynamic>? _embeddedMap(Object? raw) {
  if (raw is Map) return Map<String, dynamic>.from(raw);
  if (raw is List && raw.isNotEmpty && raw.first is Map) {
    return Map<String, dynamic>.from(raw.first as Map);
  }
  return null;
}

String _fullNameFrom(Object? embedded) {
  if (embedded is Map) return (embedded['full_name'] as String?) ?? '';
  if (embedded is List && embedded.isNotEmpty) {
    final first = embedded.first;
    if (first is Map) return (first['full_name'] as String?) ?? '';
  }
  return '';
}

List<SaleLine> _linesFrom(Object? raw) {
  if (raw is! List) return const [];
  return raw
      .whereType<Map>()
      .map((e) => SaleLine.fromMap(Map<String, dynamic>.from(e)))
      .toList();
}

class CustomerRepository {
  CustomerRepository(this._client);

  final SupabaseClient _client;

  Future<String> adminCreateCustomer(Map<String, dynamic> fields) async {
    final res = await _client.rpc(
      'admin_create_customer',
      params: {'p_fields': fields},
    );
    return res as String;
  }

  Future<void> adminUpdateCustomer(
    String id,
    Map<String, dynamic> fields,
  ) async {
    await _client.rpc(
      'admin_update_customer',
      params: {'p_id': id, 'p_fields': fields},
    );
  }

  Future<void> adminDeleteCustomer(String id) async {
    await _client.rpc('admin_delete_customer', params: {'p_id': id});
  }

  Future<void> updateSaleCustomer({
    required String saleId,
    String? customerId,
    String? customerName,
  }) async {
    await _client.rpc(
      'update_sale_customer',
      params: {
        'p_sale_id': saleId,
        'p_customer_id': customerId,
        'p_customer_name': customerName,
      },
    );
  }
}

final customerRepositoryProvider = Provider<CustomerRepository>((ref) {
  return CustomerRepository(ref.watch(supabaseProvider));
});
