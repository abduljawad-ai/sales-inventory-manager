import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/models.dart';
import '../../core/offline_cache.dart';
import '../../core/supabase_provider.dart';
import '../auth/auth_providers.dart';
import 'image_uploader.dart';

/// Active categories (chips on Stock and the product form).
final categoriesProvider = FutureProvider<List<Category>>((ref) async {
  final client = ref.watch(supabaseProvider);
  final userId = ref.watch(authProfileProvider)?.id;
  final raw = await cachedRaw(
    userId: userId,
    key: 'categories',
    fetch: () async => client
        .from('categories')
        .select('id, name, sort_order')
        .eq('active', true)
        .order('sort_order'),
  );
  return (raw as List? ?? const [])
      .whereType<Map>()
      .map((r) => Category.fromMap(Map<String, dynamic>.from(r)))
      .toList();
});

/// All products for the admin Stock tab, kept fresh with Realtime.
///
/// Row level security means employees can also read this table, but only the
/// admin shell ever opens this provider.
final stockControllerProvider =
    AsyncNotifierProvider<StockController, List<Product>>(StockController.new);

class StockController extends AsyncNotifier<List<Product>> {
  RealtimeChannel? _channel;
  AppLifecycleListener? _lifecycle;
  bool _refreshing = false;
  bool _disposed = false;

  @override
  Future<List<Product>> build() async {
    final client = ref.watch(supabaseProvider);
    final profile = ref.watch(authProfileProvider);
    _disposed = false;
    _refreshing = false;
    if (profile == null) return const [];

    _channel = client
        .channel('stock-products-${identityHashCode(this)}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'products',
          callback: (_) => unawaited(refresh()),
        )
        .subscribe();

    // Coming back from sleep: refetch so nothing missed is lost.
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

  Future<List<Product>> _fetch() async {
    final client = ref.read(supabaseProvider);
    final userId = ref.read(authProfileProvider)?.id;
    final raw = await cachedRaw(
      userId: userId,
      key: 'products',
      fetch: () async => client
          .from('products')
          .select('*, product_costs(cost_price)')
          .order('name', ascending: true),
    );
    return (raw as List? ?? const [])
        .whereType<Map>()
        .map((r) => Product.fromMap(Map<String, dynamic>.from(r)))
        .toList();
  }

  /// Reloads the list in place. Keeps the last good list if the network fails.
  Future<void> refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final list = await _fetch();
      if (_disposed) return;
      state = AsyncData(list);
    } catch (_) {
      if (_disposed) return;
      // If we never loaded anything, let the screen show the error state.
      if (!state.hasValue) rethrow;
    } finally {
      _refreshing = false;
    }
  }
}

/// Product detail for the admin: fields + buying price + last 20 stock changes.
/// Refetches whenever the product list changes (Realtime or our own edits).
final productDetailProvider = FutureProvider.autoDispose
    .family<ProductDetail, String>((ref, id) async {
      ref.watch(stockControllerProvider);
      final client = ref.watch(supabaseProvider);
      final userId = ref.watch(authProfileProvider)?.id;

      final raw = await cachedRaw(
        userId: userId,
        key: 'product_detail_$id',
        fetch: () async {
          final row = await client
              .from('products')
              .select('*, product_costs(cost_price)')
              .eq('id', id)
              .maybeSingle();
          if (row == null) {
            throw StateError('product_not_found');
          }
          final moves = await client
              .from('stock_movements')
              .select('id, delta, qty_after, reason, note, created_at')
              .eq('product_id', id)
              .order('created_at', ascending: false)
              .limit(20);
          return [row, moves];
        },
      );
      final pair = raw as List;
      final row = Map<String, dynamic>.from(pair[0] as Map);

      double? cost;
      final costs = row['product_costs'];
      if (costs is Map && costs['cost_price'] != null) {
        cost = (costs['cost_price'] as num).toDouble();
      } else if (costs is List && costs.isNotEmpty) {
        final first = costs.first;
        if (first is Map && first['cost_price'] != null) {
          cost = (first['cost_price'] as num).toDouble();
        }
      }

      final moves = pair[1] as List? ?? const [];
      return ProductDetail(
        product: Product.fromMap(row),
        costPrice: cost,
        movements: moves
            .whereType<Map>()
            .map(
              (m) => StockMovement.fromMap(Map<String, dynamic>.from(m)),
            )
            .toList(),
      );
    });

