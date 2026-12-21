import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/supabase_provider.dart';
import '../auth/auth_providers.dart';

/// Every account in the shop (admin only via RLS), kept fresh with Realtime.
final teamProfilesProvider =
    AsyncNotifierProvider<TeamProfilesController, List<AppProfile>>(
      TeamProfilesController.new,
    );

class TeamProfilesController extends AsyncNotifier<List<AppProfile>> {
  RealtimeChannel? _channel;
  AppLifecycleListener? _lifecycle;
  bool _refreshing = false;
  bool _pending = false;
  bool _disposed = false;

  @override
  Future<List<AppProfile>> build() async {
    final client = ref.watch(supabaseProvider);
    final profile = ref.watch(authProfileProvider);
    _disposed = false;
    _refreshing = false;
    _pending = false;
    if (profile == null || !profile.isAdmin) return const [];

    _channel = client
        .channel('team-profiles-${identityHashCode(this)}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'profiles',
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

    return _fetch();
  }

  Future<List<AppProfile>> _fetch() async {
    final client = ref.read(supabaseProvider);
    final rows = await client
        .from('profiles')
        .select('id, full_name, role, active, username')
        .order('role', ascending: true)
        .order('full_name', ascending: true);
    return (rows as List)
        .map((r) => AppProfile.fromMap(Map<String, dynamic>.from(r as Map)))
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

/// Calls the `manage-employee` Edge Function and `set_employee_active` RPC.
class TeamRepository {
  TeamRepository(this._client);

  final SupabaseClient _client;

  Future<void> addEmployee({
    required String fullName,
    required String username,
    required String password,
  }) async {
    await _client.functions.invoke(
      'manage-employee',
      body: {
        'action': 'create',
        'full_name': fullName,
        'username': username,
        'password': password,
      },
    );
  }

  Future<void> resetPassword({
    required String username,
    required String password,
  }) async {
    await _client.functions.invoke(
      'manage-employee',
      body: {
        'action': 'reset_password',
        'username': username,
        'password': password,
      },
    );
  }

  Future<void> setActive(String employeeId, bool active) async {
    await _client.rpc(
      'set_employee_active',
      params: {'p_employee_id': employeeId, 'p_active': active},
    );
  }
}

final teamRepositoryProvider = Provider<TeamRepository>((ref) {
  return TeamRepository(ref.watch(supabaseProvider));
});

class TeamTodayStat {
  const TeamTodayStat({this.total = 0, this.items = 0, this.orders = 0});

  final double total;
  final int items;
  final int orders;
}

/// Today's sales totals grouped by staff member (admin only via RLS).
final teamTodaySalesProvider = FutureProvider<Map<String, TeamTodayStat>>((
  ref,
) async {
  ref.watch(authProfileProvider);
  final client = ref.watch(supabaseProvider);
  final today = shopDayRange(DateTime.now());
  final rows = await client
      .from('sales')
      .select('sold_by, total, voided, sale_items(qty)')
      .gte('created_at', today.from.toIso8601String())
      .lt('created_at', today.to.toIso8601String());
  final map = <String, TeamTodayStat>{};
  for (final row in rows as List) {
    final m = Map<String, dynamic>.from(row as Map);
    if (m['voided'] == true) continue;
    final id = m['sold_by'] as String?;
    if (id == null || id.isEmpty) continue;
    final total = (m['total'] as num?)?.toDouble() ?? 0;
    var items = 0;
    final saleItems = m['sale_items'];
    if (saleItems is List) {
      for (final item in saleItems) {
        if (item is Map) {
          items += (item['qty'] as num?)?.toInt() ?? 0;
        }
      }
    }
    final prev = map[id] ?? const TeamTodayStat();
    map[id] = TeamTodayStat(
      total: prev.total + total,
      items: prev.items + items,
      orders: prev.orders + 1,
    );
  }
  return map;
});
