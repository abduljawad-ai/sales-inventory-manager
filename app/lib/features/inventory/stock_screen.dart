import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'inventory_providers.dart';
import 'product_filters.dart';

enum _StockFilter { all, phones, parts, accessories, low, hidden }

enum _StockSort { lowestStock, highestValue, recentlyUpdated }

/// Admin Inventory: v2 KPI cards, filter tabs, sort menu and stock table.
class StockScreen extends ConsumerStatefulWidget {
  const StockScreen({super.key, this.initialLowStock = false});

  final bool initialLowStock;

  @override
  ConsumerState<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends ConsumerState<StockScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  late _StockFilter _filter;
  _StockSort _sort = _StockSort.lowestStock;
  bool _showAll = false;

  @override
  void initState() {
    super.initState();
    _filter = widget.initialLowStock ? _StockFilter.low : _StockFilter.all;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _kindLabel(AppLocalizations l10n, ProductKind kind) => switch (kind) {
    ProductKind.phone => l10n.kindPhone,
    ProductKind.part => l10n.kindSparePart,
    ProductKind.accessory => l10n.kindAccessory,
  };

  List<Product> _visible(List<Product> all, Map<String, String> categoryNames) {
    final q = _query.trim().toLowerCase();
    final list = <Product>[];
    for (final p in all) {
      final kind = classifyProduct(p, categoryNames[p.categoryId]);
      switch (_filter) {
        case _StockFilter.all:
          if (!p.active) continue;
        case _StockFilter.phones:
          if (!p.active || kind != ProductKind.phone) continue;
        case _StockFilter.parts:
          if (!p.active || kind != ProductKind.part) continue;
        case _StockFilter.accessories:
          if (!p.active || kind != ProductKind.accessory) continue;
        case _StockFilter.low:
          if (!p.active || !(p.isLowStock || p.isOutOfStock)) continue;
        case _StockFilter.hidden:
          if (p.active) continue;
      }
      if (_filter != _StockFilter.hidden &&
          !_showAll &&
          p.active &&
          p.isOutOfStock) {
        continue;
      }
      if (q.isNotEmpty) {
        final hay = [
          p.name,
          productCode(p),
          p.brand ?? '',
          p.compatibleModels ?? '',
          p.imei ?? '',
          p.imei2 ?? '',
          p.shelfLocation ?? '',
          categoryNames[p.categoryId] ?? '',
        ].join(' ').toLowerCase();
        if (!hay.contains(q)) continue;
      }
      list.add(p);
    }
    switch (_sort) {
      case _StockSort.lowestStock:
        list.sort((a, b) {
          final byQty = a.qty.compareTo(b.qty);
          if (byQty != 0) return byQty;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
      case _StockSort.highestValue:
        list.sort((a, b) {
          final av = (a.costPrice ?? 0) * a.qty;
          final bv = (b.costPrice ?? 0) * b.qty;
          return bv.compareTo(av);
        });
      case _StockSort.recentlyUpdated:
        list.sort((a, b) {
          final ad = a.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bd = b.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bd.compareTo(ad);
        });
    }
    return list;
  }

  Future<void> _openAddStock(BuildContext context, Product p) async {
    final l10n = AppLocalizations.of(context);
    final done = await showDialog<bool>(
      context: context,
      builder: (_) => _AddStockDialog(product: p),
    );
    if (done == true && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.stockUpdated)));
    }
  }

