import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/offline_cache.dart';
import '../../core/supabase_provider.dart';
import '../auth/auth_providers.dart';

enum InstallmentsFilter { active, overdue, paid, all }

/// One installment plan enriched with its customer, sale items and the
/// customer's combined balance for the Installments list page.
class InstallmentPlanRow {
  const InstallmentPlanRow({
    required this.plan,
    required this.customerName,
    this.customerCnic,
    this.customerPhone,
    this.lines = const [],
    this.customerBalance = 0,
    this.customerInstallmentUnpaid = 0,
    this.saleVoided = false,
  });

  final EmiPlan plan;
  final String customerName;
  final String? customerCnic;
  final String? customerPhone;
  final List<SaleLine> lines;

  /// Combined `customer_balances.balance` (plain udhaar + installments).
  final double customerBalance;

  /// Unpaid total across all active plans for this customer.
  final double customerInstallmentUnpaid;
  final bool saleVoided;

  String get customerId => plan.customerId;
  double get remaining => plan.remainingBalance;
  bool get hasPlainUdhaar =>
      customerBalance - customerInstallmentUnpaid > 0.005;
}

class InstallmentPaymentHistoryRow {
  const InstallmentPaymentHistoryRow({
    required this.installmentId,
    required this.installmentSeq,
    required this.amount,
    required this.createdAt,
    this.paidDate,
    this.methodName = '',
    this.note,
  });

  final String installmentId;
  final int installmentSeq;
  final double amount;
  final DateTime createdAt;
  final DateTime? paidDate;
  final String methodName;
  final String? note;
}

class InstallmentPlanDetail {
  const InstallmentPlanDetail({
    required this.plan,
    required this.customerName,
    this.customerCnic,
    this.customerPhone,
    this.saleLines = const [],
    this.customerBalance = 0,
    this.customerInstallmentUnpaid = 0,
    this.payments = const [],
    this.saleVoided = false,
  });

  final EmiPlan plan;
  final String customerName;
  final String? customerCnic;
  final String? customerPhone;
  final List<SaleLine> saleLines;
  final double customerBalance;
  final double customerInstallmentUnpaid;
  final List<InstallmentPaymentHistoryRow> payments;
  final bool saleVoided;

  bool get hasPlainUdhaar =>
      customerBalance - customerInstallmentUnpaid > 0.005;
}

bool _planHasOverdue(EmiPlan plan, DateTime today) {
  if (!plan.isActive || plan.isFullyPaid) return false;
  return plan.installments.any(
    (i) => !i.isPaid && daysBetweenDateOnly(i.dueDate, today) < 0,
  );
}

bool matchesInstallmentsFilter(
  EmiPlan plan,
  InstallmentsFilter filter,
  DateTime today,
) {
  final open = plan.isActive && plan.remainingBalance > 0.005;
  switch (filter) {
    case InstallmentsFilter.active:
      return open;
    case InstallmentsFilter.overdue:
      return open && _planHasOverdue(plan, today);
    case InstallmentsFilter.paid:
      return plan.isActive && plan.isFullyPaid;
    case InstallmentsFilter.all:
      return true;
  }
}

bool matchesInstallmentSearch(InstallmentPlanRow row, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  final qNorm = normalizeCnic(query);
  bool has(String? raw) {
    if (raw == null || raw.isEmpty) return false;
    if (raw.toLowerCase().contains(q)) return true;
    return qNorm.isNotEmpty && normalizeCnic(raw).contains(qNorm);
  }

  if (has(row.customerName) ||
      has(row.customerCnic) ||
      has(row.customerPhone)) {
    return true;
  }
  for (final line in row.lines) {
    if (has(line.productName) || has(line.imei) || has(line.imei2)) {
      return true;
    }
  }
  return false;
}

List<InstallmentPlanRow> filterInstallmentRows(
  List<InstallmentPlanRow> rows, {
  required InstallmentsFilter filter,
  required String query,
  required DateTime today,
}) {
  return rows
      .where(
        (row) =>
            matchesInstallmentsFilter(row.plan, filter, today) &&
            matchesInstallmentSearch(row, query),
      )
      .toList();
}

/// All installment plans for the admin Installments page, live-refreshed.
final installmentsListProvider =
    AsyncNotifierProvider<InstallmentsListController, List<InstallmentPlanRow>>(
      InstallmentsListController.new,
    );

class InstallmentsListController extends AsyncNotifier<List<InstallmentPlanRow>> {
  RealtimeChannel? _plansChannel;
  RealtimeChannel? _installmentsChannel;
  RealtimeChannel? _salesChannel;
  RealtimeChannel? _paymentsChannel;
  AppLifecycleListener? _lifecycle;
  bool _refreshing = false;
  bool _pending = false;
  bool _disposed = false;

