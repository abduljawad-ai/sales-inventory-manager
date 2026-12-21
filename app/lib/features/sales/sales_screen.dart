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
import '../../shared/widgets/filter_pill.dart';
import '../../shared/widgets/v2_ui.dart';
import '../inventory/inventory_providers.dart';
import 'admin_sales_providers.dart';
import 'my_sales_screen.dart';
import 'offline_sale_queue.dart';

/// Admin Sales activity (uiv2): KPI tiles, date tabs, payment/staff filters
/// and the sales ledger table. Costs and profits are admin-only.
class SalesScreen extends ConsumerWidget {
  const SalesScreen({super.key});

  String _invoiceNo(String id) =>
      '#${id.length >= 8 ? id.substring(0, 8).toUpperCase() : id.toUpperCase()}';

  double _saleProfit(SaleSummary sale) =>
      sale.lines.fold<double>(0, (sum, l) => sum + (l.profit ?? 0));

  double _saleCost(SaleSummary sale) =>
      sale.lines.fold<double>(0, (sum, l) => sum + ((l.unitCost ?? 0) * l.qty));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isWide = context.isWide;
    final filter = ref.watch(adminSalesFilterProvider);
    final filterNotifier = ref.read(adminSalesFilterProvider.notifier);
    final salesAsync = ref.watch(adminSalesControllerProvider);
    final staff = ref.watch(salesStaffProvider).value ?? const <AppProfile>[];
    final methods =
        ref.watch(allPaymentMethodsProvider).value ?? const <PaymentMethod>[];
    final storage = ref.watch(productImageStorageProvider);
    final pendingSales = [
      ...(ref.watch(offlineOutboxProvider).value?.sales ??
          const <QueuedSale>[]),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    if (!salesAsync.hasValue) {
      if (salesAsync.hasError) {
        return ErrorState(
          title: l10n.somethingWentWrong,
          message: friendlyError(salesAsync.error!, l10n),
          onRetry: () =>
              ref.read(adminSalesControllerProvider.notifier).refresh(),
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

    final sales = salesAsync.requireValue;
    final active = sales.where((s) => !s.voided).toList();
    final gross = active.fold<double>(0, (sum, s) => sum + s.total);
    final profit = active.fold<double>(0, (sum, s) => sum + _saleProfit(s));
    final units = active.fold<int>(0, (sum, s) => sum + s.itemCount);
    final creditSales = active.where((s) => s.onCredit).toList();
    final creditTotal = creditSales.fold<double>(0, (sum, s) => sum + s.total);
    final margin = gross > 0 ? (profit / gross * 100).round() : 0;

    final dateTabs = V2SegmentedTabs<SalesDateRange>(
      items: [
        SalesDateRange.today,
        SalesDateRange.week,
        SalesDateRange.month,
        SalesDateRange.all,
      ],
      selected: filter.dateRange,
      onSelected: filterNotifier.setDateRange,
      itemLabel: (value) => switch (value) {
        SalesDateRange.today => l10n.rangeToday,
        SalesDateRange.week => l10n.range7Days,
        SalesDateRange.month => l10n.range30Days,
        SalesDateRange.all => l10n.rangeAll,
      },
    );

    final newSaleButton = V2Button(
      label: l10n.newSaleButton,
      icon: Icons.shopping_cart_outlined,
      variant: V2ButtonVariant.primary,
      small: !isWide,
      onPressed: () => context.push('/sales/new'),
    );

    final dateLong = DateFormat(
      'EEEE, d MMMM yyyy',
      'en_US',
    ).format(toShopTime(DateTime.now()));

    final header = V2PageHeader(
      title: l10n.navSalesActivity,
      subtitle: l10n.salesActivitySubtitle(dateLong),
      actions: isWide ? [dateTabs, newSaleButton] : [newSaleButton],
    );

    final kpis = <Widget>[
      V2KpiCard(
        title: l10n.grossSales,
        value: formatMoney(gross),
        brand: true,
        compact: !isWide,
        icon: Icons.bar_chart,
        footer: Text(l10n.ordersCountFooter(active.length)),
      ),
      V2KpiCard(
        title: l10n.netProfitLabel,
        value: formatMoney(profit),
        compact: !isWide,
        icon: Icons.trending_up,
        tone: V2Tone.success,
        footer: Text(l10n.netMarginFooter(margin)),
      ),
      V2KpiCard(
        title: l10n.totalOrders,
        value: '${active.length}',
        compact: !isWide,
        icon: Icons.receipt_long_outlined,
        tone: V2Tone.primary,
        footer: Text(l10n.itemsSoldUnits(units)),
      ),
      V2KpiCard(
        title: l10n.udharBilled,
        value: formatMoney(creditTotal),
        compact: !isWide,
        icon: Icons.schedule_outlined,
        tone: V2Tone.warning,
        footer: Text(l10n.creditSalesCount(creditSales.length)),
      ),
    ];

    String staffLabel(String? id) {
      if (id == null) return l10n.salesAllStaff;
      for (final s in staff) {
        if (s.id == id) return s.fullName;
      }
      return l10n.salesAllStaff;
    }

    final staffMenu = PopupMenuButton<String?>(
      tooltip: l10n.colEmployee,
      position: PopupMenuPosition.under,
      color: colors.surfaceContainerLowest,
      onSelected: filterNotifier.setEmployee,
      itemBuilder: (context) => [
        PopupMenuItem<String?>(
          value: null,
          height: 36,
          child: Text(l10n.salesAllStaff, style: context.texts.bodySmall),
        ),
        for (final s in staff)
          PopupMenuItem<String?>(
            value: s.id,
            height: 36,
            child: Text(s.fullName, style: context.texts.bodySmall),
          ),
      ],
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              staffLabel(filter.employeeId),
              style: context.texts.labelMedium?.copyWith(
                color: colors.onSurface,
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.expand_more, size: 16, color: colors.onSurfaceVariant),
          ],
        ),
      ),
    );

    final paymentPills = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          FilterPill(
            label: l10n.salesAllPayments,
            compact: true,
            selected: filter.paymentMethodId == null,
            onTap: () => filterNotifier.setPaymentMethod(null),
          ),
          for (final m in methods) ...[
            const SizedBox(width: 6),
            FilterPill(
              label: m.name,
              compact: true,
              selected: filter.paymentMethodId == m.id,
              onTap: () => filterNotifier.setPaymentMethod(m.id),
            ),
          ],
        ],
      ),
    );

    final ledgerToolbar = Padding(
      padding: EdgeInsets.fromLTRB(isWide ? 16 : 12, 12, isWide ? 16 : 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.salesLedgerTitle,
                  style: context.texts.titleMedium,
                ),
              ),
              staffMenu,
            ],
          ),
          const SizedBox(height: 8),
          paymentPills,
        ],
      ),
    );

    final ledgerCard = V2Card(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ledgerToolbar,
          Divider(height: 1, color: colors.outlineVariant),
          if (pendingSales.isNotEmpty) ...[
            Container(
              width: double.infinity,
              color: colors.surfaceContainerLow,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                l10n.offlinePendingSales,
                style: context.texts.labelLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            for (final q in pendingSales) ...[
              QueuedSaleRow(
                sale: q,
                compact: !isWide,
                onTap: () => showQueuedSaleSheet(context, q.clientRef),
              ),
              Divider(height: 1, color: colors.outlineVariant),
            ],
          ],
          if (sales.isEmpty && pendingSales.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                filter.dateRange == SalesDateRange.today &&
                        filter.employeeId == null &&
                        filter.paymentMethodId == null
                    ? l10n.salesEmpty
                    : l10n.salesNoMatches,
                textAlign: TextAlign.center,
                style: context.texts.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else if (sales.isEmpty)
            const SizedBox.shrink()
          else if (isWide)
            V2TableScroll(
              minWidth: 880,
              child: Column(
                children: [
                  Container(
                    color: colors.surfaceContainerLow,
                    child: Row(
                      children: [
                        V2Th(l10n.colInvoice, width: 92),
                        V2Th(l10n.colTime, width: 78),
                        V2Th(l10n.colEmployee, width: 108),
                        V2Th(l10n.colItem),
                        V2Th(l10n.colCost, width: 92, align: TextAlign.right),
                        V2Th(l10n.colSold, width: 100, align: TextAlign.right),
                        V2Th(
                          l10n.colProfit,
                          width: 100,
                          align: TextAlign.right,
                        ),
                        V2Th(l10n.colPayment, width: 110),
                      ],
                    ),
                  ),
                  for (final sale in sales) ...[
                    Divider(height: 1, color: colors.outlineVariant),
                    _SaleLedgerRow(
                      sale: sale,
                      invoiceNo: _invoiceNo(sale.id),
                      thumbUrl: storage.publicUrl(
                        sale.lines.firstOrNull?.thumbPath,
                      ),
                      cost: _saleCost(sale),
                      profit: _saleProfit(sale),
                      onTap: () => context.push('/sales/${sale.id}'),
                    ),
                  ],
                ],
              ),
            )
          else
            for (var i = 0; i < sales.length; i++) ...[
              if (i > 0) Divider(height: 1, color: colors.outlineVariant),
              _SaleLedgerMobileRow(
                sale: sales[i],
                invoiceNo: _invoiceNo(sales[i].id),
                thumbUrl: storage.publicUrl(
                  sales[i].lines.firstOrNull?.thumbPath,
                ),
                profit: _saleProfit(sales[i]),
                onTap: () => context.push('/sales/${sales[i].id}'),
              ),
            ],
        ],
      ),
    );

    return RefreshIndicator(
      onRefresh: () =>
          ref.read(adminSalesControllerProvider.notifier).refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          isWide ? 16 : 12,
          isWide ? 16 : 12,
          isWide ? 16 : 12,
          isWide ? 16 : 24,
        ),
        children: [
          header,
          if (!isWide) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: dateTabs,
                  ),
                ),
              ],
            ),
          ],
          SizedBox(height: isWide ? 16 : 10),
          V2KpiGrid(desktopColumns: 4, firstFlex: 1, children: kpis),
          SizedBox(height: isWide ? 16 : 10),
          ledgerCard,
        ],
      ),
    );
  }
}

