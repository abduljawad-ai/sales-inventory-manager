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
import '../../shared/widgets/v2_ui.dart';
import '../sales/sales_providers.dart';
import 'inventory_providers.dart';
import 'stock_lookup_providers.dart';

enum _StockCategory { all, phones, parts, accessories, low }

/// Employee Stock lookup: retail prices and counter availability only.
class StockLookupScreen extends ConsumerStatefulWidget {
  const StockLookupScreen({super.key});

  @override
  ConsumerState<StockLookupScreen> createState() => _StockLookupScreenState();
}

class _StockLookupScreenState extends ConsumerState<StockLookupScreen> {
  final _search = TextEditingController();
  String _query = '';
  _StockCategory _category = _StockCategory.all;
  bool _showOutOfStock = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  static String _classify(Product p, String? categoryName) {
    if (p.isUnit) return 'phone';
    final lower = (categoryName ?? '').toLowerCase();
    if (lower.contains('charg') ||
        lower.contains('cable') ||
        lower.contains('cover') ||
        lower.contains('glass') ||
        lower.contains('accessor') ||
        lower.contains('tempered')) {
      return 'accessory';
    }
    return 'part';
  }

  bool _matchesCategory(Product p, String kind) {
    switch (_category) {
      case _StockCategory.all:
        return true;
      case _StockCategory.phones:
        return kind == 'phone';
      case _StockCategory.parts:
        return kind == 'part';
      case _StockCategory.accessories:
        return kind == 'accessory';
      case _StockCategory.low:
        return p.isLowStock || p.isOutOfStock;
    }
  }

  void _bill(BuildContext context, Product p) {
    if (p.isOutOfStock) return;
    ref.read(cartProvider.notifier).add(p);
    context.go('/new-sale');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isWide = context.isWide;
    final productsAsync = ref.watch(employeeStockProvider);
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final categoryNames = {for (final c in categories) c.id: c.name};
    final storage = ref.watch(productImageStorageProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(employeeStockProvider);
        await ref.read(employeeStockProvider.future);
      },
      child: productsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorState(
          title: l10n.somethingWentWrong,
          message: friendlyError(error, l10n),
          onRetry: () => ref.invalidate(employeeStockProvider),
          retryLabel: l10n.tryAgain,
        ),
        data: (allProducts) {
          final products = allProducts
              .where((p) => p.active)
              .toList(growable: false);
          final lowCount = products.where((p) => p.isLowStock).length;
          final outCount = products.where((p) => p.isOutOfStock).length;
          final q = _query.trim().toLowerCase();
          final visible = products.where((p) {
            if (!_showOutOfStock && p.isOutOfStock) return false;
            final kind = _classify(p, categoryNames[p.categoryId]);
            if (!_matchesCategory(p, kind)) return false;
            if (q.isEmpty) return true;
            final hay = [
              p.name,
              p.brand ?? '',
              p.compatibleModels ?? '',
              p.imei ?? '',
              p.imei2 ?? '',
              p.shelfLocation ?? '',
            ].join(' ').toLowerCase();
            return hay.contains(q);
          }).toList();

          final kpis = <Widget>[
            V2KpiCard(
              title: l10n.availableSkus,
              value: '${products.where((p) => !p.isOutOfStock).length}',
              compact: !isWide,
              icon: Icons.inventory_2_outlined,
              tone: V2Tone.primary,
              subtitle: l10n.unitsCountShort(products.length),
            ),
            V2KpiCard(
              title: l10n.lowStock,
              value: '$lowCount',
              compact: !isWide,
              icon: Icons.warning_amber_outlined,
              tone: V2Tone.warning,
              subtitle: l10n.lowStockSummary(lowCount),
            ),
            V2KpiCard(
              title: l10n.outOfStockTitle,
              value: '$outCount',
              compact: !isWide,
              icon: Icons.block_outlined,
              tone: V2Tone.danger,
              subtitle: l10n.outOfStockTitle,
            ),
          ];

          final filters = Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilterPill(
                label: '${l10n.filterAllItems} (${products.length})',
                selected: _category == _StockCategory.all,
                compact: !isWide,
                onTap: () => setState(() => _category = _StockCategory.all),
              ),
              FilterPill(
                label: l10n.filterPhones,
                selected: _category == _StockCategory.phones,
                compact: !isWide,
                onTap: () => setState(() => _category = _StockCategory.phones),
              ),
              FilterPill(
                label: l10n.filterSpareParts,
                selected: _category == _StockCategory.parts,
                compact: !isWide,
                onTap: () => setState(() => _category = _StockCategory.parts),
              ),
              FilterPill(
                label: l10n.filterAccessories,
                selected: _category == _StockCategory.accessories,
                compact: !isWide,
                onTap: () =>
                    setState(() => _category = _StockCategory.accessories),
              ),
              FilterPill(
                label:
                    '${l10n.filterLowStockCount(lowCount)} / ${l10n.outOfStockTitle}',
                selected: _category == _StockCategory.low,
                tone: FilterPillTone.danger,
                compact: !isWide,
                onTap: () => setState(() => _category = _StockCategory.low),
              ),
              FilterPill(
                label: l10n.showOutOfStock,
                selected: _showOutOfStock,
                icon: _showOutOfStock
                    ? Icons.visibility
                    : Icons.visibility_outlined,
                compact: !isWide,
                onTap: () => setState(
                  () => _showOutOfStock = !_showOutOfStock,
                ),
              ),
            ],
          );

