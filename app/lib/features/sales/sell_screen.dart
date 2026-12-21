import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/v2_ui.dart';
import '../auth/auth_providers.dart';
import '../inventory/inventory_providers.dart';
import '../inventory/stock_lookup_providers.dart';
import 'sales_providers.dart';

/// Employee "My shift" (uiv2 employee POS screen): greeting, today's KPI
/// cards, quick price/stock check and my recent sales.
///
/// Employees never see cost, profit or customer balances here.
class SellScreen extends ConsumerStatefulWidget {
  const SellScreen({super.key});

  @override
  ConsumerState<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends ConsumerState<SellScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _greeting(AppLocalizations l10n, String name) {
    final hour = toShopTime(DateTime.now()).hour;
    if (hour < 12) return l10n.greetingMorning(name);
    if (hour < 17) return l10n.greetingAfternoon(name);
    return l10n.greetingEvening(name);
  }

  void _bill(Product product) {
    if (product.isOutOfStock) return;
    ref.read(cartProvider.notifier).add(product);
    context.go('/new-sale');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isWide = context.isWide;
    final profile = ref.watch(authProfileProvider);
    final salesAsync = ref.watch(mySalesControllerProvider);
    final productsAsync = ref.watch(employeeStockProvider);
    final storage = ref.watch(productImageStorageProvider);

    if (!salesAsync.hasValue) {
      if (salesAsync.hasError) {
        return ErrorState(
          title: l10n.somethingWentWrong,
          message: friendlyError(salesAsync.error!, l10n),
          onRetry: () => ref.read(mySalesControllerProvider.notifier).refresh(),
          retryLabel: l10n.tryAgain,
        );
      }
      return const Center(child: CircularProgressIndicator());
    }

    final sales = salesAsync.requireValue;
    final activeSales = sales.where((s) => !s.voided).toList();
    final total = activeSales.fold<double>(0, (sum, s) => sum + s.total);
    final products = (productsAsync.value ?? const <Product>[])
        .where((p) => p.active)
        .toList();

    final name = profile?.fullName.trim().isNotEmpty == true
        ? profile!.fullName.trim()
        : l10n.employeeLabel;

    final q = _query.trim().toLowerCase();
    final matches = products
        .where((p) {
          if (q.isEmpty) return true;
          return [
            p.name,
            p.brand ?? '',
            p.compatibleModels ?? '',
            p.imei ?? '',
            p.imei2 ?? '',
          ].join(' ').toLowerCase().contains(q);
        })
        .take(6)
        .toList();

    final header = V2PageHeader(
      title: _greeting(l10n, name),
      subtitle: l10n.employeeShiftSubtitle,
      actions: [
        V2Button(
          label: l10n.closeShift,
          small: !isWide,
          onPressed: () {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(l10n.comingSoonMessage)));
          },
        ),
        V2Button(
          label: l10n.newSaleButton,
          icon: Icons.shopping_cart_outlined,
          variant: V2ButtonVariant.primary,
          small: !isWide,
          onPressed: () => context.go('/new-sale'),
        ),
      ],
    );

    final kpis = <Widget>[
      V2KpiCard(
        title: l10n.totalSalesToday,
        value: formatMoney(total),
        brand: true,
        compact: !isWide,
        icon: Icons.payments_outlined,
        footer: Text(l10n.salesCount(activeSales.length)),
      ),
      V2KpiCard(
        title: l10n.dailyTarget,
        value: '—',
        compact: !isWide,
        icon: Icons.flag_outlined,
        tone: V2Tone.primary,
        footer: Text(l10n.targetNotSet),
      ),
      V2KpiCard(
        title: l10n.cashInDrawer,
        value: '—',
        compact: !isWide,
        icon: Icons.account_balance_wallet_outlined,
        tone: V2Tone.success,
        footer: Text(l10n.comingSoon),
      ),
    ];

    final quickCheck = V2Card(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.quickStockCheck,
                    style: context.texts.titleMedium,
                  ),
                ),
                V2Link(
                  label: l10n.viewAllLabel,
                  onTap: () => context.go('/stock-lookup'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: V2SearchField(
              controller: _search,
              hint: l10n.topSearchEmployeeHint,
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Divider(height: 1, color: colors.outlineVariant),
          if (matches.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.noStockMatches,
                style: context.texts.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else
            for (final p in matches) ...[
              Divider(height: 1, color: colors.outlineVariant),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    V2Thumb(
                      url: storage.publicUrl(p.thumbPath),
                      icon: p.isUnit ? Icons.smartphone : Icons.build_outlined,
                      size: 34,
                    ),
                    const SizedBox(width: 10),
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
                          const SizedBox(height: 1),
                          Text(
                            [
                              _codeOf(p),
                              p.isOutOfStock
                                  ? l10n.outOfStock
                                  : (p.isLowStock
                                        ? (p.isUnit
                                              ? l10n.singleUnit
                                              : l10n.leftCount(p.qty))
                                        : (p.isUnit
                                              ? l10n.singleUnit
                                              : l10n.leftCount(p.qty))),
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.texts.labelMedium?.copyWith(
                              fontSize: 11,
                              color: p.isOutOfStock || p.isLowStock
                                  ? colors.error
                                  : colors.onSurfaceVariant,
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
                          formatMoney(p.salePrice),
                          style: context.texts.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        if (p.isOutOfStock)
                          Text(
                            l10n.unavailableButton,
                            style: context.texts.labelSmall?.copyWith(
                              color: colors.outline,
                            ),
                          )
                        else
                          V2Button(
                            label: l10n.billButton,
                            small: true,
                            onPressed: () => _bill(p),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );

    final recentSales = V2Card(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.myRecentSales,
                    style: context.texts.titleMedium,
                  ),
                ),
                V2Chip(
                  label: l10n.todayTotal,
                  dense: true,
                  tone: V2Tone.neutral,
                ),
              ],
            ),
          ),
          Divider(height: 1, color: colors.outlineVariant),
          if (sales.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.noRecentSales,
                style: context.texts.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else
            for (final sale in sales.take(6)) ...[
              Divider(height: 1, color: colors.outlineVariant),
              InkWell(
                onTap: () => context.go('/my-sales/${sale.id}'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      V2Thumb(
                        url: storage.publicUrl(
                          sale.lines.isNotEmpty
                              ? sale.lines.first.thumbPath
                              : null,
                        ),
                        size: 32,
                        icon: sale.lines.isNotEmpty && sale.lines.first.isUnit
                            ? Icons.smartphone
                            : Icons.build_outlined,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              sale.lines.isEmpty
                                  ? l10n.saleLabel
                                  : sale.lines
                                        .map((l) => l.productName)
                                        .take(2)
                                        .join(' + '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.texts.labelLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '#${_shortId(sale.id)} · ${formatShopTime(sale.createdAt)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ShopTheme.mono(
                                context,
                                size: 11,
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
                            formatMoney(sale.total),
                            style: context.texts.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(height: 3),
                          V2PayBadge(name: sale.paymentMethodName),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          if (sales.length > 6)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: V2Link(
                  label: l10n.viewAllWithCount(sales.length),
                  onTap: () => context.go('/my-sales'),
                ),
              ),
            ),
        ],
      ),
    );

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(mySalesControllerProvider.notifier).refresh();
        ref.invalidate(employeeStockProvider);
      },
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          isWide ? 16 : 12,
          isWide ? 16 : 12,
          isWide ? 16 : 12,
          isWide ? 16 : 24,
        ),
        children: [
          header,
          SizedBox(height: isWide ? 16 : 10),
          V2KpiGrid(desktopColumns: 3, firstFlex: 1, children: kpis),
          SizedBox(height: isWide ? 16 : 10),
          if (isWide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: quickCheck),
                const SizedBox(width: 16),
                Expanded(flex: 5, child: recentSales),
              ],
            )
          else ...[
            quickCheck,
            const SizedBox(height: 10),
            recentSales,
          ],
        ],
      ),
    );
  }

  String _codeOf(Product p) {
    final imei = p.imei?.trim();
    if (imei != null && imei.isNotEmpty) return imei;
    final brand = p.brand?.trim();
    if (brand != null && brand.isNotEmpty) return brand;
    return p.id.length >= 8 ? p.id.substring(0, 8).toUpperCase() : p.id;
  }

  String _shortId(String id) =>
      id.length >= 8 ? id.substring(0, 8).toUpperCase() : id.toUpperCase();
}
