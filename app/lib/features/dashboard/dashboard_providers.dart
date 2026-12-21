import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/offline_cache.dart';
import '../../core/supabase_provider.dart';
import '../auth/auth_providers.dart';

class DashboardData {
  const DashboardData({required this.summary, required this.feed});

  final DashboardSummary summary;
  final List<ActivityEntry> feed;
}

/// Admin Home: today's tiles + live activity feed, updated by Realtime and
/// refetched on app resume (plan section 10).
final dashboardControllerProvider =
    AsyncNotifierProvider<DashboardController, DashboardData>(
      DashboardController.new,
    );

class DashboardController extends AsyncNotifier<DashboardData> {
  RealtimeChannel? _salesChannel;
  RealtimeChannel? _productsChannel;
  AppLifecycleListener? _lifecycle;
  bool _refreshing = false;
  bool _pending = false;
  bool _disposed = false;

  @override
  Future<DashboardData> build() async {
    final client = ref.watch(supabaseProvider);
    final profile = ref.watch(authProfileProvider);
    _disposed = false;
    _refreshing = false;
    _pending = false;
    if (profile == null) {
      return const DashboardData(
        summary: DashboardSummary(
          totalSales: 0,
          saleCount: 0,
          profit: 0,
          lowStockCount: 0,
          byPayment: [],
          byEmployee: [],
        ),
        feed: [],
      );
    }

    _salesChannel = client
        .channel('home-sales-${identityHashCode(this)}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'sales',
          callback: (_) => unawaited(refresh()),
        )
        .subscribe();

    _productsChannel = client
        .channel('home-products-${identityHashCode(this)}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'products',
          callback: (_) => unawaited(refresh()),
        )
        .subscribe();

    _lifecycle = AppLifecycleListener(onResume: () => unawaited(refresh()));
    ref.onDispose(() {
      _disposed = true;
      _lifecycle?.dispose();
      _lifecycle = null;
      final s = _salesChannel;
      final p = _productsChannel;
      _salesChannel = null;
      _productsChannel = null;
      if (s != null) unawaited(client.removeChannel(s));
      if (p != null) unawaited(client.removeChannel(p));
    });

    return _fetch();
  }

  Future<DashboardData> _fetch() async {
    final client = ref.read(supabaseProvider);
    final userId = ref.read(authProfileProvider)?.id;
    final raw = await cachedRaw(
      userId: userId,
      key: 'dashboard',
      fetch: () async {
        final range = shopDayRange(DateTime.now());
        return Future.wait<dynamic>([
          client.rpc(
            'dashboard_summary',
            params: {
              'p_from': range.from.toIso8601String(),
              'p_to': range.to.toIso8601String(),
            },
          ),
          client
              .from('sales')
              .select(
                'id, created_at, total, voided, customer_name, customer_id, '
                'payment_methods!sales_payment_method_id_fkey(name), '
                'sold_by_profile:profiles!sales_sold_by_fkey(full_name), '
                'sale_items(product_name, qty, unit_price, list_price, '
                'sale_item_costs(unit_cost), products(thumb_path))',
              )
              .gte('created_at', range.from.toIso8601String())
              .lt('created_at', range.to.toIso8601String())
              .order('created_at', ascending: false)
              .limit(50),
        ]);
      },
    );
    final results = raw as List;

    final summary = DashboardSummary.fromMap(
      Map<String, dynamic>.from(results[0] as Map),
    );
    final rows = results[1] as List;
    final feed = rows
        .map((r) => ActivityEntry.fromMap(Map<String, dynamic>.from(r as Map)))
        .toList();

    return DashboardData(summary: summary, feed: feed);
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
