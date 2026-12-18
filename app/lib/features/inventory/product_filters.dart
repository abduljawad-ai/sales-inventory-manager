import '../../core/models.dart';

/// Local, instant stock filters (used by the admin Stock tab).
///
/// Hidden products are shown only when [hiddenOnly] is on.
List<Product> filterProducts(
  List<Product> all, {
  String query = '',
  String? categoryId,
  bool lowStockOnly = false,
  bool outOfStockOnly = false,
  bool hiddenOnly = false,
}) {
  final q = query.trim().toLowerCase();
  final result = <Product>[];

  for (final p in all) {
    if (hiddenOnly ? p.active : !p.active) continue;
    if (categoryId != null && p.categoryId != categoryId) continue;
    if (lowStockOnly && p.qty > p.lowStockThreshold) continue;
    if (outOfStockOnly && p.qty > 0) continue;
    if (q.isNotEmpty) {
      final hay = [
        p.name,
        p.brand ?? '',
        p.compatibleModels ?? '',
        p.imei ?? '',
      ].join(' ').toLowerCase();
      if (!hay.contains(q)) continue;
    }
    result.add(p);
  }

  return result;
}
