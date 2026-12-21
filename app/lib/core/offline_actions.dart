import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/auth_providers.dart';
import '../features/sales/offline_sale_queue.dart';
import '../../l10n/gen/app_localizations.dart';
import 'connectivity_provider.dart';

/// True when the device itself reports no connection at all. Setup edits are
/// online-only, so they check this before changing server data.
bool isDeviceOffline(WidgetRef ref) {
  return isOfflineResults(ref.read(connectivityProvider).value);
}

void showOfflineOnlyMessage(BuildContext context, WidgetRef ref) {
  final l10n = AppLocalizations.of(context);
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(l10n.offlineOnlineOnly)));
}

/// Returns true when the device is online (or unknown); otherwise shows the
/// plain "This change needs internet" message and returns false.
bool requireOnline(BuildContext context, WidgetRef ref) {
  if (!isDeviceOffline(ref)) return true;
  showOfflineOnlyMessage(context, ref);
  return false;
}

/// Signs out unless items are still waiting to sync (or need fixing).
Future<void> signOutWithOutboxGuard(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final outbox = ref.read(offlineOutboxProvider).value;
  if (outbox != null && outbox.isNotEmpty) {
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.offlineSignOutBlocked)));
    return;
  }
  await ref.read(authControllerProvider).signOut();
}