/// Admin writes. After each write the stock list is refreshed right away
/// (Realtime also sends the update to other devices).
class StockRepository {
  StockRepository(this._client);

  final SupabaseClient _client;

  Future<String> saveProduct({
    String? id,
    required Map<String, dynamic> fields,
    double? cost,
    int? initialQty,
    String? sellerCustomerId,
  }) async {
    final res = await _client.rpc(
      'save_product',
      params: {
        'p_id': id,
        'p_fields': fields,
        'p_cost': cost,
        'p_initial_qty': initialQty,
        'p_seller_customer_id': sellerCustomerId,
      },
    );
    return res as String;
  }

  Future<Map<String, dynamic>?> lookupPhoneByImei(String imei) async {
    final res = await _client.rpc(
      'lookup_phone_by_imei',
      params: {'p_imei': imei},
    );
    if (res == null) return null;
    if (res is Map) return Map<String, dynamic>.from(res);
    return null;
  }

  Future<String> buybackPhone({
    required String productId,
    String? sellerCustomerId,
    required double cost,
    required Map<String, dynamic> fields,
  }) async {
    final res = await _client.rpc(
      'buyback_phone',
      params: {
        'p_product_id': productId,
        'p_seller_customer_id': sellerCustomerId,
        'p_cost': cost,
        'p_fields': fields,
      },
    );
    return res as String;
  }

  Future<Map<String, dynamic>> buyPhone({
    required Map<String, dynamic> phone,
    required String imei1,
    required String imei2,
    required double cost,
    String? sellerCustomerId,
    Map<String, dynamic>? seller,
    String? note,
  }) async {
    final res = await _client.rpc(
      'buy_phone',
      params: {
        'p_phone': phone,
        'p_imei1': imei1,
        'p_imei2': imei2,
        'p_cost': cost,
        'p_seller_customer_id': sellerCustomerId,
        'p_seller': seller,
        'p_note': note,
      },
    );
    if (res is Map) return Map<String, dynamic>.from(res);
    return const {};
  }

  Future<void> adjustStock({
    required String productId,
    required int delta,
    required String reason,
    String? note,
  }) async {
    await _client.rpc(
      'adjust_stock',
      params: {
        'p_product_id': productId,
        'p_delta': delta,
        'p_reason': reason,
        'p_note': note,
      },
    );
  }

  Future<void> setProductActive(String productId, bool active) async {
    await _client.rpc(
      'set_product_active',
      params: {'p_id': productId, 'p_active': active},
    );
  }
}

final stockRepositoryProvider = Provider<StockRepository>((ref) {
  return StockRepository(ref.watch(supabaseProvider));
});

final productImageStorageProvider = Provider<ProductImageStorage>((ref) {
  return ProductImageStorage(ref.watch(supabaseProvider));
});

/// Fields remembered for "Copy last product" (in memory for this app run).
class LastProductDraft {
  const LastProductDraft({required this.fields, this.cost, this.initialQty});

  final Map<String, dynamic> fields;
  final double? cost;
  final int? initialQty;
}

final lastProductDraftProvider =
    NotifierProvider<LastProductDraftNotifier, LastProductDraft?>(
      LastProductDraftNotifier.new,
    );

class LastProductDraftNotifier extends Notifier<LastProductDraft?> {
  @override
  LastProductDraft? build() {
    ref.watch(authProfileProvider);
    return null;
  }

  void save(LastProductDraft draft) => state = draft;
}
