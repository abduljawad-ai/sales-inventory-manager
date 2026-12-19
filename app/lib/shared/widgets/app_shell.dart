import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/shop_providers.dart';
import '../../core/theme.dart';
import '../../features/auth/auth_providers.dart';
import '../../features/dashboard/dashboard_providers.dart';
import '../../features/inventory/inventory_providers.dart';
import '../../features/notifications/app_notifications.dart';
import '../../features/settings/update_check.dart';
import '../../features/udhaar/udhaar_providers.dart';
import '../../l10n/gen/app_localizations.dart';
import 'connection_status_indicator.dart';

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

/// Adaptive shell matching the ShopStock design system:
/// - Windows (wide): 228px left rail with brand, nav list, profile footer and
///   live Wi-Fi connection status.
/// - Android (narrow): compact branded top bar on root tabs (nested screens
///   show their own contextual header) and bottom navigation bar.
class AppShell extends ConsumerWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
    required this.destinations,
    required this.location,
  });

  final StatefulNavigationShell navigationShell;
  final List<AppDestination> destinations;
  final String location;

  static bool _isRootLocation(String loc) {
    return loc == '/home' ||
        loc == '/stock' ||
        loc == '/sales' ||
        loc == '/udhaar' ||
        loc == '/more' ||
        loc == '/sell' ||
        loc == '/my-sales';
  }

  void _goTo(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  String? _initials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return null;
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts.last.isNotEmpty) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return trimmed.substring(0, 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(authProfileProvider);
    final shopName = ref.watch(shopNameProvider).value ?? '';
    final isAdmin = profile?.isAdmin ?? false;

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
      for (final d in destinations)
        if (d.label == l10n.navStock && lowStockCount > 0)
          AppDestination(
            label: d.label,
            icon: d.icon,
            selectedIcon: d.selectedIcon,
            badgeCount: lowStockCount,
          )
        else
          d,
    ];

    final isWide =
        MediaQuery.sizeOf(context).width >= ShopTokens.wideBreakpoint;
    final brandSubtitle = isAdmin
        ? (shopName.isNotEmpty ? shopName : l10n.shopFallback)
        : profile == null
        ? (shopName.isNotEmpty ? shopName : l10n.shopFallback)
        : profile.fullName;

    if (!isWide) {
      final showTopBar = _isRootLocation(location);
      return Scaffold(
        body: Column(
          children: [
            if (showTopBar)
              Container(
                decoration: BoxDecoration(
                  color: context.colors.surfaceContainerLow,
                  border: Border(
                    bottom: BorderSide(color: context.colors.outlineVariant),
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: context.colors.primary,
                            borderRadius: BorderRadius.circular(
                              ShopTokens.radiusControl,
                            ),
                          ),
                          child: Icon(
                            Icons.smartphone,
                            size: 18,
                            color: context.colors.onPrimary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                l10n.appTitle,
                                style: context.texts.titleMedium?.copyWith(
                                  height: 1.1,
                                ),
                              ),
                              Text(
                                isAdmin
                                    ? brandSubtitle
                                    : '${profile?.fullName ?? brandSubtitle} · ${l10n.counterLabel}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.texts.labelSmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        const ConnectionStatusIndicator(compact: true),
                      ],
                    ),
                  ),
                ),
              ),
            Expanded(child: navigationShell),
          ],
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: context.colors.surfaceContainerLow,
            border: Border(
              top: BorderSide(color: context.colors.outlineVariant),
            ),
          ),
          child: NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _goTo,
            destinations: [
              for (final d in resolvedDestinations)
                NavigationDestination(
                  icon: _NavIcon(icon: d.icon, badge: d.badgeCount),
                  selectedIcon: _NavIcon(
                    icon: d.selectedIcon,
                    badge: d.badgeCount,
                  ),
                  label: d.label,
                ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          Container(
            width: ShopTokens.railWidth,
            color: context.colors.surfaceContainerLow,
            child: SafeArea(
              right: false,
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(ShopTokens.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(
                              left: ShopTokens.sm,
                              right: ShopTokens.sm,
                              top: ShopTokens.xs,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: context.colors.primary,
                                    borderRadius: BorderRadius.circular(
                                      ShopTokens.radiusControl,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.smartphone,
                                    size: 22,
                                    color: context.colors.onPrimary,
                                  ),
                                ),
                                const SizedBox(width: ShopTokens.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        l10n.appTitle,
                                        style: context.texts.titleMedium
                                            ?.copyWith(height: 1.15),
                                      ),
                                      Text(
                                        brandSubtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: context.texts.labelSmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: ShopTokens.xl),
                          for (
                            var i = 0;
                            i < resolvedDestinations.length;
                            i++
                          ) ...[
                            if (i > 0) const SizedBox(height: ShopTokens.xs),
                            _RailNavItem(
                              destination: resolvedDestinations[i],
                              selected: i == navigationShell.currentIndex,
                              onTap: () => _goTo(i),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(
                      ShopTokens.lg,
                      ShopTokens.lg,
                      ShopTokens.lg,
                      ShopTokens.lg,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: context.colors.outlineVariant),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: context.colors.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            _initials(profile?.fullName ?? '') ?? '?',
                            style: context.texts.labelMedium?.copyWith(
                              color: context.colors.onPrimaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(width: ShopTokens.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                profile?.fullName ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.texts.labelLarge?.copyWith(
                                  height: 1.15,
                                ),
                              ),
                              Text(
                                isAdmin
                                    ? l10n.ownerAdminLabel
                                    : l10n.counterLabel,
                                style: context.texts.labelSmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: ShopTokens.sm),
                        const ConnectionStatusIndicator(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          VerticalDivider(
            width: 1,
            thickness: 1,
            color: context.colors.outlineVariant,
          ),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }
}

class _RailNavItem extends StatelessWidget {
  const _RailNavItem({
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
    final fg = selected ? colors.primary : colors.onSurfaceVariant;
    return Material(
      color: selected ? colors.surfaceContainerHighest : Colors.transparent,
      borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: colors.surfaceContainer,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: ShopTokens.tapTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Icon(
                  selected ? destination.selectedIcon : destination.icon,
                  size: 22,
                  color: fg,
                ),
                const SizedBox(width: ShopTokens.md),
                Expanded(
                  child: Text(
                    destination.label,
                    style: context.texts.labelLarge?.copyWith(
                      color: fg,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
                if (destination.badgeCount > 0)
                  Container(
                    constraints: const BoxConstraints(
                      minWidth: 24,
                      minHeight: 24,
                    ),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: context.shopColors.warningContainer,
                      borderRadius: BorderRadius.circular(
                        ShopTokens.radiusPill,
                      ),
                    ),
                    child: Text(
                      '${destination.badgeCount}',
                      style: context.texts.labelSmall?.copyWith(
                        color: context.shopColors.onWarningContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  const _NavIcon({required this.icon, required this.badge});

  final IconData icon;
  final int badge;

  @override
  Widget build(BuildContext context) {
    if (badge <= 0) return Icon(icon);
    return Badge(
      backgroundColor: context.shopColors.warningContainer,
      textColor: context.shopColors.onWarningContainer,
      label: Text('$badge'),
      child: Icon(icon),
    );
  }
}