class _SaleLedgerRow extends StatelessWidget {
  const _SaleLedgerRow({
    required this.sale,
    required this.invoiceNo,
    required this.thumbUrl,
    required this.cost,
    required this.profit,
    required this.onTap,
  });

  final SaleSummary sale;
  final String invoiceNo;
  final String? thumbUrl;
  final double cost;
  final double profit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final shop = context.shopColors;
    final first = sale.lines.firstOrNull;
    final itemTitle = first == null
        ? l10n.saleLabel
        : (sale.lines.length > 1
              ? '${first.productName} +${sale.lines.length - 1}'
              : first.productName);
    final hasCost = sale.lines.any((l) => l.unitCost != null);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        hoverColor: colors.surfaceContainerLow,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              V2Td(
                Text(
                  invoiceNo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ShopTheme.mono(
                    context,
                    size: 11,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                width: 92,
              ),
              V2Td(
                V2CellText(
                  formatShopTime(sale.createdAt),
                  color: colors.onSurfaceVariant,
                ),
                width: 78,
              ),
              V2Td(
                V2CellText(
                  sale.soldByName.isEmpty ? '—' : sale.soldByName,
                  color: colors.onSurfaceVariant,
                ),
                width: 108,
              ),
              V2Td(
                Row(
                  children: [
                    V2Thumb(
                      url: thumbUrl,
                      size: 32,
                      icon: first?.isUnit == true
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
                            itemTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.texts.labelLarge?.copyWith(
                              color: sale.voided
                                  ? colors.onSurfaceVariant
                                  : colors.onSurface,
                              decoration: sale.voided
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          if (sale.voided || sale.onCredit)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Wrap(
                                spacing: 4,
                                children: [
                                  if (sale.voided)
                                    V2Chip(
                                      label: l10n.moveSaleVoid,
                                      tone: V2Tone.danger,
                                      outlined: false,
                                      dense: true,
                                    ),
                                  if (sale.onCredit)
                                    V2Chip(
                                      label: l10n.onUdhaarBadge,
                                      tone: V2Tone.warning,
                                      outlined: false,
                                      dense: true,
                                    ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              ),
              V2Td(
                V2CellText(
                  hasCost ? formatMoney(cost) : '—',
                  align: TextAlign.right,
                  color: colors.onSurfaceVariant,
                ),
                width: 92,
              ),
              V2Td(
                V2CellText(
                  formatMoney(sale.total),
                  align: TextAlign.right,
                  bold: true,
                  color: sale.voided
                      ? colors.onSurfaceVariant
                      : colors.onSurface,
                ),
                width: 100,
              ),
              V2Td(
                V2CellText(
                  hasCost && profit != 0
                      ? '+${formatMoney(profit)}'
                      : (hasCost ? formatMoney(0) : '—'),
                  align: TextAlign.right,
                  color: hasCost ? shop.success : colors.onSurfaceVariant,
                  bold: hasCost,
                ),
                width: 100,
              ),
              V2Td(
                Align(
                  alignment: Alignment.centerLeft,
                  child: V2PayBadge(name: sale.paymentMethodName),
                ),
                width: 110,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SaleLedgerMobileRow extends StatelessWidget {
  const _SaleLedgerMobileRow({
    required this.sale,
    required this.invoiceNo,
    required this.thumbUrl,
    required this.profit,
    required this.onTap,
  });

  final SaleSummary sale;
  final String invoiceNo;
  final String? thumbUrl;
  final double profit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final shop = context.shopColors;
    final first = sale.lines.firstOrNull;
    final itemTitle = first == null
        ? l10n.saleLabel
        : (sale.lines.length > 1
              ? '${first.productName} +${sale.lines.length - 1}'
              : first.productName);
    final hasCost = sale.lines.any((l) => l.unitCost != null);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              V2Thumb(
                url: thumbUrl,
                size: 38,
                icon: first?.isUnit == true
                    ? Icons.smartphone
                    : Icons.build_outlined,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      itemTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelLarge?.copyWith(
                        decoration: sale.voided
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$invoiceNo · ${sale.soldByName.isEmpty ? '—' : sale.soldByName} · ${formatShopTime(sale.createdAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelMedium?.copyWith(
                        fontSize: 11,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        V2PayBadge(name: sale.paymentMethodName),
                        if (hasCost) ...[
                          const SizedBox(width: 8),
                          Text(
                            '+${formatMoney(profit)}',
                            style: context.texts.labelMedium?.copyWith(
                              color: shop.success,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatMoney(sale.total),
                style: context.texts.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
