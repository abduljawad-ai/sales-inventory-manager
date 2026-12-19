import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/product_image.dart';
import '../../shared/widgets/status_badge.dart';
import '../inventory/inventory_providers.dart';
import '../sales/checkout_sheet.dart';
import '../sales/sale_rules.dart';
import '../udhaar/udhaar_providers.dart';
import 'dashboard_providers.dart';

/// Admin Home: today's numbers, live activity and small splits.
/// Matches the "Shopify Polaris Ledger" design (mobile hero + wide stat row).
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final dataAsync = ref.watch(dashboardControllerProvider);

    return Scaffold(
      backgroundColor: context.colors.surface,
      body: _body(context, ref, l10n, dataAsync),
    );
  }

  Widget _body(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    AsyncValue<DashboardData> dataAsync,
  ) {
    if (!dataAsync.hasValue) {
      if (dataAsync.hasError) {
        return ErrorState(
          title: l10n.somethingWentWrong,
          message: friendlyError(dataAsync.error!, l10n),
          onRetry: () =>
              ref.read(dashboardControllerProvider.notifier).refresh(),
          retryLabel: l10n.tryAgain,
        );
      }
      return Center(
        child: Semantics(
          label: l10n.loading,
          child: const CircularProgressIndicator(),
        ),
      );
    }

    final data = dataAsync.requireValue;
    final storage = ref.read(productImageStorageProvider);
    final udhaarCount = ref.watch(udhaarCustomersProvider).value?.length ?? 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final compact = width < 600;
        final wideWorkspace = width >= 900;
        final sideBySide = width >= 1000;
        final pad = compact
            ? const EdgeInsets.fromLTRB(12, 12, 12, 32)
            : const EdgeInsets.all(ShopTokens.page);

        final feedCard = _ActivityCard(
          feed: data.feed,
          thumbUrl: (path) => storage.publicUrl(path),
          compact: compact,
          wide: wideWorkspace,
        );
        final splits = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (data.summary.byPayment.any((p) => p.count > 0))
              _SplitCard(
                title: l10n.byPaymentTitle,
                trailing: l10n.todayLabel,
                rows: [
                  for (final p in data.summary.byPayment)
                    if (p.count > 0)
                      _SplitBar(
                        leading: _PaymentIcon(name: p.name),
                        label: p.name,
                        amount: p.total,
                        fraction: data.summary.totalSales <= 0
                            ? 0
                            : p.total / data.summary.totalSales,
                      ),
                ],
              ),
            if (data.summary.byPayment.any((p) => p.count > 0) &&
                data.summary.byEmployee.any((e) => e.count > 0))
              const SizedBox(height: ShopTokens.lg),
            if (data.summary.byEmployee.any((e) => e.count > 0))
              _SplitCard(
                title: l10n.byEmployeeTitle,
                trailing: l10n.salesCount(data.summary.saleCount),
                rows: [
                  for (final e in data.summary.byEmployee)
                    if (e.count > 0)
                      _SplitBar(
                        label: '${e.fullName} · ${l10n.salesCount(e.count)}',
                        amount: e.total,
                        fraction: data.summary.totalSales <= 0
                            ? 0
                            : e.total / data.summary.totalSales,
                      ),
                ],
              ),
          ],
        );

        return RefreshIndicator(
          onRefresh: () =>
              ref.read(dashboardControllerProvider.notifier).refresh(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: pad,
            children: [
              _Header(
                compact: compact,
                wide: wideWorkspace,
                onNewSale: () => showNewSaleDialog(context),
                onAddProduct: () => context.push('/stock/new'),
              ),
              SizedBox(height: compact ? 12 : ShopTokens.lg),
              if (compact)
                _MobileStats(data: data, udhaarCount: udhaarCount)
              else
                _WideStats(
                  data: data,
                  columns: width >= 820 ? 4 : 2,
                  udhaarCount: udhaarCount,
                ),
              SizedBox(height: compact ? 12 : ShopTokens.xl),
              if (sideBySide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 8, child: feedCard),
                    const SizedBox(width: ShopTokens.lg),
                    Expanded(flex: 4, child: splits),
                  ],
                )
              else ...[
                feedCard,
                if (data.summary.byPayment.any((p) => p.count > 0) ||
                    data.summary.byEmployee.any((e) => e.count > 0)) ...[
                  const SizedBox(height: ShopTokens.lg),
                  splits,
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.compact,
    required this.wide,
    required this.onNewSale,
    required this.onAddProduct,
  });

  final bool compact;
  final bool wide;
  final VoidCallback onNewSale;
  final VoidCallback onAddProduct;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final now = DateTime.now();
    final dateText = wide
        ? '${DateFormat('EEEE, d MMM yyyy', 'en_US').format(now)} · ${l10n.shopTimeLabel}'
        : DateFormat('EEE, d MMM', 'en_US').format(now);

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.navHome,
          style: wide
              ? context.texts.headlineLarge
              : context.texts.headlineMedium,
        ),
        const SizedBox(height: 2),
        Text(
          dateText,
          style: wide
              ? context.texts.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                )
              : context.texts.labelSmall,
        ),
      ],
    );

    final newSaleButton = FilledButton.icon(
      onPressed: onNewSale,
      icon: const Icon(Icons.point_of_sale, size: 18),
      label: Text(l10n.newSaleTitle),
      style: compact
          ? FilledButton.styleFrom(
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              textStyle: context.texts.labelMedium,
            )
          : null,
    );
    final addButton = OutlinedButton.icon(
      onPressed: onAddProduct,
      icon: const Icon(Icons.add, size: 18),
      label: Text(l10n.addProduct),
      style: compact
          ? OutlinedButton.styleFrom(
              minimumSize: const Size(44, 44),
              padding: EdgeInsets.zero,
            )
          : null,
    );

    if (compact) {
      return Row(
        children: [
          Expanded(child: titleBlock),
          const SizedBox(width: 8),
          newSaleButton,
          const SizedBox(width: 4),
          IconButton.outlined(
            tooltip: l10n.addProduct,
            onPressed: onAddProduct,
            icon: const Icon(Icons.add, size: 20),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: titleBlock),
        const SizedBox(width: ShopTokens.md),
        addButton,
        const SizedBox(width: ShopTokens.sm),
        newSaleButton,
      ],
    );
  }
}

