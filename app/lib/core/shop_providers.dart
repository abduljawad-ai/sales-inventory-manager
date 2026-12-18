import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/auth_providers.dart';
import 'supabase_provider.dart';

/// Shop name shown in the shell brand area (from `shop_settings`, readable
/// by all active staff).
final shopNameProvider = FutureProvider<String>((ref) async {
  ref.watch(authProfileProvider);
  final client = ref.watch(supabaseProvider);
  try {
    final row = await client
        .from('shop_settings')
        .select('shop_name')
        .eq('id', 1)
        .maybeSingle();
    return ((row?['shop_name'] as String?) ?? '').trim();
  } catch (_) {
    return '';
  }
});
