import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/supabase_provider.dart';
import '../auth/auth_providers.dart';
import '../dashboard/dashboard_providers.dart';
import '../inventory/inventory_providers.dart';
import '../udhaar/udhaar_providers.dart';
import 'sales_providers.dart';

enum SalesDateRange { today, week, month, all }

class AdminSalesFilter {
  const AdminSalesFilter({
    this.dateRange = SalesDateRange.today,
    this.employeeId,
    this.paymentMethodId,
  });

  final SalesDateRange dateRange;
  final String? employeeId;
  final String? paymentMethodId;

  AdminSalesFilter copyWith({
    SalesDateRange? dateRange,
    Object? employeeId = _unset,
    Object? paymentMethodId = _unset,
  }) {
    return AdminSalesFilter(
      dateRange: dateRange ?? this.dateRange,
      employeeId: identical(employeeId, _unset)
          ? this.employeeId
          : employeeId as String?,
      paymentMethodId: identical(paymentMethodId, _unset)
          ? this.paymentMethodId
          : paymentMethodId as String?,
    );
  }

  static const _unset = Object();
}

final adminSalesFilterProvider =
    NotifierProvider<AdminSalesFilterNotifier, AdminSalesFilter>(
      AdminSalesFilterNotifier.new,
    );

class AdminSalesFilterNotifier extends Notifier<AdminSalesFilter> {
  @override
  AdminSalesFilter build() {
    ref.watch(authProfileProvider);
    return const AdminSalesFilter();
  }

  void setDateRange(SalesDateRange range) {
    state = state.copyWith(dateRange: range);
  }

  void setEmployee(String? id) {
    state = state.copyWith(employeeId: id);
  }

  void setPaymentMethod(String? id) {
    state = state.copyWith(paymentMethodId: id);
  }
}

/// Staff list for the Sales filter (includes turned-off accounts that may
/// still have sales in history).
final salesStaffProvider = FutureProvider<List<AppProfile>>((ref) async {
  ref.watch(authProfileProvider);
  final client = ref.watch(supabaseProvider);
  final rows = await client
      .from('profiles')
      .select('id, full_name, role, active, username')
      .order('full_name', ascending: true);
  return (rows as List)
      .map((r) => AppProfile.fromMap(Map<String, dynamic>.from(r as Map)))
      .toList();
});

/// All payment methods (including inactive) for the Sales filter.
final allPaymentMethodsProvider = FutureProvider<List<PaymentMethod>>((
  ref,
) async {
  ref.watch(authProfileProvider);
  final client = ref.watch(supabaseProvider);
  final rows = await client
      .from('payment_methods')
      .select('id, name, sort_order, active, is_credit')
      .order('sort_order');
  return (rows as List)
      .map((r) => PaymentMethod.fromMap(Map<String, dynamic>.from(r as Map)))
      .toList();
});

/// Admin Sales list, filtered and kept fresh by Realtime.
final adminSalesControllerProvider =
    AsyncNotifierProvider<AdminSalesController, List<SaleSummary>>(
      AdminSalesController.new,
    );

class AdminSalesController extends AsyncNotifier<List<SaleSummary>> {
  RealtimeChannel? _channel;
  AppLifecycleListener? _lifecycle;
  bool _refreshing = false;
  bool _pending = false;
  bool _disposed = false;
  AdminSalesFilter _filter = const AdminSalesFilter();

  @override
  Future<List<SaleSummary>> build() async {
    final client = ref.watch(supabaseProvider);
    final profile = ref.watch(authProfileProvider);
    final filter = ref.watch(adminSalesFilterProvider);
    _filter = filter;
    _disposed = false;
    _refreshing = false;
    _pending = false;
    if (profile == null || !profile.isAdmin) return const [];

    _channel = client
        .channel('admin-sales-${identityHashCode(this)}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'sales',
          callback: (_) => unawaited(refresh()),
        )
        .subscribe();

    _lifecycle = AppLifecycleListener(onResume: () => unawaited(refresh()));
    ref.onDispose(() {
      _disposed = true;
      _lifecycle?.dispose();
      _lifecycle = null;
      final ch = _channel;
      _channel = null;
      if (ch != null) unawaited(client.removeChannel(ch));
    });

    return _fetch(filter);
  }

  Future<List<SaleSummary>> _fetch(AdminSalesFilter filter) async {
    final client = ref.read(supabaseProvider);
    var query = client
        .from('sales')
        .select(
          'id, created_at, total, voided, customer_name, customer_phone, '
          'customer_id, on_credit, payment_methods(name), '
          'sold_by_profile:profiles!sales_sold_by_fkey(full_name), '
          'sale_items(product_name, qty, unit_price, list_price, '
          'products(id, thumb_path, track_mode, imei))',
        );

    final now = DateTime.now();
    if (filter.dateRange != SalesDateRange.all) {
      final today = shopDayRange(now);
      final days = switch (filter.dateRange) {
        SalesDateRange.today => 1,
        SalesDateRange.week => 7,
        SalesDateRange.month => 30,
        SalesDateRange.all => 0,
      };
      final from = today.from.subtract(Duration(days: days - 1));
      final to = filter.dateRange == SalesDateRange.today
          ? today.to
          : today.to.add(Duration(days: 1));
      query = query
          .gte('created_at', from.toIso8601String())
          .lt('created_at', to.toIso8601String());
    }
    if (filter.employeeId != null) {
      query = query.eq('sold_by', filter.employeeId!);
    }
    if (filter.paymentMethodId != null) {
      query = query.eq('payment_method_id', filter.paymentMethodId!);
    }

    final rows = await query
        .order('created_at', ascending: false)
        .limit(500);
    return (rows as List)
        .map((r) => SaleSummary.fromMap(Map<String, dynamic>.from(r as Map)))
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
        final list = await _fetch(_filter);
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

  /// Admin cancels a sale with a reason; stock, udhaar and home tiles refresh.
  Future<void> cancelSale(String saleId, String reason) async {
    await ref.read(salesRepositoryProvider).voidSale(saleId, reason);
    ref.invalidate(saleDetailProvider(saleId));
    await refresh();
    try {
      ref.invalidate(dashboardControllerProvider);
      ref.invalidate(udhaarCustomersProvider);
      await ref.read(stockControllerProvider.notifier).refresh();
    } catch (_) {
      // The sale is cancelled; a refresh failure must not look like an error.
    }
  }
}