  @override
  Future<List<InstallmentPlanRow>> build() async {
    final client = ref.watch(supabaseProvider);
    final profile = ref.watch(authProfileProvider);
    _disposed = false;
    _refreshing = false;
    _pending = false;
    if (profile == null || !profile.isAdmin) return const [];

    void onChange() => unawaited(refresh());

    _plansChannel = client
        .channel('installments-plans-${identityHashCode(this)}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'installment_plans',
          callback: (_) => onChange(),
        )
        .subscribe();
    _installmentsChannel = client
        .channel('installments-installments-${identityHashCode(this)}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'installments',
          callback: (_) => onChange(),
        )
        .subscribe();
    _salesChannel = client
        .channel('installments-sales-${identityHashCode(this)}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'sales',
          callback: (_) => onChange(),
        )
        .subscribe();
    _paymentsChannel = client
        .channel('installments-payments-${identityHashCode(this)}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'customer_payments',
          callback: (_) => onChange(),
        )
        .subscribe();
    _lifecycle = AppLifecycleListener(onResume: onChange);
    ref.onDispose(() {
      _disposed = true;
      _lifecycle?.dispose();
      _lifecycle = null;
      final channels = [
        _plansChannel,
        _installmentsChannel,
        _salesChannel,
        _paymentsChannel,
      ];
      _plansChannel = null;
      _installmentsChannel = null;
      _salesChannel = null;
      _paymentsChannel = null;
      for (final ch in channels) {
        if (ch != null) unawaited(client.removeChannel(ch));
      }
    });

    return _fetch();
  }

