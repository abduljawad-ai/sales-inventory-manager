import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/supabase_provider.dart';
import '../../l10n/gen/app_localizations.dart';
import '../auth/auth_providers.dart';

/// Active payment methods shown as chips at checkout.
final paymentMethodsProvider = FutureProvider<List<PaymentMethod>>((ref) async {
  final client = ref.watch(supabaseProvider);
  final rows = await client
      .from('payment_methods')
      .select('id, name, sort_order')
      .eq('active', true)
      .order('sort_order');
  return (rows as List)
      .map((r) => PaymentMethod.fromMap(Map<String, dynamic>.from(r as Map)))
      .toList();
});

class CartLine {
  const CartLine({
    required this.product,
    required this.qty,
    required this.unitPrice,
  });

  final Product product;
  final int qty;
  final double unitPrice;

  CartLine copyWith({int? qty, double? unitPrice}) {
    return CartLine(
      product: product,
      qty: qty ?? this.qty,
      unitPrice: unitPrice ?? this.unitPrice,
    );
  }
}

class CartState {
  const CartState({this.lines = const []});

  final List<CartLine> lines;

  bool get isEmpty => lines.isEmpty;
  int get itemCount => lines.fold(0, (sum, l) => sum + l.qty);
  double get total => lines.fold(0, (sum, l) => sum + l.qty * l.unitPrice);
}

final cartProvider = NotifierProvider<CartController, CartState>(
  CartController.new,
);

class CartController extends Notifier<CartState> {
  @override
  CartState build() {
    ref.watch(authProfileProvider);
    return const CartState();
  }

  int qtyInCart(String productId) {
    for (final l in state.lines) {
      if (l.product.id == productId) return l.qty;
    }
    return 0;
  }

  void add(Product product) {
    final lines = [...state.lines];
    final i = lines.indexWhere((l) => l.product.id == product.id);
    if (i >= 0) {
      lines[i] = lines[i].copyWith(qty: lines[i].qty + 1);
    } else {
      lines.add(
        CartLine(product: product, qty: 1, unitPrice: product.salePrice),
      );
    }
    state = CartState(lines: lines);
  }

  void setQty(String productId, int qty) {
    if (qty <= 0) {
      remove(productId);
      return;
    }
    final lines = [...state.lines];
    final i = lines.indexWhere((l) => l.product.id == productId);
    if (i < 0) return;
    lines[i] = lines[i].copyWith(qty: qty);
    state = CartState(lines: lines);
  }

  void setUnitPrice(String productId, double price) {
    final lines = [...state.lines];
    final i = lines.indexWhere((l) => l.product.id == productId);
    if (i < 0) return;
    lines[i] = lines[i].copyWith(unitPrice: price);
    state = CartState(lines: lines);
  }

  void remove(String productId) {
    state = CartState(
      lines: state.lines.where((l) => l.product.id != productId).toList(),
    );
  }

  void clear() => state = const CartState();
}

class SalesRepository {
  SalesRepository(this._client);

  final SupabaseClient _client;

  Future<String> recordSale({
    required String clientRef,
    required String paymentMethodId,
    required List<Map<String, dynamic>> items,
    String? customerName,
    String? customerPhone,
    String? note,
  }) async {
    final res = await _client.rpc(
      'record_sale',
      params: {
        'p_client_ref': clientRef,
        'p_customer_name': customerName,
        'p_customer_phone': customerPhone,
        'p_payment_method_id': paymentMethodId,
        'p_note': note,
        'p_items': items,
      },
    );
    return res as String;
  }
}

final salesRepositoryProvider = Provider<SalesRepository>((ref) {
  return SalesRepository(ref.watch(supabaseProvider));
});

/// Turns sale errors into plain-English lines (plan wording guide).
String saleErrorMessage(Object error, AppLocalizations l10n) {
  if (error is PostgrestException) {
    final m = error.message.trim();
    final lower = m.toLowerCase();
    const stockPrefix = 'insufficient stock for ';
    if (lower.startsWith(stockPrefix)) {
      final name = m.substring(stockPrefix.length).trim();
      return l10n.notEnoughStockSimple(name);
    }
    if (lower.contains('product not found or inactive')) {
      return l10n.productUnavailable;
    }
    if (lower.contains('sale needs at least one item')) {
      return l10n.cartEmpty;
    }
  }
  return friendlyError(error, l10n);
}

/// Today's sales for the signed-in employee, kept fresh with Realtime.
final mySalesControllerProvider =
    AsyncNotifierProvider<MySalesController, List<SaleSummary>>(
      MySalesController.new,
    );

class MySalesController extends AsyncNotifier<List<SaleSummary>> {
  RealtimeChannel? _channel;
  AppLifecycleListener? _lifecycle;
  bool _refreshing = false;
  bool _pending = false;
  bool _disposed = false;

  @override
  Future<List<SaleSummary>> build() async {
    final client = ref.watch(supabaseProvider);
    final profile = ref.watch(authProfileProvider);
    _disposed = false;
    _refreshing = false;
    _pending = false;
    if (profile == null) return const [];

    _channel = client
        .channel('my-sales-${identityHashCode(this)}')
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

    return _fetch(profile.id);
  }

  Future<List<SaleSummary>> _fetch(String? userId) async {
    if (userId == null) return const [];
    final client = ref.read(supabaseProvider);
    final range = shopDayRange(DateTime.now());
    final rows = await client
        .from('sales')
        .select(
          'id, created_at, total, voided, payment_methods(name), '
          'sale_items(product_name, qty, unit_price, products(thumb_path))',
        )
        .eq('sold_by', userId)
        .gte('created_at', range.from.toIso8601String())
        .lt('created_at', range.to.toIso8601String())
        .order('created_at', ascending: false);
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
        final list = await _fetch(ref.read(authControllerProvider).profile?.id);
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

/// Read-only detail for one sale (employee's own sale, enforced by RLS).
final saleDetailProvider = FutureProvider.autoDispose.family<SaleDetail, String>((
  ref,
  id,
) async {
  final client = ref.watch(supabaseProvider);
  final row = await client
      .from('sales')
      .select(
        'id, created_at, total, voided, customer_name, customer_phone, note, '
        'payment_methods(name), '
        'sale_items(product_name, qty, unit_price, list_price, products(thumb_path))',
      )
      .eq('id', id)
      .maybeSingle();
  if (row == null) throw StateError('sale_not_found');
  return SaleDetail.fromMap(Map<String, dynamic>.from(row));
});