class _MobileStats extends StatelessWidget {
  const _MobileStats({required this.data, required this.udhaarCount});

  final DashboardData data;
  final int udhaarCount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shop = context.shopColors;
    final s = data.summary;
    final margin = s.totalSales <= 0
        ? '0.0'
        : (s.profit / s.totalSales * 100).toStringAsFixed(1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CardBox(
          padding: const EdgeInsets.all(ShopTokens.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.todaySalesWithCount(s.saleCount),
                      style: context.texts.labelSmall,
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        formatMoney(s.totalSales),
                        style: context.texts.headlineLarge,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: ShopTokens.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${l10n.homeProfit} ($margin%)',
                    style: context.texts.labelSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${s.profit >= 0 ? '+' : ''}${formatMoney(s.profit)}',
                    style: context.texts.titleLarge?.copyWith(
                      color: shop.success,
                      fontFeatures: const [],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: ShopTokens.sm),
        _CardBox(
          padding: const EdgeInsets.all(10),
          onTap: () => context.go('/stock?lowStock=1'),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.lowStock, style: context.texts.labelSmall),
                    const SizedBox(height: 2),
                    Text(
                      l10n.lowItemsCount(s.lowStockCount),
                      style: context.texts.titleLarge?.copyWith(
                        color: shop.warning,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.warning_amber_rounded, size: 20, color: shop.warning),
            ],
          ),
        ),
        const SizedBox(height: ShopTokens.sm),
        _CardBox(
          padding: const EdgeInsets.all(10),
          onTap: () => context.go('/udhaar'),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.udhaarOwed, style: context.texts.labelSmall),
                    const SizedBox(height: 2),
                    Text(
                      formatMoney(s.udhaarOwed),
                      style: context.texts.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.udhaarOwedSubtitle(udhaarCount),
                      style: context.texts.labelSmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.account_balance_wallet_outlined,
                size: 20,
                color: shop.warning,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WideStats extends StatelessWidget {
  const _WideStats({
    required this.data,
    required this.columns,
    required this.udhaarCount,
  });

  final DashboardData data;
  final int columns;
  final int udhaarCount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shop = context.shopColors;
    final s = data.summary;
    final margin = s.totalSales <= 0
        ? '0.0'
        : (s.profit / s.totalSales * 100).toStringAsFixed(1);
    final lastSale = data.feed.isEmpty
        ? l10n.noSalesYet
        : l10n.lastSaleAt(formatShopTime(data.feed.first.createdAt));
    final paymentTypes = s.byPayment.where((p) => p.count > 0).length;

    final cards = [
      _StatCard(
        label: l10n.homeSalesToday,
        value: formatMoney(s.totalSales),
        subtitle: l10n.acrossPaymentTypes(paymentTypes),
        icon: Icons.payments_outlined,
      ),
      _StatCard(
        label: l10n.homeSaleCount,
        value: '${s.saleCount}',
        subtitle: lastSale,
        icon: Icons.shopping_bag_outlined,
      ),
      _StatCard(
        label: l10n.homeProfit,
        value: formatMoney(s.profit),
        subtitle: l10n.marginToday(margin),
        icon: Icons.trending_up,
        valueColor: shop.success,
      ),
      _StatCard(
        label: l10n.homeLowStock,
        value: '${s.lowStockCount}',
        subtitle: l10n.viewStock,
        icon: Icons.warning_amber_rounded,
        valueColor: s.lowStockCount > 0 ? shop.warning : null,
        highlight: s.lowStockCount > 0,
        onTap: () => context.go('/stock?lowStock=1'),
      ),
      _StatCard(
        label: l10n.udhaarOwed,
        value: formatMoney(s.udhaarOwed),
        subtitle: l10n.udhaarOwedSubtitle(udhaarCount),
        icon: Icons.account_balance_wallet_outlined,
        valueColor: s.udhaarOwed > 0 ? shop.warning : null,
        onTap: () => context.go('/udhaar'),
      ),
    ];

    if (columns == 4) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(width: ShopTokens.md),
            Expanded(child: cards[i]),
          ],
        ],
      );
    }
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: ShopTokens.md),
            Expanded(child: cards[1]),
          ],
        ),
        const SizedBox(height: ShopTokens.md),
        Row(
          children: [
            Expanded(child: cards[2]),
            const SizedBox(width: ShopTokens.md),
            Expanded(child: cards[3]),
          ],
        ),
        const SizedBox(height: ShopTokens.md),
        Row(
          children: [
            Expanded(child: cards[4]),
            const SizedBox(width: ShopTokens.md),
            const Expanded(child: SizedBox.shrink()),
          ],
        ),
      ],
    );
  }
}

