import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/connectivity_provider.dart';
import '../../core/formatters.dart';
import '../../core/offline_cache.dart';
import '../../core/offline_warmup.dart';
import '../../core/router.dart';
import '../../features/auth/auth_controller.dart';
import '../../features/auth/auth_providers.dart';
import '../../features/notifications/app_notifications.dart';
import '../../features/sales/offline_sale_queue.dart';
import '../../l10n/gen/app_localizations.dart';
import 'offline_banner.dart';
import 'offline_sync_widgets.dart';

/// Most recent time saved snapshots were written for the signed-in user,
/// shown in the offline banner.
final offlineSavedAtProvider = FutureProvider.autoDispose<DateTime?>((ref) async {
  final userId = ref.watch(authProfileProvider)?.id;
  if (userId == null) return null;
  return OfflineCacheStore.latestSavedAt(userId);
});

String offlineSavedAtMessage(DateTime? at, AppLocalizations l10n) {
  if (at == null) return l10n.offlineBanner;
  final local = toShopTime(at);
  final now = toShopTime(DateTime.now());
  final sameDay =
      local.year == now.year && local.month == now.month && local.day == now.day;
  final time = formatShopTime(at);
  final label = sameDay ? time : '${formatShopDate(at)}, $time';
  return l10n.offlineShowingSavedAt(label);
}

/// App-wide glue for Release behaviour:
/// - keeps the offline sale queue running for the signed-in user,
/// - shows a slim "No internet. Showing saved items." banner while offline,
/// - initialises local alerts/tray notifications,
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
  String? _retriedForUser;
  String? _warmedForUser;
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
    final connectivity = ref.watch(connectivityProvider).value;
    final offline = isOfflineResults(connectivity);
    final online = connectivity != null && !offline;
    _onConnectionChanged(offline, l10n);

    ref.listen<ConnectionStatus>(connectionStatusProvider, (_, next) {
      if (next == ConnectionStatus.connected) {
        unawaited(ref.read(authControllerProvider).revalidateProfile());
      }
    });

    final auth = ref.watch(authControllerProvider);
    final signedIn = auth.status == AuthStatus.signedIn;
    final profile = signedIn ? auth.profile : null;
    final userId = profile?.id;

    if (userId != null) {
      ref.watch(offlineOutboxProvider);
      if (_retriedForUser != userId) {
        _retriedForUser = userId;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          unawaited(ref.read(offlineOutboxProvider.notifier).retryAll());
        });
      }
      if (online && profile != null && _warmedForUser != userId) {
        _warmedForUser = userId;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          unawaited(warmOfflineCache(ref, profile));
        });
      }
    } else {
      if (_retriedForUser != null) _retriedForUser = null;
      if (_warmedForUser != null) _warmedForUser = null;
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
            child: OfflineBanner(
              message: offlineSavedAtMessage(
                signedIn
                    ? ref.watch(offlineSavedAtProvider).value
                    : null,
                l10n,
              ),
            ),
          )
        else
          const SafeArea(bottom: false, child: OfflineSyncStrip()),
        Expanded(child: widget.child),
      ],
    );
  }
}
