enum TrackMode { quantity, unit }

enum UserRole { admin, employee }

/// A row of `profiles`.
class AppProfile {
  const AppProfile({
    required this.id,
    required this.fullName,
    required this.role,
    required this.active,
  });

  final String id;
  final String fullName;
  final UserRole role;
  final bool active;

  bool get isAdmin => role == UserRole.admin;

  factory AppProfile.fromMap(Map<String, dynamic> map) {
    return AppProfile(
      id: map['id'] as String,
      fullName: (map['full_name'] as String?) ?? '',
      role: (map['role'] as String?) == 'admin'
          ? UserRole.admin
          : UserRole.employee,
      active: (map['active'] as bool?) ?? false,
    );
  }
}

/// A row of `categories`.
class Category {
  const Category({required this.id, required this.name, this.sortOrder = 0});

  final String id;
  final String name;
  final int sortOrder;

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] as String,
      name: map['name'] as String,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

/// A row of `stock_movements` (admin only).
class StockMovement {
  const StockMovement({
    required this.id,
    required this.delta,
    required this.qtyAfter,
    required this.reason,
    this.note,
    required this.createdAt,
  });

  final int id;
  final int delta;
  final int qtyAfter;
  final String reason;
  final String? note;
  final DateTime createdAt;

  bool get isIncrease => delta > 0;

