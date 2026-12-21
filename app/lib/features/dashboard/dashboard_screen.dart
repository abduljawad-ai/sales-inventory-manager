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
import '../../shared/widgets/v2_ui.dart';
import '../inventory/image_uploader.dart';
import '../inventory/inventory_providers.dart';
import '../sales/checkout_sheet.dart';
import '../udhaar/udhaar_providers.dart';
import 'dashboard_providers.dart';

/// Admin Home (uiv2 Dashboard): KPI row, live sales table, udhar due soon,
/// low stock and employee leaderboard. All numbers come from live providers.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isWide = context.isWide;
    final dashboard = ref.watch(dashboardControllerProvider);
    final udhaarAsync = ref.watch(udhaarCustomersProvider);
    final stockAsync = ref.watch(stockControllerProvider);
    final storage = ref.watch(productImageStorageProvider);

    final today = shopToday();
    final dateLong = DateFormat('EEEE, d MMMM yyyy', 'en_US').format(today);
    final dateShort = DateFormat('EEE, MMM d, yyyy', 'en_US').format(today);

    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          ref.read(dashboardControllerProvider.notifier).refresh(),
          ref.read(stockControllerProvider.notifier).refresh(),
          ref.read(udhaarCustomersProvider.notifier).refresh(),
        ]);
      },
      child: dashboard.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline,
          title: l10n.somethingWentWrong,
          message: friendlyError(error, l10n),
          action: V2Button(
            label: l10n.tryAgain,
            variant: V2ButtonVariant.primary,
            onPressed: () {
              ref.invalidate(dashboardControllerProvider);
              ref.invalidate(udhaarCustomersProvider);
              ref.invalidate(stockControllerProvider);
            },
          ),
        ),
        data: (data) {
          final summary = data.summary;
          final feed = data.feed.where((e) => !e.voided).toList();
          final customers = udhaarAsync.value ?? const <UdhaarCustomer>[];
          final products = stockAsync.value ?? const <Product>[];
          final lowProducts = products.where((p) => p.isLowStock).toList()
            ..sort((a, b) => a.qty.compareTo(b.qty));
          final dueSoon = customers.where((c) => c.balance > 0.005).toList()
            ..sort((a, b) {
              final ad = a.effectiveDueDate;
              final bd = b.effectiveDueDate;
              if (ad == null && bd == null) return 0;
              if (ad == null) return 1;
              if (bd == null) return -1;
              return ad.compareTo(bd);
            });

          final kpis = [
            V2KpiCard(
              title: l10n.homeSalesToday,
              value: formatMoney(summary.totalSales),
              brand: true,
              compact: !isWide,
              icon: Icons.bar_chart,
              subtitle: l10n.salesCount(summary.saleCount),
            ),
            V2KpiCard(
              title: l10n.todayNetProfit,
              value: formatMoney(summary.profit),
              compact: !isWide,
              icon: Icons.trending_up,
              tone: V2Tone.success,
              subtitle: summary.totalSales > 0
                  ? l10n.marginToday(
                      ((summary.profit / summary.totalSales) * 100)
                          .toStringAsFixed(1),
                    )
                  : l10n.noSalesYet,
            ),
            V2KpiCard(
              title: l10n.udharOutstanding,
              value: formatMoney(summary.udhaarOwed),
              compact: !isWide,
              icon: Icons.account_balance_wallet_outlined,
              tone: V2Tone.warning,
              subtitle: l10n.udhaarOwedSubtitle(customers.length),
              onTap: () => context.go('/udhaar'),
            ),
            V2KpiCard(
              title: l10n.lowStock,
              value: l10n.lowItemsCount(summary.lowStockCount),
              compact: !isWide,
              icon: Icons.error_outline,
              tone: V2Tone.danger,
              subtitle: l10n.lowStockSummary(summary.lowStockCount),
              onTap: () => context.push('/stock?lowStock=1'),
            ),
          ];

          final header = V2PageHeader(
            title: l10n.brandDashboardTitle,
            subtitle: isWide ? dateLong : dateShort,
            actions: [
              V2Chip(
                label: l10n.liveLabel,
                outlined: true,
                leading: const V2LiveDot(),
              ),
              V2Button(
                label: l10n.addStockButton,
                icon: Icons.add,
                small: !isWide,
                onPressed: () => context.push('/stock/new'),
              ),
              V2Button(
                label: l10n.newSaleButton,
                icon: Icons.shopping_cart_outlined,
                variant: V2ButtonVariant.primary,
                small: !isWide,
                onPressed: () => showNewSaleDialog(context),
              ),
            ],
          );

          if (!isWide) {
            return ListView(
              padding: const EdgeInsets.all(12),
              children: [
                header,
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 8.0;
                    final w = (constraints.maxWidth - spacing) / 2;
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: [
                        for (final k in kpis) SizedBox(width: w, child: k),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 10),
                _LiveSalesCard(entries: feed, storage: storage, compact: true),
                const SizedBox(height: 10),
                _DueSoonCard(customers: dueSoon, compact: true),
                const SizedBox(height: 10),
                _LowStockCard(products: lowProducts, compact: true),
                const SizedBox(height: 10),
                _LeaderboardCard(employees: summary.byEmployee),
              ],
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              header,
              const SizedBox(height: 16),
              V2KpiGrid(desktopColumns: 4, firstFlex: 1, children: kpis),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 8,
                    child: _LiveSalesCard(
                      entries: feed,
                      storage: storage,
                      compact: false,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 4,
                    child: Column(
                      children: [
                        _DueSoonCard(customers: dueSoon, compact: false),
                        const SizedBox(height: 16),
                        _LowStockCard(products: lowProducts, compact: false),
                        const SizedBox(height: 16),
                        _LeaderboardCard(employees: summary.byEmployee),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LiveSalesCard extends StatelessWidget {
  const _LiveSalesCard({
    required this.entries,
    required this.storage,
    required this.compact,
  });

  final List<ActivityEntry> entries;
  final ProductImageStorage storage;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final visible = entries.take(compact ? 4 : 6).toList();

    final header = Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, compact ? 8 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.liveSalesTitle,
                  style: compact
                      ? context.texts.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        )
                      : context.texts.headlineMedium,
                ),
                if (!compact)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      l10n.liveSalesSubtitle,
                      style: context.texts.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          V2Link(label: l10n.viewAllLabel, onTap: () => context.go('/sales')),
        ],
      ),
    );

    if (visible.isEmpty) {
      return V2Card(
        padding: EdgeInsets.zero,
        clip: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              child: Text(
                l10n.noActivityYet,
                style: context.texts.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (compact) {
      return V2Card(
        padding: EdgeInsets.zero,
        clip: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            for (final e in visible) ...[
              Divider(height: 1, color: colors.outlineVariant),
              InkWell(
                onTap: () => context.push('/sales/${e.id}'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      V2Thumb(
                        url: storage.publicUrl(
                          e.lines.isNotEmpty ? e.lines.first.thumbPath : null,
                        ),
                        size: 32,
                        icon: e.lines.isNotEmpty && e.lines.first.isUnit
                            ? Icons.smartphone
                            : Icons.build_outlined,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              e.lines.isEmpty
                                  ? l10n.saleLabel
                                  : _itemTitle(e.lines),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.texts.labelLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              e.employeeName.trim().isEmpty
                                  ? l10n.employeeLabel
                                  : e.employeeName.trim(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.texts.labelMedium?.copyWith(
                                fontSize: 11,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            formatMoney(e.total),
                            style: context.texts.labelLarge?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            e.paymentMethodName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.texts.labelMedium?.copyWith(
                              fontSize: 11,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (entries.length > visible.length)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: V2Link(
                  label: l10n.viewAllWithCount(entries.length),
                  onTap: () => context.go('/sales'),
                ),
              ),
          ],
        ),
      );
    }

    return V2Card(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          V2TableScroll(
            minWidth: 560,
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    border: Border.symmetric(
                      horizontal: BorderSide(color: colors.outlineVariant),
                    ),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 8),
                      V2Th(l10n.colEmployee, width: 110),
                      V2Th(l10n.colItem),
                      V2Th(l10n.colSold, width: 96, align: TextAlign.right),
                      V2Th(l10n.colPayment, width: 100),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),
                for (final e in visible) ...[
                  Divider(height: 1, color: colors.outlineVariant),
                  InkWell(
                    onTap: () => context.push('/sales/${e.id}'),
                    hoverColor: colors.surfaceContainerLow,
                    child: Row(
                      children: [
                        const SizedBox(width: 8),
                        V2Td(
                          V2CellText(
                            e.employeeName.trim().isEmpty
                                ? l10n.employeeLabel
                                : e.employeeName,
                            maxLines: 1,
                          ),
                          width: 110,
                        ),
                        V2Td(
                          Row(
                            children: [
                              V2Thumb(
                                url: storage.publicUrl(
                                  e.lines.isNotEmpty
                                      ? e.lines.first.thumbPath
                                      : null,
                                ),
                                size: 32,
                                icon: e.lines.isNotEmpty && e.lines.first.isUnit
                                    ? Icons.smartphone
                                    : Icons.build_outlined,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      e.lines.isEmpty
                                          ? l10n.saleLabel
                                          : _itemTitle(e.lines),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.texts.labelLarge,
                                    ),
                                    Text(
                                      e.customerName?.trim().isNotEmpty == true
                                          ? e.customerName!.trim()
                                          : l10n.itemsCount(e.itemCount),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.texts.labelMedium
                                          ?.copyWith(
                                            fontSize: 11,
                                            color: colors.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        V2Td(
                          V2CellText(
                            formatMoney(e.total),
                            align: TextAlign.right,
                            bold: true,
                          ),
                          width: 96,
                          align: TextAlign.right,
                        ),
                        V2Td(
                          Align(
                            alignment: Alignment.centerLeft,
                            child: V2PayBadge(name: e.paymentMethodName),
                          ),
                          width: 100,
                        ),
                        const SizedBox(width: 8),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (entries.length > visible.length)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: V2Link(
                  label: l10n.viewAllWithCount(entries.length),
                  onTap: () => context.go('/sales'),
                ),
              ),
            ),
        ],
      ),
    );
  }

  static String _itemTitle(List<SaleLine> lines) {
    final first = lines.first;
    if (lines.length == 1) return first.productName;
    final more = lines.length - 1;
    final qty = lines.fold<int>(0, (s, l) => s + l.qty);
    return '${first.productName} +$more · $qty';
  }
}

class _DueSoonCard extends StatelessWidget {
  const _DueSoonCard({required this.customers, required this.compact});

  final List<UdhaarCustomer> customers;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final today = shopToday();
    final soon = customers
        .where((c) {
          final due = c.effectiveDueDate;
          if (due == null) return false;
          return daysBetweenDateOnly(due, today) <= 7;
        })
        .take(compact ? 3 : 4)
        .toList();

    return V2Card(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              compact ? 10 : 16,
              16,
              compact ? 6 : 10,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.udharDueSoon,
                    style: compact
                        ? context.texts.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          )
                        : context.texts.headlineMedium,
                  ),
                ),
                V2Link(
                  label: l10n.viewAllWithCount(customers.length),
                  onTap: () => context.go('/udhaar'),
                ),
              ],
            ),
          ),
          if (soon.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                l10n.noUdharDue,
                style: context.texts.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else
            for (final c in soon) ...[
              Divider(height: 1, color: colors.outlineVariant),
              InkWell(
                onTap: () => context.push('/udhaar/${c.id}'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.name.trim().isEmpty
                                  ? l10n.customerUnknown
                                  : c.name.trim(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.texts.labelLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _dueText(l10n, c.effectiveDueDate, today),
                              style: context.texts.labelMedium?.copyWith(
                                fontSize: 11,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            formatMoney(c.balance),
                            style: context.texts.labelLarge?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(height: 2),
                          V2Button(
                            label: l10n.collectButton,
                            small: true,
                            onPressed: () => context.push('/udhaar/${c.id}'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
        ],
      ),
    );
  }

  static String _dueText(AppLocalizations l10n, DateTime? due, DateTime today) {
    if (due == null) return l10n.noDueDateLabel;
    final diff = daysBetweenDateOnly(due, today);
    if (diff < 0) return l10n.daysOverdueLabel(-diff);
    if (diff == 0) return l10n.dueTodayShort;
    if (diff == 1) return l10n.dueTomorrowLabel;
    if (diff <= 7) return l10n.dueInDaysLabel(diff);
    return formatDateOnly(due);
  }
}

class _LowStockCard extends StatelessWidget {
  const _LowStockCard({required this.products, required this.compact});

  final List<Product> products;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final storage = ProviderScope.containerOf(
      context,
    ).read(productImageStorageProvider);
    final visible = products.take(compact ? 3 : 4).toList();

    return V2Card(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              compact ? 10 : 16,
              16,
              compact ? 6 : 10,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.lowStock,
                    style: compact
                        ? context.texts.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          )
                        : context.texts.headlineMedium,
                  ),
                ),
                V2Link(
                  label: l10n.viewAllWithCount(products.length),
                  onTap: () => context.push('/stock?lowStock=1'),
                ),
              ],
            ),
          ),
          if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                l10n.noLowStock,
                style: context.texts.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else
            for (final p in visible) ...[
              Divider(height: 1, color: colors.outlineVariant),
              InkWell(
                onTap: () => context.push('/stock/product/${p.id}'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      V2Thumb(
                        url: storage.publicUrl(p.thumbPath),
                        size: 32,
                        icon: p.isUnit
                            ? Icons.smartphone
                            : Icons.build_outlined,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.texts.labelLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              p.isOutOfStock
                                  ? l10n.outOfStock
                                  : l10n.leftCount(p.qty),
                              style: context.texts.labelMedium?.copyWith(
                                fontSize: 11,
                                color: p.isOutOfStock
                                    ? colors.error
                                    : colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      V2Button(
                        label: l10n.lowStockRestock,
                        small: true,
                        onPressed: () => context.push('/stock/product/${p.id}'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
        ],
      ),
    );
  }
}

class _LeaderboardCard extends StatelessWidget {
  const _LeaderboardCard({required this.employees});

  final List<EmployeeSplit> employees;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final sorted = [...employees]..sort((a, b) => b.total.compareTo(a.total));
    final max = sorted.isEmpty
        ? 0.0
        : sorted.first.total.clamp(1, double.infinity).toDouble();

    return V2Card(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.employeeLeaderboard, style: context.texts.headlineMedium),
          const SizedBox(height: 12),
          if (sorted.isEmpty)
            Text(
              l10n.noSalesTodayShort,
              style: context.texts.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            )
          else
            for (var i = 0; i < sorted.length && i < 5; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              Row(
                children: [
                  V2Avatar(name: sorted[i].fullName, size: 28, primary: i == 0),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                sorted[i].fullName.trim().isEmpty
                                    ? l10n.employeeLabel
                                    : sorted[i].fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.texts.labelLarge,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              formatMoney(sorted[i].total),
                              style: context.texts.labelMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        V2ProgressBar(value: sorted[i].total / max),
                      ],
                    ),
                  ),
                ],
              ),
            ],
        ],
      ),
    );
  }
}
