import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models.dart';
import '../../core/supabase_provider.dart';
import '../auth/auth_providers.dart';

/// All categories (including turned-off ones) for the Settings screen.
final settingsCategoriesProvider = FutureProvider<List<Category>>((ref) async {
  ref.watch(authProfileProvider);
  final client = ref.watch(supabaseProvider);
  final rows = await client
      .from('categories')
      .select('id, name, sort_order, active')
      .order('sort_order')
      .order('name');
  return (rows as List)
      .map((r) => Category.fromMap(Map<String, dynamic>.from(r as Map)))
      .toList();
});

/// Shop settings row, readable by every active staff member.
final shopSettingsProvider = FutureProvider<ShopSettings>((ref) async {
  ref.watch(authProfileProvider);
  final client = ref.watch(supabaseProvider);
  final row = await client
      .from('shop_settings')
      .select(
        'shop_name, default_low_stock, latest_version, min_version, '
        'android_url, windows_url',
      )
      .eq('id', 1)
      .maybeSingle();
  if (row == null) {
    throw StateError('settings_not_found');
  }
  return ShopSettings.fromMap(Map<String, dynamic>.from(row));
});
