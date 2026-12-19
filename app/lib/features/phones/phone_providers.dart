import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/supabase_provider.dart';
import '../inventory/inventory_providers.dart';

/// Complete timeline for one used phone, derived from phone purchases and
/// sale items. Admin only.
final phoneHistoryProvider = FutureProvider.autoDispose
    .family<PhoneHistory, String>((ref, productId) async {
      ref.watch(stockControllerProvider);
      final client = ref.watch(supabaseProvider);
      final results = await Future.wait<dynamic>([
        client
            .from('products')
            .select('*')
            .eq('id', productId)
            .maybeSingle(),
        client
            .from('phone_purchases')
            .select('*, customers(id, name)')
            .eq('product_id', productId),
        client
            .from('sale_items')
            .select(
              'id, sale_id, qty, unit_price, sale_item_costs(unit_cost), '
              'sales!inner(id, created_at, voided, customer_id, customer_name, '
              'payment_methods!sales_payment_method_id_fkey(name), '
              'sold_by_profile:profiles!sales_sold_by_fkey(full_name), '
              'customers(id, name))',
            )
            .eq('product_id', productId),
      ]);

      final rawProduct = results[0] as Map<String, dynamic>?;
      if (rawProduct == null) throw StateError('product_not_found');
      final product = Product.fromMap(Map<String, dynamic>.from(rawProduct));

      final events = <PhoneHistoryEvent>[];

      for (final raw in results[1] as List) {
        final map = Map<String, dynamic>.from(raw as Map);
        final seller = _embeddedMap(map['customers']);
        final sellerName =
            (seller?['name'] as String?) ?? map['seller_name'] as String?;
        events.add(
          PhoneHistoryEvent(
            id: map['id'] as String,
            kind: PhoneEventKind.purchase,
            date:
                DateTime.tryParse((map['purchased_at'] as String?) ?? '') ??
                DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
            amount: (map['purchase_price'] as num?)?.toDouble() ?? 0,
            purchaseKind: map['purchase_kind'] as String?,
            sellerName: sellerName,
            customerId: map['seller_customer_id'] as String?,
            note: map['note'] as String?,
          ),
        );
      }

      for (final raw in results[2] as List) {
        final map = Map<String, dynamic>.from(raw as Map);
        final sale = _embeddedMap(map['sales']);
        if (sale == null) continue;
        final customer = _embeddedMap(sale['customers']);
        final method = _embeddedMap(sale['payment_methods']);
        final qty = (map['qty'] as num?)?.toInt() ?? 0;
        final unitPrice = (map['unit_price'] as num?)?.toDouble() ?? 0;
        final cost = _unitCost(map['sale_item_costs']);
        events.add(
          PhoneHistoryEvent(
            id: map['id'] as String,
            kind: PhoneEventKind.sale,
            date:
                DateTime.tryParse((sale['created_at'] as String?) ?? '') ??
                DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
            amount: qty * unitPrice,
            buyerName: (customer?['name'] as String?) ?? sale['customer_name'] as String?,
            customerId: sale['customer_id'] as String?,
            saleId: sale['id'] as String?,
            voided: (sale['voided'] as bool?) ?? false,
            unitCost: cost,
            qty: qty,
            paymentMethodName: (method?['name'] as String?) ?? '',
            soldByName: _fullName(sale['sold_by_profile']),
            note: sale['note'] as String?,
          ),
        );
      }

      events.sort((a, b) {
        final byDate = a.date.compareTo(b.date);
        if (byDate != 0) return byDate;
        final ak = a.isPurchase ? 0 : 1;
        final bk = b.isPurchase ? 0 : 1;
        return ak.compareTo(bk);
      });

      return PhoneHistory(product: product, events: events);
    });

Map<String, dynamic>? _embeddedMap(Object? raw) {
  if (raw is Map) return Map<String, dynamic>.from(raw);
  if (raw is List && raw.isNotEmpty && raw.first is Map) {
    return Map<String, dynamic>.from(raw.first as Map);
  }
  return null;
}

double? _unitCost(Object? raw) {
  final map = _embeddedMap(raw);
  final value = map?['unit_cost'];
  if (value is num) return value.toDouble();
  return null;
}

String _fullName(Object? raw) {
  final map = _embeddedMap(raw);
  return (map?['full_name'] as String?) ?? '';
}

/// Used for displaying phone date in a compact way.
String phoneDateLabel(DateTime date) => formatDateOnly(date);