class _CardBox extends StatelessWidget {
  const _CardBox({
    required this.child,
    this.padding = EdgeInsets.zero,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    this.valueColor,
    this.highlight = false,
    this.onTap,
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color? valueColor;
  final bool highlight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final shop = context.shopColors;
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      color: highlight ? shop.warningContainer : null,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(ShopTokens.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelSmall?.copyWith(
                        color: highlight
                            ? shop.onWarningContainer
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: ShopTokens.sm),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: highlight
                          ? shop.warning.withValues(alpha: 0.14)
                          : colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(
                        ShopTokens.radiusControl,
                      ),
                    ),
                    child: Icon(
                      icon,
                      size: 18,
                      color: highlight
                          ? shop.onWarningContainer
                          : colors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: ShopTokens.sm),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: context.texts.headlineLarge?.copyWith(
                    color: highlight
                        ? shop.onWarningContainer
                        : (valueColor ?? colors.onSurface),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.texts.labelSmall?.copyWith(
                  color: highlight
                      ? shop.onWarningContainer
                      : colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.feed,
    required this.thumbUrl,
    required this.compact,
    required this.wide,
  });

  final List<ActivityEntry> feed;
  final String? Function(String?) thumbUrl;
  final bool compact;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              compact ? 12 : ShopTokens.xl,
              compact ? 10 : ShopTokens.lg,
              compact ? 12 : ShopTokens.xl,
              compact ? 10 : ShopTokens.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.liveActivity,
                    style: wide
                        ? context.texts.titleLarge
                        : context.texts.titleMedium,
                  ),
                ),
                InkWell(
                  onTap: () => context.go('/sales'),
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Text(
                      l10n.viewAllSales,
                      style: context.texts.labelMedium?.copyWith(
                        color: colors.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (feed.isEmpty)
            Padding(
              padding: const EdgeInsets.all(ShopTokens.xl),
              child: Text(
                l10n.noActivityYet,
                style: context.texts.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else
            for (var i = 0; i < feed.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              _FeedRow(
                entry: feed[i],
                thumbUrl: thumbUrl(feed[i].lines.firstOrNull?.thumbPath),
                compact: compact,
                wide: wide,
              ),
            ],
        ],
      ),
    );
  }
}

class _FeedRow extends StatelessWidget {
  const _FeedRow({
    required this.entry,
    required this.thumbUrl,
    required this.compact,
    required this.wide,
  });

  final ActivityEntry entry;
  final String? thumbUrl;
  final bool compact;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;

    final names = entry.lines.map((l) {
      final qty = l.qty > 1 ? ' (×${l.qty})' : '';
      return '${l.productName}$qty';
    }).toList();
    final title = names.isEmpty
        ? l10n.saleLabel
        : names.take(2).join(' + ') +
              (names.length > 2 ? ' +${names.length - 2}' : '');

