import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/connectivity_provider.dart';
import '../../core/router.dart';
import '../../features/auth/auth_controller.dart';
import '../../features/auth/auth_providers.dart';
import '../../features/notifications/app_notifications.dart';
import '../../features/sales/offline_sale_queue.dart';
import '../../l10n/gen/app_localizations.dart';
import 'offline_banner.dart';

/// App-wide glue for Release behaviour:
/// - keeps the offline sale queue running for the signed-in user,
/// - shows a slim "No internet. Showing saved items." banner while offline,
/// - initialises push/tray notifications and syncs the admin push token,
/// - opens the screen a notification tap points to.
class AppConnectivityFrame extends ConsumerStatefulWidget {
  const AppConnectivityFrame({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppConnectivityFrame> createState() =>
      _AppConnectivityFrameState();
}

class _AppConnectivityFrameState extends ConsumerState<AppConnectivityFrame> {
  bool _wasOffline = false;
  bool _notificationsReady = false;
  bool _queueSyncScheduled = false;
  String? _retriedForUser;
  String? _lastPushAdminId;
  String? _pendingRoute;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_initNotifications());
    });
  }

  Future<void> _initNotifications() async {
    if (_notificationsReady || !mounted) return;
    _notificationsReady = true;
    final l10n = AppLocalizations.of(context);
    await AppNotifications.init(
      onOpenRoute: _handleOpenRoute,
      openLabel: l10n.openAppLabel,
      quitLabel: l10n.quitLabel,
    );
  }

  void _handleOpenRoute(String route) {
    final auth = ref.read(authControllerProvider);
    if (!mounted) {
      _pendingRoute = route;
      return;
    }
    if (auth.status == AuthStatus.signedIn) {
      ref.read(routerProvider).go(route);
    } else {
      _pendingRoute = route;
    }
  }

  void _onConnectionChanged(bool offline, AppLocalizations l10n) {
    final wentOnline = _wasOffline && !offline;
    _wasOffline = offline;
    if (wentOnline) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(l10n.onlineAgain)));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final offline = isOfflineResults(ref.watch(connectivityProvider).value);
    _onConnectionChanged(offline, l10n);

    final auth = ref.watch(authControllerProvider);
    final signedIn = auth.status == AuthStatus.signedIn;
    final profile = signedIn ? auth.profile : null;
    final userId = profile?.id;

    if (userId != null) {
      ref.watch(offlineQueueProvider);
      if (_retriedForUser != userId) {
        _retriedForUser = userId;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          unawaited(ref.read(offlineQueueProvider.notifier).retryAll());
        });
      }
    } else if (_retriedForUser != null) {
      _retriedForUser = null;
    }

    // Keep the admin push token in step with the signed-in admin.
    final pushAdminId = signedIn && (profile?.isAdmin ?? false)
        ? profile?.id
        : null;
    if (_lastPushAdminId != pushAdminId) {
      final changed = _lastPushAdminId != null || pushAdminId != null;
      _lastPushAdminId = pushAdminId;
      if (changed && !_queueSyncScheduled) {
        _queueSyncScheduled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _queueSyncScheduled = false;
          if (!mounted) return;
          unawaited(
            AppNotifications.syncSession(
              userId: pushAdminId,
              isAdmin: pushAdminId != null,
            ),
          );
        });
      }
    }

    // A notification tap that arrived before sign-in completes is opened once.
    final pending = _pendingRoute;
    if (signedIn && pending != null) {
      _pendingRoute = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(routerProvider).go(pending);
      });
    }

    return Column(
      children: [
        if (offline)
          SafeArea(
            bottom: false,
            child: OfflineBanner(message: l10n.offlineBanner),
          ),
        Expanded(child: widget.child),
      ],
    );
  }
}
