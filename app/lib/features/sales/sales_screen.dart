import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/filter_pill.dart';
import '../../shared/widgets/price_text.dart';
import '../../shared/widgets/product_image.dart';
import '../../shared/widgets/status_badge.dart';
import '../inventory/inventory_providers.dart';
import 'admin_sales_providers.dart';
import 'sale_rules.dart';

/// Admin Sales tab: reverse-chronological list with date, staff and payment
/// filters; tap a sale to see prices, buying cost and profit or cancel it.
class SalesScreen extends ConsumerWidget {
  const SalesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final filter = ref.watch(adminSalesFilterProvider);
    final filterNotifier = ref.read(adminSalesFilterProvider.notifier);
    final salesAsync = ref.watch(adminSalesControllerProvider);
    final staff = ref.watch(salesStaffProvider).value ?? const <AppProfile>[];
    final methods =
        ref.watch(allPaymentMethodsProvider).value ??
        const <PaymentMethod>[];
    final storage = ref.read(productImageStorageProvider);

    return Scaffold(
      backgroundColor: colors.surface,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 600;
          final pad = compact ? 12.0 : ShopTokens.page;

          final datePills = <(SalesDateRange, String)>[
            (SalesDateRange.today, l10n.rangeToday),
            (SalesDateRange.week, l10n.range7Days),
            (SalesDateRange.month, l10n.range30Days),
            (SalesDateRange.all, l10n.rangeAll),
          ];

          final employeeValue =
              filter.employeeId != null &&
                  staff.any((s) => s.id == filter.employeeId)
              ? filter.employeeId
              : null;
          final paymentValue =
              filter.paymentMethodId != null &&
                  methods.any((m) => m.id == filter.paymentMethodId)
              ? filter.paymentMethodId
              : null;

          final filters = Padding(
            padding: EdgeInsets.fromLTRB(pad, 0, pad, ShopTokens.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (var i = 0; i < datePills.length; i++) ...[
                        if (i > 0) const SizedBox(width: 6),
                        FilterPill(
                          label: datePills[i].$2,
                          compact: compact,
                          selected: filter.dateRange == datePills[i].$1,
                          onTap: () =>
                              filterNotifier.setDateRange(datePills[i].$1),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: ShopTokens.sm),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        key: ValueKey('staff-${employeeValue ?? 'all'}'),
                        initialValue: employeeValue,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: l10n.salesFiltersStaff,
                          isDense: true,
                        ),
                        items: [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text(
                              l10n.salesAllStaff,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          for (final s in staff)
                            DropdownMenuItem<String?>(
                              value: s.id,
                              child: Text(
                                s.fullName,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: filterNotifier.setEmployee,
                      ),
                    ),
                    const SizedBox(width: ShopTokens.sm),
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        key: ValueKey('payment-${paymentValue ?? 'all'}'),
                        initialValue: paymentValue,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: l10n.paymentMethodLabel,
                          isDense: true,
                        ),
                        items: [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text(
                              l10n.salesAllPayments,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          for (final m in methods)
                            DropdownMenuItem<String?>(
                              value: m.id,
                              child: Text(
                                m.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: filterNotifier.setPaymentMethod,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );

          final header = Padding(
            padding: EdgeInsets.fromLTRB(
              pad,
              compact ? 12 : ShopTokens.page,
              pad,
              compact ? 10 : ShopTokens.md,
            ),
            child: Text(
              l10n.navSales,
              style: compact
                  ? context.texts.headlineMedium
                  : context.texts.headlineLarge,
            ),
          );

          Widget content;
          if (!salesAsync.hasValue) {
            if (salesAsync.hasError) {
              content = ErrorState(
                title: l10n.somethingWentWrong,
                message: friendlyError(salesAsync.error!, l10n),
                onRetry: () =>
                    ref.read(adminSalesControllerProvider.notifier).refresh(),
                retryLabel: l10n.tryAgain,
              );
            } else {
              content = Center(
                child: Semantics(
                  label: l10n.loading,
                  child: const CircularProgressIndicator(),
                ),
              );
            }
          } else {
            final sales = salesAsync.requireValue;
            if (sales.isEmpty) {
              final plainToday =
                  filter.dateRange == SalesDateRange.today &&
                  filter.employeeId == null &&
                  filter.paymentMethodId == null;
              content = EmptyState(
                title: l10n.navSales,
                message: plainToday ? l10n.salesEmpty : l10n.salesNoMatches,
                icon: Icons.receipt_long_outlined,
              );
            } else {
              content = RefreshIndicator(
                onRefresh: () => ref
                    .read(adminSalesControllerProvider.notifier)
                    .refresh(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    pad,
                    0,
                    pad,
                    ShopTokens.section,
                  ),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1000),
                        child: Card(
                          margin: EdgeInsets.zero,
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              for (var i = 0; i < sales.length; i++) ...[
                                if (i > 0) const Divider(height: 1),
                                _AdminSaleRow(
                                  sale: sales[i],
                                  thumbUrl: storage.publicUrl(
                                    sales[i].lines.firstOrNull?.thumbPath,
                                  ),
                                  compact: compact,
                                  onTap: () =>
                                      context.push('/sales/${sales[i].id}'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [header, filters],
                  ),
                ),
              ),
              Expanded(child: content),
            ],
          );
        },
      ),
    );
  }
}

class _AdminSaleRow extends StatelessWidget {
  const _AdminSaleRow({
    required this.sale,
    required this.thumbUrl,
    required this.compact,
    required this.onTap,
  });

  final SaleSummary sale;
  final String? thumbUrl;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;

    final names = sale.lines.map((l) {
      final qty = l.qty > 1 ? ' (×${l.qty})' : '';
      return '${l.productName}$qty';
    }).toList();
    final title = names.isEmpty
        ? l10n.saleLabel
        : names.length == 1
        ? names.first
        : names.take(2).join(' + ') +
              (names.length > 2 ? ' +${names.length - 2}' : '');

    final meta = [
      if (sale.paymentMethodName.isNotEmpty) sale.paymentMethodName,
      if (sale.soldByName.isNotEmpty) sale.soldByName,
      formatShopDateTime(sale.createdAt),
    ].join(' · ');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? ShopTokens.md : ShopTokens.lg,
            vertical: compact ? 10 : ShopTokens.md,
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
                child: Container(
                  width: compact ? 40 : 48,
                  height: compact ? 40 : 48,
                  decoration: BoxDecoration(
                    border: Border.all(color: colors.outlineVariant),
                    borderRadius: BorderRadius.circular(
                      ShopTokens.radiusControl,
                    ),
                  ),
                  child: ProductImage(url: thumbUrl, iconSize: 18),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.texts.titleMedium?.copyWith(
                              decoration: sale.voided
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: sale.voided
                                  ? colors.onSurfaceVariant
                                  : colors.onSurface,
                            ),
                          ),
                        ),
                        if (sale.voided) ...[
                          const SizedBox(width: 6),
                          StatusBadge(
                            label: l10n.moveSaleVoid,
                            tone: StatusTone.danger,
                          ),
                        ],
                        if (sale.onCredit) ...[
                          const SizedBox(width: 6),
                          StatusBadge(
                            label: l10n.onUdhaarBadge,
                            tone: StatusTone.warning,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      saleCustomerName(
                        customerName: sale.customerName,
                        unknownLabel: l10n.unknownCustomerLabel,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PriceText(
                sale.total,
                size: compact ? 13 : 15,
                weight: FontWeight.w600,
                color: sale.voided ? colors.onSurfaceVariant : null,
              ),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
