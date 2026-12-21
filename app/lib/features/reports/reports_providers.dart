import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/formatters.dart';
import '../../core/offline_cache.dart';
import '../../core/supabase_provider.dart';
import '../auth/auth_providers.dart';

class ReportDay {
  const ReportDay({
    required this.date,
    required this.gross,
    required this.profit,
  });

  final DateTime date;
  final double gross;
  final double profit;
}

class ReportsData {
  const ReportsData({
    required this.monthRevenue,
    required this.monthProfit,
    required this.monthOrders,
    required this.phoneRevenue,
    required this.partsRevenue,
    required this.recovered,
    required this.recoveryCount,
    required this.days,
  });

  final double monthRevenue;
  final double monthProfit;
  final int monthOrders;
  final double phoneRevenue;
  final double partsRevenue;
  final double recovered;
  final int recoveryCount;
  final List<ReportDay> days;

  static const empty = ReportsData(
    monthRevenue: 0,
    monthProfit: 0,
    monthOrders: 0,
    phoneRevenue: 0,
    partsRevenue: 0,
    recovered: 0,
    recoveryCount: 0,
    days: [],
  );
}

/// Admin Reports data: real monthly totals, last 7 days series and udhaar
/// recovery. Derived from the existing sales / customer_payments tables with
/// admin-only RLS (returns empty for employees).
final reportsControllerProvider =
    AsyncNotifierProvider<ReportsController, ReportsData>(ReportsController.new);

class ReportsController extends AsyncNotifier<ReportsData> {
  RealtimeChannel? _salesChannel;
  RealtimeChannel? _paymentsChannel;
  AppLifecycleListener? _lifecycle;
  bool _refreshing = false;
  bool _pending = false;
  bool _disposed = false;

  @override
  Future<ReportsData> build() async {
    final client = ref.watch(supabaseProvider);
    final profile = ref.watch(authProfileProvider);
    _disposed = false;
    _refreshing = false;
    _pending = false;
    if (profile == null || !profile.isAdmin) return ReportsData.empty;

    void onChange() => unawaited(refresh());
    _salesChannel = client
        .channel('reports-sales-${identityHashCode(this)}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'sales',
          callback: (_) => onChange(),
        )
        .subscribe();
    _paymentsChannel = client
        .channel('reports-payments-${identityHashCode(this)}')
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
      final s = _salesChannel;
      final p = _paymentsChannel;
      _salesChannel = null;
      _paymentsChannel = null;
      if (s != null) unawaited(client.removeChannel(s));
      if (p != null) unawaited(client.removeChannel(p));
    });

    return _fetch();
  }

  Future<ReportsData> _fetch() async {
    final client = ref.read(supabaseProvider);
    final userId = ref.read(authProfileProvider)?.id;
    final raw = await cachedRaw(
      userId: userId,
      key: 'reports',
      fetch: () async {
        final today = shopToday();
        final monthStart = DateTime.utc(today.year, today.month, 1);
        final weekStart = today.subtract(const Duration(days: 6));
        final queryStart = monthStart.isBefore(weekStart)
            ? monthStart
            : weekStart;
        final from = queryStart.subtract(kShopUtcOffset);
        final to = today.add(const Duration(days: 1)).subtract(kShopUtcOffset);
        return Future.wait<dynamic>([
          client
              .from('sales')
              .select(
                'id, created_at, total, voided, '
                'sale_items(qty, unit_price, products(track_mode), '
                'sale_item_costs(unit_cost))',
              )
              .gte('created_at', from.toIso8601String())
              .lt('created_at', to.toIso8601String())
              .eq('voided', false)
              .order('created_at', ascending: true)
              .limit(2000),
          client
              .from('customer_payments')
              .select('amount, created_at')
              .gte('created_at', from.toIso8601String())
              .lt('created_at', to.toIso8601String()),
        ]);
      },
    );
    final results = raw as List;
    final today = shopToday();
    final monthStart = DateTime.utc(today.year, today.month, 1);

    var monthRevenue = 0.0;
    var monthProfit = 0.0;
    var monthOrders = 0;
    var phoneRevenue = 0.0;
    var partsRevenue = 0.0;
    final dayMap = <DateTime, List<double>>{};
    for (var i = 0; i < 7; i++) {
      dayMap[today.subtract(Duration(days: 6 - i))] = [0, 0];
    }

    String? trackModeOf(Object? embedded) {
      if (embedded is Map) return embedded['track_mode'] as String?;
      if (embedded is List && embedded.isNotEmpty) {
        final first = embedded.first;
        if (first is Map) return first['track_mode'] as String?;
      }
      return null;
    }

    final sales = results[0] as List;
    for (final raw in sales) {
      final map = Map<String, dynamic>.from(raw as Map);
      final createdAt = DateTime.parse(map['created_at'] as String);
      final shopDate = toShopTime(createdAt);
      final dateOnly = DateTime.utc(
        shopDate.year,
        shopDate.month,
        shopDate.day,
      );
      final total = (map['total'] as num?)?.toDouble() ?? 0;
      var profit = 0.0;
      final items = map['sale_items'];
      if (items is List) {
        for (final itemRaw in items) {
          if (itemRaw is! Map) continue;
          final item = Map<String, dynamic>.from(itemRaw);
          final qty = (item['qty'] as num?)?.toInt() ?? 0;
          final unitPrice = (item['unit_price'] as num?)?.toDouble() ?? 0;
          final revenue = qty * unitPrice;
          if (trackModeOf(item['products']) == 'unit') {
            phoneRevenue += revenue;
          } else {
            partsRevenue += revenue;
          }
          final costs = item['sale_item_costs'];
          double? unitCost;
          if (costs is Map && costs['unit_cost'] != null) {
            unitCost = (costs['unit_cost'] as num).toDouble();
          } else if (costs is List && costs.isNotEmpty) {
            final first = costs.first;
            if (first is Map && first['unit_cost'] != null) {
              unitCost = (first['unit_cost'] as num).toDouble();
            }
          }
          if (unitCost != null) profit += (unitPrice - unitCost) * qty;
        }
      }
      if (!dateOnly.isBefore(monthStart)) {
        monthRevenue += total;
        monthProfit += profit;
        monthOrders++;
      }
      final bucket = dayMap[dateOnly];
      if (bucket != null) {
        bucket[0] += total;
        bucket[1] += profit;
      }
    }

    var recovered = 0.0;
    var recoveryCount = 0;
    for (final raw in results[1] as List) {
      final map = Map<String, dynamic>.from(raw as Map);
      recovered += (map['amount'] as num?)?.toDouble() ?? 0;
      recoveryCount++;
    }

    final days = [
      for (final entry in dayMap.entries)
        ReportDay(
          date: entry.key,
          gross: entry.value[0],
          profit: entry.value[1],
        ),
    ];

    return ReportsData(
      monthRevenue: monthRevenue,
      monthProfit: monthProfit,
      monthOrders: monthOrders,
      phoneRevenue: phoneRevenue,
      partsRevenue: partsRevenue,
      recovered: recovered,
      recoveryCount: recoveryCount,
      days: days,
    );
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
        final data = await _fetch();
        if (_disposed) return;
        state = AsyncData(data);
      } while (_pending && !_disposed);
    } catch (_) {
      if (_disposed) return;
      if (!state.hasValue) rethrow;
    } finally {
      _refreshing = false;
    }
  }
}
