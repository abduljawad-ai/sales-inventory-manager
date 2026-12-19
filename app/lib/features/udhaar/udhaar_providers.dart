import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/models.dart';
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

    _lifecycle = AppLifecycleListener(onResume: onChange);
    ref.onDispose(() {
      _disposed = true;
      _lifecycle?.dispose();
      _lifecycle = null;
      final channels = [_customersChannel, _paymentsChannel, _salesChannel];
      _customersChannel = null;
      _paymentsChannel = null;
      _salesChannel = null;
      for (final ch in channels) {
        if (ch != null) unawaited(client.removeChannel(ch));
      }
    });

    return _fetch();
  }

  Future<List<UdhaarCustomer>> _fetch() async {
    final client = ref.read(supabaseProvider);
    final rows = await client
        .from('customer_balances')
        .select('customer_id, name, phone, balance')
        .gt('balance', 0)
        .order('balance', ascending: false)
        .order('name', ascending: true);
    return (rows as List)
        .map((r) => UdhaarCustomer.fromMap(Map<String, dynamic>.from(r as Map)))
        .toList();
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

/// One customer's balance + full udhaar history (credit sales and payments),
/// newest first. Refetches whenever the live customer list updates.
final customerLedgerProvider = FutureProvider.autoDispose
    .family<CustomerLedger, String>((ref, customerId) async {
      ref.watch(udhaarCustomersProvider);
      final client = ref.watch(supabaseProvider);

      final results = await Future.wait<dynamic>([
        client
            .from('customer_balances')
            .select('customer_id, name, phone, balance')
            .eq('customer_id', customerId)
            .maybeSingle(),
        client
            .from('sales')
            .select(
              'id, created_at, total, voided, note, payment_methods(name), '
              'sale_items(product_name, qty, unit_price, list_price)',
            )
            .eq('customer_id', customerId)
            .eq('on_credit', true)
            .order('created_at', ascending: false),
        client
            .from('customer_payments')
            .select('id, created_at, amount, note, payment_methods(name)')
            .eq('customer_id', customerId)
            .order('created_at', ascending: false),
      ]);

      final row = results[0] as Map<String, dynamic>?;
      if (row == null) throw StateError('customer_not_found');
      final customer = UdhaarCustomer.fromMap(Map<String, dynamic>.from(row));

      final entries = <CustomerLedgerEntry>[];

      for (final raw in results[1] as List) {
        final map = Map<String, dynamic>.from(raw as Map);
        final method = map['payment_methods'];
        String methodName = '';
        if (method is Map) {
          methodName = (method['name'] as String?) ?? '';
        }
        final rawItems = map['sale_items'];
        final lines = <SaleLine>[];
        if (rawItems is List) {
          for (final item in rawItems) {
            if (item is Map) {
              lines.add(SaleLine.fromMap(Map<String, dynamic>.from(item)));
            }
          }
        }
        entries.add(
          CustomerLedgerEntry(
            id: map['id'] as String,
            createdAt: DateTime.parse(map['created_at'] as String),
            isPayment: false,
            amount: (map['total'] as num?)?.toDouble() ?? 0,
            paymentMethodName: methodName,
            note: map['note'] as String?,
            voided: (map['voided'] as bool?) ?? false,
            lines: lines,
          ),
        );
      }

      for (final raw in results[2] as List) {
        final map = Map<String, dynamic>.from(raw as Map);
        final method = map['payment_methods'];
        String methodName = '';
        if (method is Map) {
          methodName = (method['name'] as String?) ?? '';
        }
        entries.add(
          CustomerLedgerEntry(
            id: map['id'] as String,
            createdAt: DateTime.parse(map['created_at'] as String),
            isPayment: true,
            amount: (map['amount'] as num?)?.toDouble() ?? 0,
            paymentMethodName: methodName,
            note: map['note'] as String?,
          ),
        );
      }

      entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return CustomerLedger(customer: customer, entries: entries);
    });

class UdhaarRepository {
  UdhaarRepository(this._client);

  final SupabaseClient _client;

  Future<String> recordCustomerPayment({
    required String clientRef,
    required String customerId,
    required double amount,
    required String paymentMethodId,
    String? note,
  }) async {
    final res = await _client.rpc(
      'record_customer_payment',
      params: {
        'p_client_ref': clientRef,
        'p_customer_id': customerId,
        'p_amount': amount,
        'p_payment_method_id': paymentMethodId,
        'p_note': note,
      },
    );
    return res as String;
  }
}

final udhaarRepositoryProvider = Provider<UdhaarRepository>((ref) {
  return UdhaarRepository(ref.watch(supabaseProvider));
});
