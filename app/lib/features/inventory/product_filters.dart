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
        p.imei2 ?? '',
      ].join(' ').toLowerCase();
      if (!hay.contains(q)) continue;
    }
    result.add(p);
  }

  return result;
}


enum ProductKind { phone, part, accessory }

/// Lightweight category classification for the v2 views. The database has
/// free-form category names, so this maps common names / unit-tracked phones
/// into the three groups used by the design (Phones / Spare parts /
/// Accessories).
ProductKind classifyProduct(Product product, String? categoryName) {
  if (product.isUnit) return ProductKind.phone;
  final lower = (categoryName ?? '').toLowerCase();
  if (lower.contains('phone') ||
      lower.contains('mobile') ||
      lower.contains('handset')) {
    return ProductKind.phone;
  }
  if (lower.contains('accessor') ||
      lower.contains('charg') ||
      lower.contains('cable') ||
      lower.contains('cover') ||
      lower.contains('case') ||
      lower.contains('glass') ||
      lower.contains('protector') ||
      lower.contains('earphone') ||
      lower.contains('headphone') ||
      lower.contains('power bank') ||
      lower.contains('powerbank') ||
      lower.contains('adapter')) {
    return ProductKind.accessory;
  }
  return ProductKind.part;
}

/// Human-readable code/SKU derived from the available product fields.
String productCode(Product product) {
  final imei = product.imei?.trim();
  if (imei != null && imei.isNotEmpty) return imei;
  final imei2 = product.imei2?.trim();
  if (imei2 != null && imei2.isNotEmpty) return imei2;
  final brand = product.brand?.trim();
  if (brand != null && brand.isNotEmpty) return brand;
  return product.id.length >= 8
      ? product.id.substring(0, 8).toUpperCase()
      : product.id.toUpperCase();
}
