import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/auth/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The shared Supabase client (initialized once in `main.dart`).
final supabaseProvider = Provider<SupabaseClient>((ref) {
  return ref.watch(authControllerProvider).client;
});