          final header = V2PageHeader(
            title: l10n.stockLookupTitle,
            subtitle: l10n.stockLookupSubtitle,
            actions: [
              V2Button(
                label: l10n.newSaleButton,
                icon: Icons.shopping_cart_outlined,
                variant: V2ButtonVariant.primary,
                small: !isWide,
                onPressed: () => context.go('/new-sale'),
              ),
            ],
          );

          final tableCard = V2Card(
            padding: EdgeInsets.zero,
            clip: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.all(isWide ? 16 : 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      isWide
                          ? Row(
                              children: [
                                Expanded(child: filters),
                                const SizedBox(width: 12),
                                SizedBox(
                                  width: 280,
                                  child: V2SearchField(
                                    controller: _search,
                                    hint: l10n.filterItemOrSkuHint,
                                    onChanged: (v) =>
                                        setState(() => _query = v),
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                filters,
                                const SizedBox(height: 8),
                                V2SearchField(
                                  controller: _search,
                                  hint: l10n.filterItemOrSkuHint,
                                  onChanged: (v) => setState(() => _query = v),
                                ),
                              ],
                            ),
                    ],
                  ),
                ),
                Divider(height: 1, color: colors.outlineVariant),
                if (visible.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.noStockMatches,
                      textAlign: TextAlign.center,
                      style: context.texts.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  )
                else if (isWide)
                  V2TableScroll(
                    minWidth: 900,
                    child: Column(
                      children: [
                        Container(
                          color: colors.surfaceContainerLow,
                          child: Row(
                            children: [
                              const SizedBox(width: 8),
                              V2Th(l10n.colItem),
                              V2Th(l10n.colCategory),
                              V2Th(l10n.shelfBinCol),
                              V2Th(l10n.colStock),
                              V2Th(l10n.retailPriceCol, align: TextAlign.right),
                              V2Th(l10n.colAction, align: TextAlign.right),
                              const SizedBox(width: 8),
                            ],
                          ),
                        ),
                        for (final p in visible) ...[
                          Divider(height: 1, color: colors.outlineVariant),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                const SizedBox(width: 8),
                                V2Td(
                                  Row(
                                    children: [
                                      V2Thumb(
                                        url: storage.publicUrl(p.thumbPath),
                                        icon: p.isUnit
                                            ? Icons.smartphone
                                            : Icons.build_outlined,
                                        size: 34,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              p.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: context.texts.labelLarge,
                                            ),
                                            const SizedBox(height: 1),
                                            Text(
                                              _codeOf(p),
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
                                    ],
                                  ),
                                ),
                                V2Td(
                                  V2CellText(
                                    categoryNames[p.categoryId] ?? '—',
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                                V2Td(
                                  V2CellText(
                                    p.shelfLocation?.trim().isNotEmpty == true
                                        ? p.shelfLocation!.trim()
                                        : '—',
                                    mono: true,
                                  ),
                                ),
                                V2Td(_StockChip(product: p)),
                                V2Td(
                                  V2CellText(
                                    formatMoney(p.salePrice),
                                    align: TextAlign.right,
                                    bold: true,
                                  ),
                                  align: TextAlign.right,
                                ),
                                V2Td(
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: p.isOutOfStock
                                        ? Text(
                                            l10n.unavailableButton,
                                            style: context.texts.labelMedium
                                                ?.copyWith(
                                                  color: colors.outline,
                                                ),
                                          )
                                        : V2Button(
                                            label: '+ ${l10n.billButton}',
                                            small: true,
                                            onPressed: () => _bill(context, p),
                                          ),
                                  ),
                                  align: TextAlign.right,
                                ),
                                const SizedBox(width: 8),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  )
                else
                  for (final p in visible) ...[
                    Divider(height: 1, color: colors.outlineVariant),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          V2Thumb(
                            url: storage.publicUrl(p.thumbPath),
                            icon: p.isUnit
                                ? Icons.smartphone
                                : Icons.build_outlined,
                            size: 36,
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
                                const SizedBox(height: 2),
                                Text(
                                  [
                                    _codeOf(p),
                                    if (p.shelfLocation?.trim().isNotEmpty ==
                                        true)
                                      p.shelfLocation!.trim(),
                                  ].join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ShopTheme.mono(
                                    context,
                                    size: 11,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    _StockChip(product: p),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        formatMoney(p.salePrice),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: context.texts.labelLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (p.isOutOfStock)
                            Text(
                              l10n.unavailableButton,
                              style: context.texts.labelSmall?.copyWith(
                                color: colors.outline,
                              ),
                            )
                          else
                            V2Button(
                              label: '+ ${l10n.billButton}',
                              small: true,
                              onPressed: () => _bill(context, p),
                            ),
                        ],
                      ),
                    ),
                  ],
              ],
            ),
          );

          return ListView(
            padding: EdgeInsets.all(isWide ? 16 : 12),
            children: [
              header,
              SizedBox(height: isWide ? 16 : 10),
              V2KpiGrid(desktopColumns: 3, firstFlex: 1, children: kpis),
              SizedBox(height: isWide ? 16 : 10),
              tableCard,
            ],
          );
        },
      ),
    );
  }

  String _codeOf(Product p) {
    final imeis = [
      if ((p.imei ?? '').trim().isNotEmpty) p.imei!.trim(),
      if ((p.imei2 ?? '').trim().isNotEmpty) p.imei2!.trim(),
    ];
    if (imeis.isNotEmpty) return imeis.join(' · ');
    final brand = p.brand?.trim();
    if (brand != null && brand.isNotEmpty) return brand;
    return p.id.length >= 8 ? p.id.substring(0, 8).toUpperCase() : p.id;
  }
}

class _StockChip extends StatelessWidget {
  const _StockChip({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (product.isOutOfStock) {
      return V2Chip(
        label: l10n.outOfStock,
        tone: V2Tone.danger,
        outlined: false,
        dense: true,
      );
    }
    if (product.isLowStock) {
      return V2Chip(
        label: product.isUnit ? l10n.singleUnit : l10n.leftCount(product.qty),
        tone: V2Tone.danger,
        outlined: false,
        dense: true,
      );
    }
    return V2Chip(
      label: product.isUnit
          ? l10n.singleUnit
          : l10n.unitsCountShort(product.qty),
      tone: V2Tone.success,
      outlined: false,
      dense: true,
    );
  }
}
