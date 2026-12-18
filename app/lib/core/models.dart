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
    );
  }
}