    final customer = saleCustomerName(
      customerName: entry.customerName,
      unknownLabel: l10n.unknownCustomerLabel,
    );
    final meta = compact
        ? [
            if (entry.paymentMethodName.isNotEmpty) entry.paymentMethodName,
            customer,
            if (entry.employeeName.isNotEmpty) entry.employeeName,
            formatShopTime(entry.createdAt),
          ].join(' · ')
        : [
            if (entry.paymentMethodName.isNotEmpty) entry.paymentMethodName,
            customer,
            l10n.itemsCount(entry.itemCount),
            if (entry.employeeName.isNotEmpty) entry.employeeName,
            formatShopTime(entry.createdAt),
          ].join(' · ');

    final thumbSize = compact ? 40.0 : 56.0;

    return InkWell(
      onTap: () => context.push('/sales/${entry.id}'),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : ShopTokens.xl,
          vertical: compact ? 10 : ShopTokens.lg,
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(
                compact ? ShopTokens.radiusControl : ShopTokens.radiusControl,
              ),
              child: Container(
                width: thumbSize,
                height: thumbSize,
                decoration: BoxDecoration(
                  border: Border.all(color: colors.outlineVariant),
                  borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
                ),
                child: ProductImage(url: thumbUrl, iconSize: compact ? 18 : 22),
              ),
            ),
            SizedBox(width: compact ? 10 : ShopTokens.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.titleMedium?.copyWith(
                      decoration: entry.voided
                          ? TextDecoration.lineThrough
                          : null,
                      color: entry.voided
                          ? colors.onSurfaceVariant
                          : colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: ShopTokens.sm,
                    runSpacing: ShopTokens.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (entry.soldBelowPrice)
                        StatusBadge(
                          label: l10n.soldBelowPrice,
                          tone: StatusTone.warning,
                        ),
                      if (entry.voided)
                        StatusBadge(
                          label: l10n.moveSaleVoid,
                          tone: StatusTone.danger,
                        ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _PaymentIcon(
                            name: entry.paymentMethodName,
                            size: compact ? 14 : 16,
                            bare: true,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            meta,
                            style: context.texts.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(width: compact ? 4 : ShopTokens.md),
            Text(
              formatMoney(entry.total),
              style: ShopTheme.mono(
                context,
                size: compact ? 13 : 15,
                weight: FontWeight.w500,
                color: entry.voided ? colors.onSurfaceVariant : null,
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: compact ? 18 : 20,
              color: colors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

/// Below price label is localized in ARB `soldBelowPrice`, kept inline here
/// via the shared status badge text passed from callers when needed.
class _PaymentIcon extends StatelessWidget {
  const _PaymentIcon({required this.name, this.size = 20, this.bare = false});

  final String name;
  final double size;
  final bool bare;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final lower = name.toLowerCase();
    final IconData icon;
    if (lower.contains('cash')) {
      icon = Icons.payments_outlined;
    } else if (lower.contains('bank')) {
      icon = Icons.account_balance;
    } else if (lower.contains('wallet') || lower.contains('udhaar')) {
      icon = Icons.account_balance_wallet_outlined;
    } else {
      icon = Icons.phone_android;
    }
    if (bare) {
      return Icon(icon, size: size, color: colors.primary);
    }
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Icon(icon, size: 13, color: colors.primary),
    );
  }
}

class _SplitCard extends StatelessWidget {
  const _SplitCard({
    required this.title,
    required this.trailing,
    required this.rows,
  });

  final String title;
  final String trailing;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(ShopTokens.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(title, style: context.texts.titleMedium)),
                const SizedBox(width: ShopTokens.sm),
                Text(
                  trailing,
                  style: context.texts.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: ShopTokens.sm),
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const SizedBox(height: ShopTokens.sm),
              rows[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _SplitBar extends StatelessWidget {
  const _SplitBar({
    required this.label,
    required this.amount,
    required this.fraction,
    this.leading,
  });

  final String label;
  final double amount;
  final double fraction;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final pct = fraction.isFinite ? fraction.clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 8)],
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.texts.labelMedium,
              ),
            ),
            const SizedBox(width: ShopTokens.sm),
            Text(
              formatMoney(amount),
              style: ShopTheme.mono(context, size: 13, weight: FontWeight.w500),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(ShopTokens.radiusPill),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 4,
            backgroundColor: colors.surfaceContainerHigh,
            valueColor: AlwaysStoppedAnimation(colors.primary),
          ),
        ),
      ],
    );
  }
}