  Future<List<InstallmentPlanRow>> _fetch() async {
    final client = ref.read(supabaseProvider);
    final userId = ref.read(authProfileProvider)?.id;
    final raw = await cachedRaw(
      userId: userId,
      key: 'installments',
      fetch: () async => Future.wait<dynamic>([
        client
            .from('installment_plans')
            .select(
              '*, payment_methods(name), installments(*), '
              'customers(name, cnic, phone), '
              'sales(id, voided, total, created_at, sale_items(product_name, qty, unit_price, products(id, thumb_path, track_mode, imei, imei2)))',
            )
            .order('created_at', ascending: false),
        client.from('customer_balances').select('customer_id, balance'),
      ]),
    );
    final results = raw as List;

    final balances = <String, double>{};
    for (final raw in results[1] as List) {
      final map = Map<String, dynamic>.from(raw as Map);
      final id = map['customer_id'] as String?;
      if (id != null) {
        balances[id] = (map['balance'] as num?)?.toDouble() ?? 0;
      }
    }

    final unpaidByCustomer = <String, double>{};
    for (final raw in results[0] as List) {
      final map = Map<String, dynamic>.from(raw as Map);
      final method = _embeddedMap(map['payment_methods']);
      final plan = EmiPlan.fromMap(
        map,
        downPaymentMethodName: method?['name'] as String?,
      );
      if (plan.isActive) {
        unpaidByCustomer[plan.customerId] =
            (unpaidByCustomer[plan.customerId] ?? 0) + plan.remainingBalance;
      }
    }

    final rows = <InstallmentPlanRow>[];
    for (final raw in results[0] as List) {
      final map = Map<String, dynamic>.from(raw as Map);
      final method = _embeddedMap(map['payment_methods']);
      final plan = EmiPlan.fromMap(
        map,
        downPaymentMethodName: method?['name'] as String?,
      );
      final customer = _embeddedMap(map['customers']);
      final sale = _embeddedMap(map['sales']);
      final lines = _linesFrom(sale?['sale_items']);
      rows.add(
        InstallmentPlanRow(
          plan: plan,
          customerName: (customer?['name'] as String?) ?? '',
          customerCnic: customer?['cnic'] as String?,
          customerPhone: customer?['phone'] as String?,
          lines: lines,
          customerBalance: balances[plan.customerId] ?? 0,
          customerInstallmentUnpaid:
              unpaidByCustomer[plan.customerId] ?? plan.remainingBalance,
          saleVoided: (sale?['voided'] as bool?) ?? false,
        ),
      );
    }
    return rows;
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

/// One plan with customer, sale items, progress and payment history for the
/// Installments → plan detail page.
final installmentPlanDetailProvider = FutureProvider.autoDispose
    .family<InstallmentPlanDetail, String>((ref, planId) async {
      ref.watch(installmentsListProvider);
      final client = ref.watch(supabaseProvider);
      final userId = ref.watch(authProfileProvider)?.id;
      final cached = await cachedRaw(
        userId: userId,
        key: 'plan_detail_$planId',
        fetch: () async {
          final rawPlan = await client
              .from('installment_plans')
              .select(
                '*, payment_methods(name), installments(*), '
                'customers(name, cnic, phone), '
                'sales(id, voided, total, created_at, sale_items(product_name, qty, unit_price, products(id, thumb_path, track_mode, imei, imei2)))',
              )
              .eq('id', planId)
              .maybeSingle();
          if (rawPlan == null) throw StateError('plan_not_found');
          final map = Map<String, dynamic>.from(rawPlan);
          final method = _embeddedMap(map['payment_methods']);
          final plan = EmiPlan.fromMap(
            map,
            downPaymentMethodName: method?['name'] as String?,
          );
          final installmentIds = plan.installments.map((i) => i.id).toList();
          final results = await Future.wait<dynamic>([
            client
                .from('customer_balances')
                .select('balance')
                .eq('customer_id', plan.customerId)
                .maybeSingle(),
            client
                .from('installment_plans')
                .select('installments(amount, paid_amount)')
                .eq('customer_id', plan.customerId)
                .eq('status', 'active'),
            if (installmentIds.isEmpty)
              Future.value(const <dynamic>[])
            else
              client
                  .from('installment_payments')
                  .select(
                    'id, installment_id, amount, paid_date, created_at, '
                    'customer_payments(id, created_at, note, payment_methods(name))',
                  )
                  .inFilter('installment_id', installmentIds)
                  .order('created_at', ascending: false),
          ]);
          return [rawPlan, results];
        },
      );
      final cachedList = cached as List;
      final rawPlan = cachedList[0] as Map;
      final results = cachedList[1] as List;
      final map = Map<String, dynamic>.from(rawPlan);
      final method = _embeddedMap(map['payment_methods']);
      final plan = EmiPlan.fromMap(
        map,
        downPaymentMethodName: method?['name'] as String?,
      );
      final customer = _embeddedMap(map['customers']);
      final sale = _embeddedMap(map['sales']);
      final lines = _linesFrom(sale?['sale_items']);

      final balanceRow = results[0] as Map<String, dynamic>?;
      final customerBalance =
          (balanceRow?['balance'] as num?)?.toDouble() ?? 0;

      var customerUnpaid = 0.0;
      for (final raw in results[1] as List) {
        final planMap = Map<String, dynamic>.from(raw as Map);
        final insts = planMap['installments'];
        if (insts is! List) continue;
        for (final item in insts) {
          if (item is! Map) continue;
          final amount = (item['amount'] as num?)?.toDouble() ?? 0;
          final paid = (item['paid_amount'] as num?)?.toDouble() ?? 0;
          if (paid < amount - 0.005) customerUnpaid += amount - paid;
        }
      }

      final seqById = {
        for (final inst in plan.installments) inst.id: inst.seq,
      };
      final payments = <InstallmentPaymentHistoryRow>[];
      for (final raw in results[2] as List) {
        final row = Map<String, dynamic>.from(raw as Map);
        final payment = _embeddedMap(row['customer_payments']);
        final payMethod = _embeddedMap(payment?['payment_methods']);
        final createdRaw =
            (payment?['created_at'] as String?) ?? (row['created_at'] as String?);
        final installmentId = row['installment_id'] as String? ?? '';
        payments.add(
          InstallmentPaymentHistoryRow(
            installmentId: installmentId,
            installmentSeq: seqById[installmentId] ?? 0,
            amount: (row['amount'] as num?)?.toDouble() ?? 0,
            createdAt:
                DateTime.tryParse(createdRaw ?? '') ??
                DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
            paidDate:
                parseDateOnly(row['paid_date']) ??
                parseDateOnly(payment?['paid_date']),
            methodName: (payMethod?['name'] as String?) ?? '',
            note: payment?['note'] as String?,
          ),
        );
      }
      payments.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      return InstallmentPlanDetail(
        plan: plan,
        customerName: (customer?['name'] as String?) ?? '',
        customerCnic: customer?['cnic'] as String?,
        customerPhone: customer?['phone'] as String?,
        saleLines: lines,
        customerBalance: customerBalance,
        customerInstallmentUnpaid: customerUnpaid,
        payments: payments,
        saleVoided: (sale?['voided'] as bool?) ?? false,
      );
    });

Map<String, dynamic>? _embeddedMap(Object? raw) {
  if (raw is Map) return Map<String, dynamic>.from(raw);
  if (raw is List && raw.isNotEmpty && raw.first is Map) {
    return Map<String, dynamic>.from(raw.first as Map);
  }
  return null;
}

List<SaleLine> _linesFrom(Object? raw) {
  if (raw is! List) return const [];
  return raw
      .whereType<Map>()
      .map((e) => SaleLine.fromMap(Map<String, dynamic>.from(e)))
      .toList();
}
