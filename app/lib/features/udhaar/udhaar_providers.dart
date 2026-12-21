import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/offline_cache.dart';
import '../../core/supabase_provider.dart';
import '../auth/auth_providers.dart';

/// Customers who still owe money (`customer_balances` view), biggest debt
/// first. Admin only — RLS hides every row from employees.
final udhaarCustomersProvider =
    AsyncNotifierProvider<UdhaarCustomersController, List<UdhaarCustomer>>(
      UdhaarCustomersController.new,
    );

class UdhaarCustomersController extends AsyncNotifier<List<UdhaarCustomer>> {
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
  Future<List<UdhaarCustomer>> build() async {
    final client = ref.watch(supabaseProvider);
    final profile = ref.watch(authProfileProvider);
    _disposed = false;
    _refreshing = false;
    _pending = false;
    if (profile == null || !profile.isAdmin) return const [];

    void onChange() => unawaited(refresh());

    _customersChannel = client
        .channel('udhaar-customers-${identityHashCode(this)}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'customers',
          callback: (_) => onChange(),
        )
        .subscribe();

    _paymentsChannel = client
        .channel('udhaar-payments-${identityHashCode(this)}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'customer_payments',
          callback: (_) => onChange(),
        )
        .subscribe();

    _salesChannel = client
        .channel('udhaar-sales-${identityHashCode(this)}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'sales',
          callback: (_) => onChange(),
        )
        .subscribe();

    _plansChannel = client
        .channel('udhaar-plans-${identityHashCode(this)}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'installment_plans',
          callback: (_) => onChange(),
        )
        .subscribe();

    _installmentsChannel = client
        .channel('udhaar-installments-${identityHashCode(this)}')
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

  Future<List<UdhaarCustomer>> _fetch() async {
    final client = ref.read(supabaseProvider);
    final userId = ref.read(authProfileProvider)?.id;
    final raw = await cachedRaw(
      userId: userId,
      key: 'udhaar',
      fetch: () async => Future.wait<dynamic>([
        client
            .from('customer_balances')
            .select('customer_id, name, phone, balance, next_reminder_date')
            .gt('balance', 0)
            .order('balance', ascending: false)
            .order('name', ascending: true),
        client
            .from('installment_plans')
            .select(
              'customer_id, status, installments(due_date, amount, paid_amount)',
            )
            .eq('status', 'active'),
      ]),
    );
    final results = raw as List;

    final emiDue = <String, DateTime>{};
    final emiUnpaid = <String, double>{};
    for (final raw in results[1] as List) {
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
        final left = amount - paid;
        if (left > 0) {
          emiUnpaid[customerId] = (emiUnpaid[customerId] ?? 0) + left;
        }
        final due = parseDateOnly(item['due_date']);
        if (due == null) continue;
        final current = emiDue[customerId];
        if (current == null || due.isBefore(current)) {
          emiDue[customerId] = due;
        }
      }
    }

    return (results[0] as List).map((raw) {
      final map = Map<String, dynamic>.from(raw as Map);
      final customer = UdhaarCustomer.fromMap(map);
      final due = emiDue[customer.id];
      final simple = customer.nextReminderDate;
      final earliest = due == null
          ? simple
          : simple == null
          ? due
          : (due.isBefore(simple) ? due : simple);
      return UdhaarCustomer(
        id: customer.id,
        name: customer.name,
        phone: customer.phone,
        balance: customer.balance,
        nextReminderDate: simple,
        nextDueDate: earliest,
        installmentUnpaid: emiUnpaid[customer.id] ?? 0,
      );
    }).toList();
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

/// Plain-udhaar customers only (combined balance minus unpaid installments),
/// with plain reminder dates. Used by the Udhaar page; Dashboard and Reports
/// keep using the combined [udhaarCustomersProvider].
final plainUdhaarCustomersProvider =
    Provider<AsyncValue<List<UdhaarCustomer>>>((ref) {
      final async = ref.watch(udhaarCustomersProvider);
      return async.whenData((list) {
        final plain = <UdhaarCustomer>[];
        for (final c in list) {
          final remaining = c.balance - c.installmentUnpaid;
          if (remaining <= 0.005) continue;
          plain.add(
            UdhaarCustomer(
              id: c.id,
              name: c.name,
              phone: c.phone,
              balance: remaining,
              nextReminderDate: c.nextReminderDate,
              installmentUnpaid: c.installmentUnpaid,
            ),
          );
        }
        plain.sort((a, b) {
          final byBalance = b.balance.compareTo(a.balance);
          return byBalance != 0 ? byBalance : a.name.compareTo(b.name);
        });
        return plain;
      });
    });

/// One customer's balance + full udhaar history (credit sales, payments and
/// EMI plans), newest first. Refetches whenever the live customer list updates.
final customerLedgerProvider = FutureProvider.autoDispose
    .family<CustomerLedger, String>((ref, customerId) async {
      ref.watch(udhaarCustomersProvider);
      final client = ref.watch(supabaseProvider);
      final userId = ref.watch(authProfileProvider)?.id;

      final raw = await cachedRaw(
        userId: userId,
        key: 'customer_ledger_$customerId',
        fetch: () async => Future.wait<dynamic>([
          client
              .from('customer_balances')
              .select('customer_id, name, phone, balance, next_reminder_date')
              .eq('customer_id', customerId)
              .maybeSingle(),
          client
              .from('sales')
              .select(
                'id, created_at, total, voided, note, next_reminder_date, '
                'reminder_note, down_payment, payment_methods!sales_payment_method_id_fkey(name), '
                'sale_reminder_logs(*), '
                'sale_items(product_name, qty, unit_price, list_price)',
              )
              .eq('customer_id', customerId)
              .eq('on_credit', true)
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
        ]),
      );
      final results = raw as List;

      final row = results[0] as Map<String, dynamic>?;
      if (row == null) throw StateError('customer_not_found');
      final customer = UdhaarCustomer.fromMap(Map<String, dynamic>.from(row));

      final entries = <CustomerLedgerEntry>[];

      for (final raw in results[1] as List) {
        final map = Map<String, dynamic>.from(raw as Map);
        final method = _embeddedMap(map['payment_methods']);
        final rawItems = map['sale_items'];
        final lines = <SaleLine>[];
        if (rawItems is List) {
          for (final item in rawItems) {
            if (item is Map) {
              lines.add(SaleLine.fromMap(Map<String, dynamic>.from(item)));
            }
          }
        }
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
        entries.add(
          CustomerLedgerEntry(
            id: map['id'] as String,
            createdAt: DateTime.parse(map['created_at'] as String),
            isPayment: false,
            amount: (map['total'] as num?)?.toDouble() ?? 0,
            paymentMethodName: (method?['name'] as String?) ?? '',
            note: map['note'] as String?,
            voided: (map['voided'] as bool?) ?? false,
            lines: lines,
            nextReminderDate: parseDateOnly(map['next_reminder_date']),
            reminderNote: map['reminder_note'] as String?,
            downPayment: (map['down_payment'] as num?)?.toDouble() ?? 0,
            reminderLogs: logs,
          ),
        );
      }

      for (final raw in results[2] as List) {
        final map = Map<String, dynamic>.from(raw as Map);
        final method = _embeddedMap(map['payment_methods']);
        entries.add(
          CustomerLedgerEntry(
            id: map['id'] as String,
            createdAt: DateTime.parse(map['created_at'] as String),
            isPayment: true,
            amount: (map['amount'] as num?)?.toDouble() ?? 0,
            paymentMethodName: (method?['name'] as String?) ?? '',
            note: map['note'] as String?,
            paidDate: parseDateOnly(map['paid_date']),
          ),
        );
      }

      entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final plans = <EmiPlan>[];
      for (final raw in results[3] as List) {
        final map = Map<String, dynamic>.from(raw as Map);
        final method = _embeddedMap(map['payment_methods']);
        plans.add(
          EmiPlan.fromMap(
            map,
            downPaymentMethodName: method?['name'] as String?,
          ),
        );
      }

      DateTime? nextDue = customer.nextReminderDate;
      var installmentUnpaid = 0.0;
      for (final plan in plans) {
        if (!plan.isActive) continue;
        installmentUnpaid += plan.remainingBalance;
        for (final inst in plan.installments) {
          if (inst.isPaid) continue;
          if (nextDue == null || inst.dueDate.isBefore(nextDue)) {
            nextDue = inst.dueDate;
          }
        }
      }

      return CustomerLedger(
        customer: customer.copyWith(
          nextDueDate: nextDue,
          installmentUnpaid: installmentUnpaid,
        ),
        entries: entries,
        plans: plans,
      );
    });

Map<String, dynamic>? _embeddedMap(Object? raw) {
  if (raw is Map) return Map<String, dynamic>.from(raw);
  if (raw is List && raw.isNotEmpty && raw.first is Map) {
    return Map<String, dynamic>.from(raw.first as Map);
  }
  return null;
}

class UdhaarRepository {
  UdhaarRepository(this._client);

  final SupabaseClient _client;

  Future<String> recordCustomerPayment({
    required String clientRef,
    required String customerId,
    required double amount,
    required String paymentMethodId,
    String? note,
    String? paidDate,
  }) async {
    final res = await _client.rpc(
      'record_customer_payment',
      params: {
        'p_client_ref': clientRef,
        'p_customer_id': customerId,
        'p_amount': amount,
        'p_payment_method_id': paymentMethodId,
        'p_note': note,
        'p_paid_date': paidDate,
      },
    );
    return res as String;
  }

  Future<void> extendSaleReminder({
    required String saleId,
    required String newDate,
    String? note,
  }) async {
    await _client.rpc(
      'extend_sale_reminder',
      params: {'p_sale_id': saleId, 'p_new_date': newDate, 'p_note': note},
    );
  }

  Future<void> editInstallment({
    required String installmentId,
    String? dueDate,
    double? amount,
  }) async {
    await _client.rpc(
      'edit_installment',
      params: {
        'p_installment_id': installmentId,
        'p_due_date': dueDate,
        'p_amount': amount,
      },
    );
  }

  Future<void> shiftInstallmentDates({
    required String planId,
    required int days,
  }) async {
    await _client.rpc(
      'shift_installment_dates',
      params: {'p_plan_id': planId, 'p_days': days},
    );
  }
}

final udhaarRepositoryProvider = Provider<UdhaarRepository>((ref) {
  return UdhaarRepository(ref.watch(supabaseProvider));
});

class RecentRepayment {
  const RecentRepayment({
    required this.id,
    required this.customerName,
    required this.methodName,
    required this.amount,
    required this.createdAt,
  });

  final String id;
  final String customerName;
  final String methodName;
  final double amount;
  final DateTime createdAt;
}

/// Last 7 days of customer repayments (admin only via RLS).
final recentRepaymentsProvider = FutureProvider<List<RecentRepayment>>((
  ref,
) async {
  ref.watch(udhaarCustomersProvider);
  ref.watch(authProfileProvider);
  final client = ref.watch(supabaseProvider);
  final today = shopDayRange(DateTime.now());
  final from = today.from.subtract(const Duration(days: 6));
  final rows = await client
      .from('customer_payments')
      .select('id, created_at, amount, customers(name), payment_methods(name)')
      .gte('created_at', from.toIso8601String())
      .order('created_at', ascending: false)
      .limit(50);
  return (rows as List).map((raw) {
    final map = Map<String, dynamic>.from(raw as Map);
    return RecentRepayment(
      id: map['id'] as String,
      customerName: _embeddedLabel(map['customers'], 'name'),
      methodName: _embeddedLabel(map['payment_methods'], 'name'),
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }).toList();
});

String _embeddedLabel(Object? value, String key) {
  if (value is Map) return (value[key] as String?) ?? '';
  if (value is List && value.isNotEmpty && value.first is Map) {
    return ((value.first as Map)[key] as String?) ?? '';
  }
  return '';
}