  factory StockMovement.fromMap(Map<String, dynamic> map) {
    return StockMovement(
      id: (map['id'] as num).toInt(),
      delta: (map['delta'] as num).toInt(),
      qtyAfter: (map['qty_after'] as num).toInt(),
      reason: (map['reason'] as String?) ?? '',
      note: map['note'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}

/// Product plus the admin-only fields shown on the detail screen.
class ProductDetail {
  const ProductDetail({
    required this.product,
    this.costPrice,
    required this.movements,
  });

  final Product product;
  final double? costPrice;
  final List<StockMovement> movements;
}

/// A row of `payment_methods`.
class PaymentMethod {
  const PaymentMethod({
    required this.id,
    required this.name,
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final int sortOrder;

  factory PaymentMethod.fromMap(Map<String, dynamic> map) {
    return PaymentMethod(
      id: map['id'] as String,
      name: map['name'] as String,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

/// One line on a sale (employee read-only view).
class SaleLine {
  const SaleLine({
    required this.productName,
    required this.qty,
    required this.unitPrice,
    this.listPrice,
    this.thumbPath,
  });

  final String productName;
  final int qty;
  final double unitPrice;
  final double? listPrice;

  /// Thumbnail path embedded from `products(thumb_path)` (optional).
  final String? thumbPath;

  factory SaleLine.fromMap(Map<String, dynamic> map) {
    return SaleLine(
      productName: (map['product_name'] as String?) ?? '',
      qty: (map['qty'] as num?)?.toInt() ?? 0,
      unitPrice: (map['unit_price'] as num?)?.toDouble() ?? 0,
      listPrice: (map['list_price'] as num?)?.toDouble(),
      thumbPath: _thumbFrom(map['products']),
    );
  }
}

String? _thumbFrom(Object? embedded) {
  if (embedded is Map) return embedded['thumb_path'] as String?;
  if (embedded is List && embedded.isNotEmpty) {
    final first = embedded.first;
    if (first is Map) return first['thumb_path'] as String?;
  }
  return null;
}

/// A sale row for the employee's "My sales" list.
class SaleSummary {
  const SaleSummary({
    required this.id,
    required this.createdAt,
    required this.total,
    required this.voided,
    required this.paymentMethodName,
    required this.lines,
  });

  final String id;
  final DateTime createdAt;
  final double total;
  final bool voided;
  final String paymentMethodName;
  final List<SaleLine> lines;

  int get itemCount => lines.fold(0, (sum, l) => sum + l.qty);

  factory SaleSummary.fromMap(Map<String, dynamic> map) {
    return SaleSummary(
      id: map['id'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      total: (map['total'] as num?)?.toDouble() ?? 0,
      voided: (map['voided'] as bool?) ?? false,
      paymentMethodName: _embeddedName(map['payment_methods']),
      lines: _linesFrom(map['sale_items']),
    );
  }
}

/// Read-only sale detail (employee view).
class SaleDetail {
  const SaleDetail({
    required this.id,
    required this.createdAt,
    required this.total,
    required this.voided,
    required this.paymentMethodName,
    required this.lines,
    this.customerName,
    this.customerPhone,
    this.note,
  });

  final String id;
  final DateTime createdAt;
  final double total;
  final bool voided;
  final String paymentMethodName;
  final List<SaleLine> lines;
  final String? customerName;
  final String? customerPhone;
  final String? note;

  factory SaleDetail.fromMap(Map<String, dynamic> map) {
    return SaleDetail(
      id: map['id'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      total: (map['total'] as num?)?.toDouble() ?? 0,
      voided: (map['voided'] as bool?) ?? false,
      paymentMethodName: _embeddedName(map['payment_methods']),
      lines: _linesFrom(map['sale_items']),
      customerName: map['customer_name'] as String?,
      customerPhone: map['customer_phone'] as String?,
      note: map['note'] as String?,
    );
  }
}

String _embeddedName(Object? embedded) {
  if (embedded is Map) return (embedded['name'] as String?) ?? '';
  if (embedded is List && embedded.isNotEmpty) {
    final first = embedded.first;
    if (first is Map) return (first['name'] as String?) ?? '';
  }
  return '';
}

List<SaleLine> _linesFrom(Object? raw) {
  if (raw is! List) return const [];
  return raw
      .whereType<Map>()
      .map((m) => SaleLine.fromMap(Map<String, dynamic>.from(m)))
      .toList();
}

class PaymentSplit {
  const PaymentSplit({
    required this.name,
    required this.total,
    required this.count,
  });

  final String name;
  final double total;
  final int count;

  factory PaymentSplit.fromMap(Map<String, dynamic> map) {
    return PaymentSplit(
      name: (map['name'] as String?) ?? '',
      total: (map['total'] as num?)?.toDouble() ?? 0,
      count: (map['count'] as num?)?.toInt() ?? 0,
    );
  }
}

class EmployeeSplit {
  const EmployeeSplit({
    required this.fullName,
    required this.total,
    required this.count,
  });

  final String fullName;
  final double total;
  final int count;

  factory EmployeeSplit.fromMap(Map<String, dynamic> map) {
    return EmployeeSplit(
      fullName: (map['full_name'] as String?) ?? '',
      total: (map['total'] as num?)?.toDouble() ?? 0,
      count: (map['count'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Result of the `dashboard_summary` RPC (today's numbers).
class DashboardSummary {
  const DashboardSummary({
    required this.totalSales,
    required this.saleCount,
    required this.profit,
    required this.lowStockCount,
    required this.byPayment,
    required this.byEmployee,
  });

  final double totalSales;
  final int saleCount;
  final double profit;
  final int lowStockCount;
  final List<PaymentSplit> byPayment;
  final List<EmployeeSplit> byEmployee;

  factory DashboardSummary.fromMap(Map<String, dynamic> map) {
    List<Map<String, dynamic>> listOf(Object? raw) {
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    return DashboardSummary(
      totalSales: (map['total_sales'] as num?)?.toDouble() ?? 0,
      saleCount: (map['sale_count'] as num?)?.toInt() ?? 0,
      profit: (map['profit'] as num?)?.toDouble() ?? 0,
      lowStockCount: (map['low_stock_count'] as num?)?.toInt() ?? 0,
      byPayment: listOf(map['by_payment']).map(PaymentSplit.fromMap).toList(),
      byEmployee: listOf(
        map['by_employee'],
      ).map(EmployeeSplit.fromMap).toList(),
    );
  }
}

/// One entry in the Home live activity feed.
class ActivityEntry {
  const ActivityEntry({
    required this.id,
    required this.createdAt,
    required this.total,
    required this.voided,
    required this.employeeName,
    required this.paymentMethodName,
    required this.lines,
  });

  final String id;
  final DateTime createdAt;
  final double total;
  final bool voided;
  final String employeeName;
  final String paymentMethodName;
  final List<SaleLine> lines;

  int get itemCount => lines.fold(0, (sum, l) => sum + l.qty);

  bool get soldBelowPrice =>
      lines.any((l) => l.listPrice != null && l.unitPrice < l.listPrice!);

  factory ActivityEntry.fromMap(Map<String, dynamic> map) {
    String nameOf(Object? embedded) {
      if (embedded is Map) return (embedded['full_name'] as String?) ?? '';
      if (embedded is List && embedded.isNotEmpty) {
        final first = embedded.first;
        if (first is Map) return (first['full_name'] as String?) ?? '';
      }
      return '';
    }

    String payName(Object? embedded) {
      if (embedded is Map) return (embedded['name'] as String?) ?? '';
      if (embedded is List && embedded.isNotEmpty) {
        final first = embedded.first;
        if (first is Map) return (first['name'] as String?) ?? '';
      }
      return '';
    }

    return ActivityEntry(
      id: map['id'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      total: (map['total'] as num?)?.toDouble() ?? 0,
      voided: (map['voided'] as bool?) ?? false,
      employeeName: nameOf(map['sold_by_profile']),
      paymentMethodName: payName(map['payment_methods']),
      lines: _linesFrom(map['sale_items']),
    );
  }
}

/// A row of `products`.
class Product {
  const Product({
    required this.id,
    required this.name,
    this.categoryId,
    required this.trackMode,
    this.brand,
    this.compatibleModels,
    this.condition = 'new',
    this.imei,
    required this.salePrice,
    required this.qty,
    required this.lowStockThreshold,
    this.shelfLocation,
    this.imagePath,
    this.thumbPath,
    this.notes,
    this.active = true,
    this.costPrice,
  });

  final String id;
  final String name;
  final String? categoryId;
  final TrackMode trackMode;
  final String? brand;
  final String? compatibleModels;
  final String condition;
  final String? imei;
  final double salePrice;
  final int qty;
  final int lowStockThreshold;
  final String? shelfLocation;
  final String? imagePath;
  final String? thumbPath;
  final String? notes;
  final bool active;

  /// Buying price (admin only; null/absent for employees).
  final double? costPrice;

  bool get isUnit => trackMode == TrackMode.unit;
  bool get isOutOfStock => qty <= 0;
  bool get isLowStock => active && qty <= lowStockThreshold;

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as String,
      name: map['name'] as String,
      categoryId: map['category_id'] as String?,
      trackMode: (map['track_mode'] as String?) == 'unit'
          ? TrackMode.unit
          : TrackMode.quantity,
      brand: map['brand'] as String?,
      compatibleModels: map['compatible_models'] as String?,
      condition: (map['condition'] as String?) ?? 'new',
      imei: map['imei'] as String?,
      salePrice: (map['sale_price'] as num?)?.toDouble() ?? 0,
      qty: (map['qty'] as num?)?.toInt() ?? 0,
      lowStockThreshold: (map['low_stock_threshold'] as num?)?.toInt() ?? 0,
      shelfLocation: map['shelf_location'] as String?,
      imagePath: map['image_path'] as String?,
      thumbPath: map['thumb_path'] as String?,
      notes: map['notes'] as String?,
      active: (map['active'] as bool?) ?? true,
      costPrice: _costPriceFrom(map['product_costs']),
    );
  }
}

double? _costPriceFrom(Object? embedded) {
  if (embedded is Map && embedded['cost_price'] != null) {
    return (embedded['cost_price'] as num).toDouble();
  }
  if (embedded is List && embedded.isNotEmpty) {
    final first = embedded.first;
    if (first is Map && first['cost_price'] != null) {
      return (first['cost_price'] as num).toDouble();
    }
  }
  return null;
}
