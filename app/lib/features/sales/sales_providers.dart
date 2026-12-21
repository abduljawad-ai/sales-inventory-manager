import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/offline_cache.dart';
import '../../core/supabase_provider.dart';
import '../../l10n/gen/app_localizations.dart';
import '../auth/auth_providers.dart';

/// Active payment methods shown as chips at checkout. Cached per user on the
/// device so a sale can still be queued while the internet is down.
/// Employees never receive or save the Installment method.
/// Parses payment-method rows for the signed-in role. Employees never see
/// the Installment method, including from offline cache snapshots.
List<PaymentMethod> safePaymentMethodsFromRaw(
  Object? raw, {
  required bool isAdmin,
}) {
  if (raw is! List) return const [];
  return raw
      .whereType<Map>()
      .map((m) => PaymentMethod.fromMap(Map<String, dynamic>.from(m)))
      .where((m) => isAdmin || !m.isInstallment)
      .toList();
}

final paymentMethodsProvider = FutureProvider<List<PaymentMethod>>((ref) async {
  final client = ref.watch(supabaseProvider);
  final profile = ref.watch(authProfileProvider);
  final isAdmin = profile?.isAdmin ?? false;

  final data = await cachedRaw(
    userId: profile?.id,
    key: 'payment_methods',
    fetch: () async {
      final rows = await client
          .from('payment_methods')
          .select('id, name, sort_order, is_credit, is_installment')
          .eq('active', true)
          .order('sort_order');
      final safe = (rows as List)
          .whereType<Map>()
          .where((r) => isAdmin || r['is_installment'] != true)
          .map((r) => Map<String, dynamic>.from(r))
          .toList();
      return safe;
    },
  );
  return safePaymentMethodsFromRaw(data, isAdmin: isAdmin);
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
    String? customerId,
    String? customerName,
    String? customerPhone,
    String? note,
    String? nextReminderDate,
    String? reminderNote,
    double downPayment = 0,
    String? downPaymentMethodId,
    int? emiMonths,
    String? emiFirstDue,
    List<double>? installmentAmounts,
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
        'p_customer_id': customerId,
        'p_next_reminder_date': nextReminderDate,
        'p_reminder_note': reminderNote,
        'p_down_payment': downPayment,
        'p_down_payment_method_id': downPaymentMethodId,
        'p_emi_months': emiMonths,
        'p_emi_first_due': emiFirstDue,
        'p_installment_amounts': installmentAmounts,
      },
    );
    return res as String;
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

  Future<void> voidSale(String saleId, String reason) async {
    await _client.rpc(
      'void_sale',
      params: {'p_sale_id': saleId, 'p_reason': reason},
    );
  }
}

final salesRepositoryProvider = Provider<SalesRepository>((ref) {
  return SalesRepository(ref.watch(supabaseProvider));
});

/// Units sold per product over the last 90 days, ranked for the New Sale
/// product grid (top 10). Scoped by RLS: admins see every sale's items,
/// employees only their own — so the ranking is always safe to show.
final bestSellersProvider = FutureProvider<Map<String, int>>((ref) async {
  final client = ref.watch(supabaseProvider);
  try {
    final from = DateTime.now().toUtc().subtract(const Duration(days: 90));
    final rows = await client
        .from('sales')
        .select('sale_items(product_id, qty)')
        .gte('created_at', from.toIso8601String())
        .eq('voided', false);
    final totals = <String, int>{};
    for (final raw in rows as List) {
      final map = Map<String, dynamic>.from(raw as Map);
      final items = map['sale_items'];
      if (items is! List) continue;
      for (final item in items) {
        if (item is! Map) continue;
        final productId = item['product_id'] as String?;
        if (productId == null) continue;
        final qty = (item['qty'] as num?)?.toInt() ?? 0;
        totals[productId] = (totals[productId] ?? 0) + qty;
      }
    }
    return totals;
  } catch (_) {
    // Without a ranking the grid falls back to the normal product order.
    return const {};
  }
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
    final raw = await cachedRaw(
      userId: userId,
      key: 'my_sales',
      fetch: () async {
        final client = ref.read(supabaseProvider);
        final range = shopDayRange(DateTime.now());
        return client
            .from('sales')
            .select(
              'id, created_at, total, voided, customer_name, customer_id, '
              'on_credit, payment_methods!sales_payment_method_id_fkey(name), '
              'sale_items(product_name, qty, unit_price, list_price, '
              'products(id, thumb_path, track_mode, imei, imei2))',
            )
            .eq('sold_by', userId)
            .gte('created_at', range.from.toIso8601String())
            .lt('created_at', range.to.toIso8601String())
            .order('created_at', ascending: false);
      },
    );
    return (raw as List? ?? const [])
        .whereType<Map>()
        .map((r) => SaleSummary.fromMap(Map<String, dynamic>.from(r)))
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

/// Whether cancelling this sale is blocked because its active EMI plan has
/// taken a down payment or at least one installment payment. Admin only.
final saleVoidBlockedProvider = FutureProvider.autoDispose.family<bool, String>(
  (ref, saleId) async {
    final client = ref.watch(supabaseProvider);
    final plan = await client
        .from('installment_plans')
        .select('status, down_payment, installments(paid_amount)')
        .eq('sale_id', saleId)
        .maybeSingle();
    if (plan == null) return false;
    final map = Map<String, dynamic>.from(plan);
    if (map['status'] != 'active') return false;
    if (((map['down_payment'] as num?)?.toDouble() ?? 0) > 0.005) {
      return true;
    }
    final insts = map['installments'];
    if (insts is List) {
      for (final item in insts) {
        if (item is Map &&
            ((item['paid_amount'] as num?)?.toDouble() ?? 0) > 0.005) {
          return true;
        }
      }
    }
    return false;
  },
);

/// Read-only detail for one sale (employee's own sale, enforced by RLS).
final saleDetailProvider = FutureProvider.autoDispose
    .family<SaleDetail, String>((ref, id) async {
      final client = ref.watch(supabaseProvider);
      final userId = ref.watch(authProfileProvider)?.id;
      final raw = await cachedRaw(
        userId: userId,
        key: 'sale_detail_$id',
        fetch: () async {
          final row = await client
              .from('sales')
              .select(
                'id, created_at, total, voided, customer_name, customer_phone, '
                'customer_id, on_credit, note, void_reason, voided_at, sold_by, '
                'next_reminder_date, reminder_note, down_payment, '
                'payment_methods!sales_payment_method_id_fkey(id, name, is_installment), '
                'sold_by_profile:profiles!sales_sold_by_fkey(full_name), '
                'installment_plans(*, payment_methods(name), installments(*)), '
                'sale_items(product_name, qty, unit_price, list_price, '
                'sale_item_costs(unit_cost), '
                'products(id, thumb_path, track_mode, imei, imei2))',
              )
              .eq('id', id)
              .maybeSingle();
          if (row == null) throw StateError('sale_not_found');
          return row;
        },
      );
      if (raw is! Map) throw StateError('sale_not_found');
      return SaleDetail.fromMap(Map<String, dynamic>.from(raw));
    });
