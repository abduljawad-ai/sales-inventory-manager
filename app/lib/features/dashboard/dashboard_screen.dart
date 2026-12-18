import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import 'dashboard_providers.dart';

/// Admin Home: today's tiles, live activity feed and small splits (plan §13).
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final dataAsync = ref.watch(dashboardControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navHome),
        automaticallyImplyLeading: false,
      ),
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
    final summary = data.summary;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final columns = screenWidth >= 1100 ? 4 : 2;

    return RefreshIndicator(
      onRefresh: () => ref.read(dashboardControllerProvider.notifier).refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(ShopTokens.page),
        children: [
          GridView.count(
            crossAxisCount: columns,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: ShopTokens.md,
            crossAxisSpacing: ShopTokens.md,
            childAspectRatio: columns == 4 ? 2.0 : 1.65,
            children: [
              _Tile(
                label: l10n.homeSalesToday,
                value: formatMoney(summary.totalSales),
                icon: Icons.payments_outlined,
              ),
              _Tile(
                label: l10n.homeSaleCount,
                value: '${summary.saleCount}',
                icon: Icons.receipt_long_outlined,
              ),
              _Tile(
                label: l10n.homeProfit,
                value: formatMoney(summary.profit),
                icon: Icons.trending_up,
              ),
              _Tile(
                label: l10n.homeLowStock,
                value: '${summary.lowStockCount}',
                icon: Icons.warning_amber_outlined,
                highlight: summary.lowStockCount > 0,
                onTap: () => context.go('/stock?lowStock=1'),
              ),
            ],
          ),
          const SizedBox(height: ShopTokens.section),
          Text(l10n.liveActivity, style: context.texts.titleLarge),
          const SizedBox(height: ShopTokens.md),
          if (data.feed.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(ShopTokens.xl),
                child: Text(
                  l10n.noActivityYet,
                  style: context.texts.bodyMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < data.feed.length; i++) ...[
                    if (i > 0) const Divider(),
                    _FeedEntry(entry: data.feed[i]),
                  ],
                ],
              ),
            ),
          if (summary.byPayment.any((p) => p.count > 0)) ...[
            const SizedBox(height: ShopTokens.section),
            Text(l10n.byPaymentTitle, style: context.texts.titleLarge),
            const SizedBox(height: ShopTokens.md),
            _SplitCard(
              rows: [
                for (final p in summary.byPayment)
                  if (p.count > 0)
                    _SplitRow(
                      title: p.name,
                      subtitle: l10n.salesCount(p.count),
                      amount: p.total,
                    ),
              ],
            ),
          ],
          if (summary.byEmployee.any((e) => e.count > 0)) ...[
            const SizedBox(height: ShopTokens.section),
            Text(l10n.byEmployeeTitle, style: context.texts.titleLarge),
            const SizedBox(height: ShopTokens.md),
            _SplitCard(
              rows: [
                for (final e in summary.byEmployee)
                  if (e.count > 0)
                    _SplitRow(
                      title: e.fullName,
                      subtitle: l10n.salesCount(e.count),
                      amount: e.total,
                    ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.value,
    required this.icon,
    this.highlight = false,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool highlight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final shop = context.shopColors;
    final card = Card(
      color: highlight ? shop.warningContainer : null,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(ShopTokens.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: highlight ? shop.onWarningContainer : colors.primary,
                  ),
                  const SizedBox(width: ShopTokens.sm),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelMedium?.copyWith(
                        color: highlight
                            ? shop.onWarningContainer
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: ShopTheme.mono(
                    context,
                    size: 22,
                    weight: FontWeight.w700,
                    color: highlight ? shop.onWarningContainer : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return card;
  }
}

class _FeedEntry extends StatelessWidget {
  const _FeedEntry({required this.entry});

  final ActivityEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final shop = context.shopColors;
    final parts = [
      entry.employeeName,
      l10n.itemsCount(entry.itemCount),
      formatMoney(entry.total),
      entry.paymentMethodName,
      formatShopTime(entry.createdAt),
    ].where((s) => s.isNotEmpty).join(' · ');

    return InkWell(
      onTap: () => context.push('/sales/${entry.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: ShopTokens.lg,
          vertical: ShopTokens.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                Icons.receipt_outlined,
                size: 20,
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: ShopTokens.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    parts,
                    style: context.texts.bodyMedium?.copyWith(
                      color: entry.voided ? colors.onSurfaceVariant : null,
                      decoration: entry.voided
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  if (entry.soldBelowPrice || entry.voided) ...[
                    const SizedBox(height: ShopTokens.sm),
                    Wrap(
                      spacing: ShopTokens.sm,
                      runSpacing: ShopTokens.xs,
                      children: [
                        if (entry.soldBelowPrice)
                          _Chip(
                            label: l10n.soldBelowPrice,
                            background: shop.warningContainer,
                            foreground: shop.onWarningContainer,
                          ),
                        if (entry.voided)
                          _Chip(
                            label: l10n.moveSaleVoid,
                            background: colors.errorContainer,
                            foreground: colors.onErrorContainer,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(ShopTokens.radiusPill),
      ),
      child: Text(
        label,
        style: context.texts.labelSmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SplitCard extends StatelessWidget {
  const _SplitCard({required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(),
            rows[i],
          ],
        ],
      ),
    );
  }
}

class _SplitRow extends StatelessWidget {
  const _SplitRow({
    required this.title,
    required this.subtitle,
    required this.amount,
  });

  final String title;
  final String subtitle;
  final double amount;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ShopTokens.lg,
        vertical: ShopTokens.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.texts.titleSmall),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: context.texts.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: ShopTokens.md),
          Text(
            formatMoney(amount),
            style: ShopTheme.mono(context, size: 15, weight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
