import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_controller.dart';

/// Single app-wide auth controller. `init()` restores the saved session.
final authControllerProvider = Provider<AuthController>((ref) {
  final controller = AuthController(Supabase.instance.client);
  ref.onDispose(controller.dispose);
  unawaited(controller.init());
  return controller;
});
