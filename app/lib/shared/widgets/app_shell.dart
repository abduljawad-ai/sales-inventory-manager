import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/connectivity_provider.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/offline_actions.dart';
import '../../features/auth/auth_providers.dart';
import '../../features/dashboard/dashboard_providers.dart';
import '../../features/inventory/inventory_providers.dart';
import '../../features/notifications/app_notifications.dart';
import '../../features/settings/update_check.dart';
import '../../features/udhaar/udhaar_providers.dart';
import '../../l10n/gen/app_localizations.dart';
import 'account_menu_button.dart' show AccountMenuAction;
import 'v2_ui.dart';

/// In-memory guard so each due customer only fires one local alert per run.
final Set<String> _dueAlertKeys = <String>{};

class AppDestination {
  const AppDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final int badgeCount;
}

/// Adaptive shell matching the uiv2 "MobiTrack" design system:
/// - Windows / wide: 56px top bar with brand, search, alerts and profile,
///   208px white sidebar with nav list.
/// - Android / narrow: 48px top bar with hamburger + slide-over drawer.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
    required this.destinations,
    required this.location,
  });

  final StatefulNavigationShell navigationShell;
  final List<AppDestination> destinations;
  final String location;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  ActivityEntry? _liveSaleAlert;
  Timer? _liveAlertTimer;

  @override
  void dispose() {
    _liveAlertTimer?.cancel();
    super.dispose();
  }

  void _showLiveSale(ActivityEntry entry) {
    _liveAlertTimer?.cancel();
    setState(() => _liveSaleAlert = entry);
    _liveAlertTimer = Timer(const Duration(seconds: 10), () {
      if (mounted) setState(() => _liveSaleAlert = null);
    });
  }

  void _dismissLiveSale() {
    _liveAlertTimer?.cancel();
    setState(() => _liveSaleAlert = null);
  }

  void _goTo(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(authProfileProvider);
    final isAdmin = profile?.isAdmin ?? false;
    final isWide = context.isWide;

    if (profile != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          checkForUpdates(context, ref, onLaunch: true);
        }
      });
    }

    // Local alerts for live sales and newly low-stock products while the app
    // is running (Windows toast / Android notification), driven by Supabase
    // Realtime. No Firebase or push service is used.
    if (isAdmin) {
      ref.listen<AsyncValue<DashboardData>>(dashboardControllerProvider, (
        previous,
        next,
      ) {
        final prevFeed = previous?.value?.feed;
        final data = next.value;
        if (prevFeed == null || data == null) return;
        final known = prevFeed.map((e) => e.id).toSet();
        for (final entry in data.feed) {
          if (known.contains(entry.id) || entry.voided) continue;
          _showLiveSale(entry);
          unawaited(
            AppNotifications.showLocal(
              title: l10n.notifNewSaleTitle,
              body: l10n.notifSaleBody(
                entry.employeeName,
                entry.itemCount,
                formatMoney(entry.total),
                entry.paymentMethodName,
              ),
              route: '/sales/${entry.id}',
            ),
          );
        }
      });
      ref.listen<AsyncValue<List<UdhaarCustomer>>>(udhaarCustomersProvider, (
        previous,
        next,
      ) {
        final customers = next.value;
        if (customers == null) return;
        final today = shopToday();
        for (final customer in customers) {
          final due = customer.effectiveDueDate;
          if (due == null) continue;
          if (daysBetweenDateOnly(due, today) > 0) continue;
          final key = '${customer.id}|${isoDateOnly(due)}';
          if (!_dueAlertKeys.add(key)) continue;
          unawaited(
            AppNotifications.showLocal(
              title: l10n.notifUdhaarDueTitle,
              body: l10n.notifUdhaarDueBody(
                customer.name.trim().isEmpty
                    ? l10n.customerLabel
                    : customer.name.trim(),
                formatMoney(customer.balance),
              ),
              route: '/udhaar/${customer.id}',
            ),
          );
        }
      });
      ref.listen<AsyncValue<List<Product>>>(stockControllerProvider, (
        previous,
        next,
      ) {
        final prev = previous?.value;
        final products = next.value;
        if (prev == null || products == null) return;
        final prevLow = prev
            .where((p) => p.isLowStock)
            .map((p) => p.id)
            .toSet();
        for (final product in products) {
          if (!product.isLowStock || prevLow.contains(product.id)) continue;
          unawaited(
            AppNotifications.showLocal(
              title: l10n.notifLowStockTitle,
              body: l10n.notifLowStockBody(product.name, product.qty),
              route: '/stock/product/${product.id}',
            ),
          );
        }
      });
    }

    int lowStockCount = 0;
    if (isAdmin) {
      final products = ref.watch(stockControllerProvider).value;
      if (products != null) {
        lowStockCount = products.where((p) => p.isLowStock).length;
      }
    }

    final resolvedDestinations = [
      for (final d in widget.destinations)
        if (d.label == l10n.navInventory && lowStockCount > 0)
          AppDestination(
            label: d.label,
            icon: d.icon,
            selectedIcon: d.selectedIcon,
            badgeCount: lowStockCount,
          )
        else
          d,
    ];

    final roleLabel = isAdmin ? l10n.roleAdminLabel : l10n.roleEmployeePosLabel;
    final displayName = isAdmin
        ? l10n.roleAdminLabel
        : (profile?.fullName.trim().isNotEmpty == true
              ? profile!.fullName.trim()
              : l10n.employeeLabel);
    final searchHint = isAdmin
        ? (widget.location.startsWith('/sales')
              ? l10n.topSearchInvoiceHint
              : l10n.topSearchHint)
        : (widget.location.startsWith('/my-sales')
              ? l10n.topSearchInvoiceHint
              : l10n.topSearchEmployeeHint);

    void openAccount() {
      context.push('/account-settings');
    }

    void logout() {
      unawaited(signOutWithOutboxGuard(context, ref));
    }

    final topBar = _TopBar(
      roleLabel: roleLabel,
      isAdmin: isAdmin,
      displayName: displayName,
      searchHint: searchHint,
      profile: profile,
      onAccount: openAccount,
      onLogout: logout,
      onOpenDrawer: () => _scaffoldKey.currentState?.openDrawer(),
      onBell: () {
        if (isAdmin) {
          context.go('/sales');
        } else {
          context.go('/my-sales');
        }
      },
    );

    Widget withLiveAlert(Widget shell) {
      return Stack(
        children: [
          Positioned.fill(child: shell),
          if (_liveSaleAlert != null)
            Align(
              alignment: Alignment.topRight,
              child: SafeArea(
                child: Padding(
                  padding: EdgeInsets.only(
                    top: isWide ? 64 : 52,
                    left: 10,
                    right: isWide ? 16 : 10,
                  ),
                  child: _LiveSaleAlertCard(
                    entry: _liveSaleAlert!,
                    onDismiss: _dismissLiveSale,
                    onView: () {
                      final entry = _liveSaleAlert;
                      _dismissLiveSale();
                      if (entry != null) context.go('/sales/${entry.id}');
                    },
                  ),
                ),
              ),
            ),
        ],
      );
    }

    if (!isWide) {
      return withLiveAlert(
        Scaffold(
          key: _scaffoldKey,
          drawer: Drawer(
            width: 256,
            backgroundColor: context.colors.surfaceContainerLowest,
            shape: const RoundedRectangleBorder(),
            child: SafeArea(
              right: false,
              child: Column(
                children: [
                  SizedBox(
                    height: 48,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        children: [
                          const MobiTrackLogo(size: 28, radius: 6),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.brandName,
                                  style: context.texts.titleSmall?.copyWith(
                                    height: 1.1,
                                  ),
                                ),
                                Text(
                                  roleLabel,
                                  style: context.texts.labelMedium?.copyWith(
                                    fontSize: 11,
                                    color: context.colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          V2IconButton(
                            icon: Icons.close,
                            tooltip: l10n.closeButton,
                            onPressed: () => Navigator.of(context).maybePop(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Divider(height: 1, color: context.colors.outlineVariant),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(12),
                      children: [
                        for (
                          var i = 0;
                          i < resolvedDestinations.length;
                          i++
                        ) ...[
                          if (i > 0) const SizedBox(height: 4),
                          _SideNavItem(
                            destination: resolvedDestinations[i],
                            selected: i == widget.navigationShell.currentIndex,
                            onTap: () {
                              Navigator.of(context).maybePop();
                              _goTo(i);
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          body: Column(
            children: [
              topBar,
              Expanded(child: widget.navigationShell),
            ],
          ),
        ),
      );
    }

    return withLiveAlert(
      Scaffold(
        body: Column(
          children: [
            topBar,
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: ShopTokens.sidebarWidth,
                    decoration: BoxDecoration(
                      color: context.colors.surfaceContainerLowest,
                      border: Border(
                        right: BorderSide(color: context.colors.outlineVariant),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      right: false,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (
                              var i = 0;
                              i < resolvedDestinations.length;
                              i++
                            ) ...[
                              if (i > 0) const SizedBox(height: 4),
                              _SideNavItem(
                                destination: resolvedDestinations[i],
                                selected:
                                    i == widget.navigationShell.currentIndex,
                                onTap: () => _goTo(i),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(child: widget.navigationShell),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends ConsumerWidget {
  const _TopBar({
    required this.roleLabel,
    required this.isAdmin,
    required this.displayName,
    required this.searchHint,
    required this.profile,
    required this.onAccount,
    required this.onLogout,
    required this.onOpenDrawer,
    required this.onBell,
  });

  final String roleLabel;
  final bool isAdmin;
  final String displayName;
  final String searchHint;
  final AppProfile? profile;
  final VoidCallback onAccount;
  final VoidCallback onLogout;
  final VoidCallback onOpenDrawer;
  final VoidCallback onBell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isWide = context.isWide;
    final connection = ref.watch(connectionStatusProvider);
    final status = connection;

    final topBar = Container(
      height: isWide ? ShopTokens.topBarHeight : ShopTokens.mobileBarHeight,
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: SafeArea(
        bottom: false,
        child: isWide
            ? Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    SizedBox(
                      width: 176,
                      child: Row(
                        children: [
                          const MobiTrackLogo(size: 32),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.brandName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.texts.titleSmall?.copyWith(
                                    height: 1.1,
                                  ),
                                ),
                                Text(
                                  roleLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.texts.labelMedium?.copyWith(
                                    fontSize: 11,
                                    height: 1.15,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 384),
                          child: V2SearchField(
                            hint: searchHint,
                            showShortcut: true,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (!isAdmin)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _TerminalChip(status: status),
                      ),
                    V2IconButton(
                      icon: Icons.notifications_none,
                      tooltip: l10n.notifNewSaleTitle,
                      dot: true,
                      onPressed: onBell,
                    ),
                    const SizedBox(width: 4),
                    _TopAccountButton(
                      profile: profile,
                      displayName: displayName,
                      onAccount: onAccount,
                      onLogout: onLogout,
                    ),
                  ],
                ),
              )
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    V2IconButton(
                      icon: Icons.menu,
                      tooltip: l10n.expandSidebar,
                      size: 36,
                      onPressed: onOpenDrawer,
                    ),
                    const SizedBox(width: 2),
                    const MobiTrackLogo(size: 24, radius: 6),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        l10n.brandName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    if (!isAdmin) ...[
                      _TerminalChip(status: status, compact: true),
                      const SizedBox(width: 4),
                    ] else ...[
                      V2IconButton(
                        icon: Icons.search,
                        tooltip: l10n.searchLabel,
                        size: 34,
                        iconSize: 19,
                        onPressed: () {},
                      ),
                      V2IconButton(
                        icon: Icons.notifications_none,
                        tooltip: l10n.notifNewSaleTitle,
                        size: 34,
                        iconSize: 19,
                        dot: true,
                        onPressed: onBell,
                      ),
                    ],
                    _TopAccountButton(
                      profile: profile,
                      displayName: displayName,
                      avatarOnly: true,
                      onAccount: onAccount,
                      onLogout: onLogout,
                    ),
                  ],
                ),
              ),
      ),
    );
    return topBar;
  }
}

class _TopAccountButton extends StatelessWidget {
  const _TopAccountButton({
    required this.profile,
    required this.displayName,
    required this.onAccount,
    required this.onLogout,
    this.avatarOnly = false,
  });

  final AppProfile? profile;
  final String displayName;
  final VoidCallback onAccount;
  final VoidCallback onLogout;
  final bool avatarOnly;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final name = profile?.fullName ?? '';
    final roleLabel = (profile?.isAdmin ?? false)
        ? l10n.ownerAdminLabel
        : l10n.counterLabel;
    final avatarSize = avatarOnly ? 24.0 : 28.0;
    final avatarText = name.trim().isEmpty
        ? '?'
        : (name.trim().split(RegExp(r'\s+')).length >= 2
              ? '${name.trim().split(RegExp(r'\s+')).first[0]}${name.trim().split(RegExp(r'\s+')).last[0]}'
                    .toUpperCase()
              : name.trim()[0].toUpperCase());
    final avatar = Container(
      width: avatarSize,
      height: avatarSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        shape: BoxShape.circle,
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Text(
        avatarText,
        style: context.texts.labelMedium?.copyWith(
          fontSize: avatarOnly ? 10 : 11,
          color: colors.onPrimaryContainer,
          fontWeight: FontWeight.w600,
          height: 1,
        ),
      ),
    );

    final child = avatarOnly
        ? Padding(padding: const EdgeInsets.all(2), child: avatar)
        : Padding(
            padding: const EdgeInsets.only(left: 4, right: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                avatar,
                const SizedBox(width: 8),
                Text(displayName, style: context.texts.labelLarge),
                const SizedBox(width: 2),
                Icon(
                  Icons.expand_more,
                  size: 18,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ),
          );

    return PopupMenuButton<AccountMenuAction>(
      tooltip: l10n.accountMenu,
      position: PopupMenuPosition.under,
      constraints: const BoxConstraints(minWidth: 190, maxWidth: 260),
      color: colors.surfaceContainerLowest,
      onSelected: (action) {
        switch (action) {
          case AccountMenuAction.account:
            onAccount();
          case AccountMenuAction.logout:
            onLogout();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<AccountMenuAction>(
          enabled: false,
          height: 56,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.texts.labelLarge,
              ),
              const SizedBox(height: 2),
              Text(
                profile?.username != null && profile!.username!.isNotEmpty
                    ? '@${profile!.username} · $roleLabel'
                    : roleLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.texts.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<AccountMenuAction>(
          value: AccountMenuAction.account,
          child: Row(
            children: [
              const Icon(Icons.person_outline, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text(l10n.accountSettingsTitle)),
            ],
          ),
        ),
        PopupMenuItem<AccountMenuAction>(
          value: AccountMenuAction.logout,
          child: Row(
            children: [
              Icon(Icons.logout, size: 18, color: colors.error),
              const SizedBox(width: 8),
              Expanded(
                child: Text(l10n.logout, style: TextStyle(color: colors.error)),
              ),
            ],
          ),
        ),
      ],
      child: child,
    );
  }
}

class _TerminalChip extends StatelessWidget {
  const _TerminalChip({required this.status, this.compact = false});

  final ConnectionStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = switch (status) {
      ConnectionStatus.connected => l10n.terminalOnline,
      ConnectionStatus.connecting => l10n.terminalConnecting,
      ConnectionStatus.disconnected => l10n.terminalOffline,
    };
    final tone = switch (status) {
      ConnectionStatus.connected => V2Tone.success,
      ConnectionStatus.connecting => V2Tone.warning,
      ConnectionStatus.disconnected => V2Tone.danger,
    };
    return V2Chip(
      label: compact ? l10n.terminalCompactOnline : text,
      tone: tone,
      outlined: false,
      dense: compact,
      leading: V2LiveDot(size: compact ? 5 : 6),
    );
  }
}

class _SideNavItem extends StatelessWidget {
  const _SideNavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final AppDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fg = selected ? colors.onPrimaryContainer : colors.onSurfaceVariant;
    final bg = selected ? colors.primaryContainer : Colors.transparent;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: colors.surfaceContainer,
        child: SizedBox(
          height: 36,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(
                  selected ? destination.selectedIcon : destination.icon,
                  size: 18,
                  color: fg,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    destination.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.labelLarge?.copyWith(
                      color: fg,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
                if (destination.badgeCount > 0) ...[
                  const SizedBox(width: 4),
                  Container(
                    constraints: const BoxConstraints(minWidth: 20),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.errorContainer,
                      borderRadius: BorderRadius.circular(
                        ShopTokens.radiusPill,
                      ),
                    ),
                    child: Text(
                      '${destination.badgeCount}',
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.onErrorContainer,
                        fontSize: 10,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LiveSaleAlertCard extends ConsumerWidget {
  const _LiveSaleAlertCard({
    required this.entry,
    required this.onDismiss,
    required this.onView,
  });

  final ActivityEntry entry;
  final VoidCallback onDismiss;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final shop = context.shopColors;
    final firstLine = entry.lines.isNotEmpty ? entry.lines.first : null;
    final itemName = firstLine?.productName.trim().isNotEmpty == true
        ? firstLine!.productName
        : l10n.saleLabel;
    final profit = entry.lines.fold<double>(
      0,
      (sum, line) => sum + (line.profit ?? 0),
    );
    final shortId = entry.id.length >= 8
        ? entry.id.substring(0, 8).toUpperCase()
        : entry.id.toUpperCase();
    final customer = entry.customerName?.trim().isNotEmpty == true
        ? entry.customerName!.trim()
        : l10n.unknownCustomerLabel;
    final thumbPath = firstLine?.thumbPath;
    final thumbUrl = thumbPath == null
        ? null
        : ref.read(productImageStorageProvider).publicUrl(thumbPath);

    return Material(
      color: colors.surfaceContainerLowest,
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.18),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 384),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: shop.success),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          V2LiveDot(size: 8),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              l10n.liveSaleJustNow,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.texts.labelMedium?.copyWith(
                                color: shop.onSuccessContainer,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          V2Chip(
                            label: 'POS-01',
                            dense: true,
                            outlined: false,
                            tone: V2Tone.neutral,
                            textColor: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          V2IconButton(
                            icon: Icons.close,
                            size: 26,
                            iconSize: 16,
                            tooltip: l10n.dismissLabel,
                            onPressed: onDismiss,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          V2Thumb(url: thumbUrl, size: 40),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  l10n.itemSoldBy(entry.employeeName, itemName),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.texts.titleSmall,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${l10n.unitsCountShort(entry.itemCount)} · #$shortId · $customer',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.texts.labelMedium?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: colors.outlineVariant),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    formatMoney(entry.total),
                                    style: context.texts.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (firstLine?.unitCost != null)
                                    Text(
                                      '+${formatMoney(profit)} ${l10n.profitLabel}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.texts.labelMedium
                                          ?.copyWith(
                                            color: shop.onSuccessContainer,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            V2PayBadge(name: entry.paymentMethodName),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          V2Button(
                            label: l10n.dismissLabel,
                            variant: V2ButtonVariant.ghost,
                            small: true,
                            onPressed: onDismiss,
                          ),
                          const SizedBox(width: 6),
                          V2Button(
                            label: l10n.viewInvoiceLabel,
                            icon: Icons.receipt_long_outlined,
                            small: true,
                            onPressed: onView,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
