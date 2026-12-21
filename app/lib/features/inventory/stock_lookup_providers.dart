import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models.dart';
import '../../core/offline_cache.dart';
import '../../core/supabase_provider.dart';
import '../auth/auth_providers.dart';

/// Safe product columns for the employee Stock lookup: no costs, notes or
/// admin-only tables are ever requested (RLS hides product_costs anyway).
final employeeStockProvider = FutureProvider<List<Product>>((ref) async {
  final profile = ref.watch(authProfileProvider);
  final client = ref.watch(supabaseProvider);
  final raw = await cachedRaw(
    userId: profile?.id,
    key: 'stock_lookup',
    fetch: () async => client
        .from('products')
        .select(
          'id, name, category_id, track_mode, brand, compatible_models, '
          'condition, imei, imei2, sale_price, qty, low_stock_threshold, '
          'shelf_location, image_path, thumb_path, active',
        )
        .order('name', ascending: true),
  );
  return (raw as List? ?? const [])
      .whereType<Map>()
      .map((r) => Product.fromMap(Map<String, dynamic>.from(r)))
      .toList();
});