  Future<void> _refresh() async {
    try {
      await ref.read(stockControllerProvider.notifier).refresh();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isWide = context.isWide;
    final productsAsync = ref.watch(stockControllerProvider);
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final categoryNames = {for (final c in categories) c.id: c.name};

    if (!productsAsync.hasValue) {
      if (productsAsync.hasError) {
        return ErrorState(
          title: l10n.somethingWentWrong,
          message: friendlyError(productsAsync.error!, l10n),
          onRetry: () => ref.invalidate(stockControllerProvider),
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

    final all = productsAsync.requireValue;
    final active = all.where((p) => p.active).toList();
    final hiddenCount = all.length - active.length;
    final lowCount = active.where((p) => p.isLowStock || p.isOutOfStock).length;
    final outCount = active.where((p) => p.isOutOfStock).length;
    final phoneItems = active.where(
      (p) =>
          classifyProduct(p, categoryNames[p.categoryId]) == ProductKind.phone,
    );
    final phoneUnits = phoneItems.fold<int>(0, (sum, p) => sum + p.qty);
    final modelsAvailable = phoneItems.where((p) => p.qty > 0).length;
    final valuation = active.fold<double>(
      0,
      (sum, p) => sum + (p.costPrice ?? 0) * p.qty,
    );
    final storage = ref.read(productImageStorageProvider);
    final visible = _visible(all, categoryNames);

    final kpis = <Widget>[
      V2KpiCard(
        title: l10n.stockValuation,
        value: formatMoney(valuation),
        brand: true,
        compact: !isWide,
        icon: Icons.inventory_2_outlined,
        footer: Text(l10n.costValueAcrossSkus(active.length)),
      ),
      V2KpiCard(
        title: l10n.phonesInStock,
        value: l10n.unitsCountShort(phoneUnits),
        compact: !isWide,
        icon: Icons.smartphone,
        tone: V2Tone.primary,
        footer: Text(l10n.modelsAvailable(modelsAvailable)),
      ),
      V2KpiCard(
        title: l10n.lowStock,
        value: l10n.lowStockAlertCount(lowCount),
        compact: !isWide,
        icon: Icons.warning_amber_outlined,
        tone: V2Tone.warning,
        footer: Text(l10n.reorderRecommended),
      ),
      V2KpiCard(
        title: l10n.outOfStockTitle,
        value: l10n.lowStockAlertCount(outCount),
        compact: !isWide,
        icon: Icons.error_outline,
        tone: V2Tone.danger,
        footer: Text(l10n.urgentRestockNeeded),
      ),
    ];

    final header = V2PageHeader(
      title: l10n.navInventory,
      subtitle: l10n.inventorySubtitle,
      actions: [
        V2Button(
          label: l10n.restockLowAction,
          icon: Icons.inventory_outlined,
          small: !isWide,
          onPressed: lowCount > 0
              ? () => setState(() => _filter = _StockFilter.low)
              : null,
        ),
        V2Button(
          label: l10n.addStockButton,
          icon: Icons.add,
          variant: V2ButtonVariant.primary,
          small: !isWide,
          onPressed: () => context.push('/stock/new'),
        ),
      ],
    );

    final tabs = V2SegmentedTabs<_StockFilter>(
      items: [
        _StockFilter.all,
        _StockFilter.phones,
        _StockFilter.parts,
        _StockFilter.accessories,
        _StockFilter.low,
        if (hiddenCount > 0) _StockFilter.hidden,
      ],
      selected: _filter,
      onSelected: (value) => setState(() => _filter = value),
      itemLabel: (value) => switch (value) {
        _StockFilter.all => '${l10n.filterAllItems} (${active.length})',
        _StockFilter.phones => l10n.filterPhones,
        _StockFilter.parts => l10n.filterSpareParts,
        _StockFilter.accessories => l10n.filterAccessories,
        _StockFilter.low => l10n.filterLowStockCount(lowCount),
        _StockFilter.hidden => l10n.hiddenCount(hiddenCount),
      },
      itemColor: (value) =>
          value == _StockFilter.low || value == _StockFilter.hidden
          ? (value == _StockFilter.low && _filter != value
                ? colors.error
                : null)
          : null,
    );

    String sortLabel(_StockSort s) => switch (s) {
      _StockSort.lowestStock => l10n.sortLowestStock,
      _StockSort.highestValue => l10n.sortHighestValue,
      _StockSort.recentlyUpdated => l10n.sortRecentlyUpdated,
    };

    final sortControl = PopupMenuButton<_StockSort>(
      tooltip: l10n.colStatus,
      position: PopupMenuPosition.under,
      color: colors.surfaceContainerLowest,
      onSelected: (value) => setState(() => _sort = value),
      itemBuilder: (context) => [
        for (final value in _StockSort.values)
          PopupMenuItem<_StockSort>(
            value: value,
            height: 36,
            child: Row(
              children: [
                Icon(
                  _sort == value ? Icons.check : Icons.remove,
                  size: 16,
                  color: colors.primary,
                ),
                const SizedBox(width: 8),
                Text(sortLabel(value), style: context.texts.bodySmall),
              ],
            ),
          ),
      ],
      child: Container(
        height: 34,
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
              sortLabel(_sort),
              style: context.texts.bodySmall?.copyWith(color: colors.onSurface),
            ),
            const SizedBox(width: 6),
            Icon(Icons.expand_more, size: 16, color: colors.onSurfaceVariant),
          ],
        ),
      ),
    );

    final searchField = V2SearchField(
      controller: _searchController,
      hint: l10n.stockSearchHint,
      onChanged: (value) => setState(() => _query = value),
    );

    final showAllToggle = FilterPill(
      label: l10n.showAllToggle,
      selected: _showAll,
      icon: _showAll ? Icons.visibility : Icons.visibility_outlined,
      compact: !isWide,
      onTap: () => setState(() => _showAll = !_showAll),
    );

    final toolbar = isWide
        ? Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Align(alignment: Alignment.centerLeft, child: tabs),
                ),
                const SizedBox(width: 10),
                showAllToggle,
                const SizedBox(width: 10),
                SizedBox(width: 210, child: searchField),
                const SizedBox(width: 8),
                sortControl,
              ],
            ),
          )
        : Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                tabs,
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: searchField),
                    const SizedBox(width: 6),
                    showAllToggle,
                    const SizedBox(width: 6),
                    sortControl,
                  ],
                ),
              ],
            ),
          );

    final listCard = V2Card(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          toolbar,
          Divider(height: 1, color: colors.outlineVariant),
          if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                all.isEmpty && _filter == _StockFilter.all
                    ? l10n.stockEmpty
                    : l10n.stockNoMatches,
                textAlign: TextAlign.center,
                style: context.texts.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else if (isWide)
            V2TableScroll(
              minWidth: 860,
              child: Column(
                children: [
                  Container(
                    color: colors.surfaceContainerLow,
                    child: Row(
                      children: [
                        _StockHead(
                          l10n.colItem,
                          flex: 3,
                          padding: const EdgeInsets.only(left: 16, right: 8),
                        ),
                        _StockHead(l10n.colSku, flex: 2),
                        _StockHead(l10n.colCategory, flex: 2),
                        _StockHead(
                          l10n.colCost,
                          width: 100,
                          align: TextAlign.right,
                        ),
                        _StockHead(
                          l10n.colPrice,
                          width: 100,
                          align: TextAlign.right,
                        ),
                        _StockHead(l10n.colStock, width: 100),
                        _StockHead(
                          l10n.colAction,
                          width: 86,
                          align: TextAlign.right,
                          padding: const EdgeInsets.only(right: 16, left: 8),
                        ),
                      ],
                    ),
                  ),
                  for (var i = 0; i < visible.length; i++) ...[
                    Divider(height: 1, color: colors.outlineVariant),
                    _StockDesktopRow(
                      product: visible[i],
                      thumbUrl: storage.publicUrl(visible[i].thumbPath),
                      kind: classifyProduct(
                        visible[i],
                        categoryNames[visible[i].categoryId],
                      ),
                      categoryName: categoryNames[visible[i].categoryId],
                      onTap: () =>
                          context.push('/stock/product/${visible[i].id}'),
                      onRestock: () => _openAddStock(context, visible[i]),
                      onEdit: () =>
                          context.push('/stock/product/${visible[i].id}/edit'),
                    ),
                  ],
                ],
              ),
            )
          else
            for (var i = 0; i < visible.length; i++) ...[
              if (i > 0) Divider(height: 1, color: colors.outlineVariant),
              _StockMobileRow(
                product: visible[i],
                thumbUrl: storage.publicUrl(visible[i].thumbPath),
                kindLabel: _kindLabel(
                  l10n,
                  classifyProduct(
                    visible[i],
                    categoryNames[visible[i].categoryId],
                  ),
                ),
                onTap: () => context.push('/stock/product/${visible[i].id}'),
                onRestock: () => _openAddStock(context, visible[i]),
              ),
            ],
        ],
      ),
    );

    return RefreshIndicator(
      onRefresh: _refresh,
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
          SizedBox(height: isWide ? 16 : 10),
          V2KpiGrid(desktopColumns: 4, firstFlex: 1, children: kpis),
          SizedBox(height: isWide ? 16 : 10),
          listCard,
        ],
      ),
    );
  }
}

