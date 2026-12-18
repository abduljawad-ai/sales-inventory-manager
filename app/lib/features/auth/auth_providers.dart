import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/models.dart';
import 'auth_controller.dart';

/// Single app-wide auth controller. `init()` restores the saved session.
final authControllerProvider = Provider<AuthController>((ref) {
  final controller = AuthController(Supabase.instance.client);
  ref.onDispose(controller.dispose);
  unawaited(controller.init());
  return controller;
});

/// Reactive copy of the signed-in profile. Data controllers watch this so
/// logging out / switching accounts clears the previous user's cached lists
/// and unsubscribes their Realtime channels.
final authProfileProvider =
    NotifierProvider<AuthProfileNotifier, AppProfile?>(
        AuthProfileNotifier.new);

class AuthProfileNotifier extends Notifier<AppProfile?> {
  @override
  AppProfile? build() {
    final auth = ref.watch(authControllerProvider);
    final sub = auth.profileChanges.listen((p) => state = p);
    ref.onDispose(sub.cancel);
    return auth.profile;
  }
}