class _StockHead extends StatelessWidget {
  const _StockHead(
    this.label, {
    this.flex,
    this.width,
    this.align = TextAlign.left,
    this.padding = const EdgeInsets.symmetric(horizontal: 8),
  });

  final String label;
  final int? flex;
  final double? width;
  final TextAlign align;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final child = Padding(
      padding: const EdgeInsets.symmetric(vertical: 10).add(padding),
      child: Text(
        label,
        textAlign: align,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.texts.labelMedium?.copyWith(
          color: context.colors.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
    if (width != null) return SizedBox(width: width, child: child);
    return Expanded(flex: flex ?? 1, child: child);
  }
}

class _StockDesktopRow extends StatelessWidget {
  const _StockDesktopRow({
    required this.product,
    required this.thumbUrl,
    required this.kind,
    required this.categoryName,
    required this.onTap,
    required this.onRestock,
    required this.onEdit,
  });

  final Product product;
  final String? thumbUrl;
  final ProductKind kind;
  final String? categoryName;
  final VoidCallback onTap;
  final VoidCallback onRestock;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isRestock =
        !product.isUnit && (product.isLowStock || product.isOutOfStock);
    final category = categoryName?.trim().isNotEmpty == true
        ? categoryName!.trim()
        : switch (kind) {
            ProductKind.phone => l10n.kindPhone,
            ProductKind.part => l10n.kindSparePart,
            ProductKind.accessory => l10n.kindAccessory,
          };
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        hoverColor: colors.surfaceContainerLow,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.only(left: 16, right: 8),
                  child: Row(
                    children: [
                      V2Thumb(
                        url: thumbUrl,
                        size: 34,
                        icon: kind == ProductKind.phone
                            ? Icons.smartphone
                            : kind == ProductKind.accessory
                            ? Icons.headphones_outlined
                            : Icons.build_outlined,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              product.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.texts.labelLarge?.copyWith(
                                decoration: product.active
                                    ? null
                                    : TextDecoration.lineThrough,
                              ),
                            ),
                            if (product.shelfLocation?.trim().isNotEmpty ==
                                true)
                              Text(
                                product.shelfLocation!.trim(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.texts.labelMedium?.copyWith(
                                  fontSize: 11,
                                  color: colors.outline,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: V2CellText(productCode(product), mono: true),
                ),
              ),
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: V2CellText(category, color: colors.onSurfaceVariant),
                ),
              ),
              SizedBox(
                width: 100,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: V2CellText(
                    product.costPrice == null
                        ? '—'
                        : formatMoney(product.costPrice!),
                    align: TextAlign.right,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              SizedBox(
                width: 100,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: V2CellText(
                    formatMoney(product.salePrice),
                    align: TextAlign.right,
                    bold: true,
                  ),
                ),
              ),
              SizedBox(
                width: 100,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _StockChip(product: product, dense: true),
                  ),
                ),
              ),
              SizedBox(
                width: 86,
                child: Padding(
                  padding: const EdgeInsets.only(right: 16, left: 8),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: V2Link(
                      label: isRestock ? l10n.lowStockRestock : l10n.edit,
                      onTap: isRestock ? onRestock : onEdit,
                    ),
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

class _StockMobileRow extends StatelessWidget {
  const _StockMobileRow({
    required this.product,
    required this.thumbUrl,
    required this.kindLabel,
    required this.onTap,
    required this.onRestock,
  });

  final Product product;
  final String? thumbUrl;
  final String kindLabel;
  final VoidCallback onTap;
  final VoidCallback onRestock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isRestock =
        !product.isUnit && (product.isLowStock || product.isOutOfStock);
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
                size: 40,
                icon: product.isUnit ? Icons.smartphone : Icons.build_outlined,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelLarge?.copyWith(
                        decoration: product.active
                            ? null
                            : TextDecoration.lineThrough,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${productCode(product)} · ${product.costPrice == null ? kindLabel : '${l10n.colCost} ${formatMoney(product.costPrice!)}'}',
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
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    formatMoney(product.salePrice),
                    style: context.texts.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _StockChip(product: product, dense: true),
                  if (isRestock) ...[
                    const SizedBox(height: 2),
                    V2Link(label: l10n.lowStockRestock, onTap: onRestock),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StockChip extends StatelessWidget {
  const _StockChip({required this.product, this.dense = false});

  final Product product;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (!product.active) {
      return V2Chip(
        label: l10n.filterHidden,
        tone: V2Tone.neutral,
        outlined: false,
        dense: dense,
      );
    }
    if (product.isOutOfStock) {
      return V2Chip(
        label: l10n.outOfStock,
        tone: V2Tone.danger,
        outlined: false,
        dense: dense,
      );
    }
    if (product.isLowStock) {
      return V2Chip(
        label: product.isUnit ? l10n.singleUnit : l10n.leftCount(product.qty),
        tone: V2Tone.danger,
        outlined: false,
        dense: dense,
      );
    }
    return V2Chip(
      label: product.isUnit
          ? l10n.singleUnit
          : l10n.unitsCountShort(product.qty),
      tone: V2Tone.success,
      outlined: false,
      dense: dense,
    );
  }
}

class _AddStockDialog extends ConsumerStatefulWidget {
  const _AddStockDialog({required this.product});

  final Product product;

  @override
  ConsumerState<_AddStockDialog> createState() => _AddStockDialogState();
}

class _AddStockDialogState extends ConsumerState<_AddStockDialog> {
  final _count = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final raw = _count.text.trim();
    final n = int.tryParse(raw);
    String? error;
    if (raw.isEmpty) {
      error = l10n.errQtyRequired;
    } else if (n == null) {
      error = l10n.errQtyInvalid;
    } else if (n <= 0) {
      error = l10n.errQtyNegative;
    }
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(stockRepositoryProvider)
          .adjustStock(
            productId: widget.product.id,
            delta: n!,
            reason: 'restock',
          );
      await ref.read(stockControllerProvider.notifier).refresh();
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = friendlyError(e, l10n);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.addStock),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.currentlyInStock(widget.product.name, widget.product.qty),
              style: context.texts.labelMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: ShopTokens.sm),
            Text(l10n.addStockHelp),
            const SizedBox(height: ShopTokens.md),
            TextField(
              controller: _count,
              enabled: !_busy,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(errorText: _error),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.saveStock),
        ),
      ],
    );
  }
}
