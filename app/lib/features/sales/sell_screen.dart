import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/filter_pill.dart';
import '../../shared/widgets/product_card.dart';
import '../../shared/widgets/product_image.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/view_toggle.dart';
import '../inventory/inventory_providers.dart';
import '../inventory/product_filters.dart';
import 'checkout_sheet.dart';
import 'sales_providers.dart';

/// Employee Sell tab: search, category pills, in-stock filter, photo-first
/// product grid, cart bar / persistent cart panel and checkout.
class SellScreen extends ConsumerStatefulWidget {
  const SellScreen({super.key});

  @override
  ConsumerState<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends ConsumerState<SellScreen> {
  final _searchController = TextEditingController();
  bool _inStockOnly = true;
  bool _grid = true;
  String? _categoryId;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _addToCart(BuildContext context, Product product) {
    final l10n = AppLocalizations.of(context);
    if (product.isOutOfStock) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.outOfStock)));
      return;
    }
    final inCart = ref.read(cartProvider.notifier).qtyInCart(product.id);
    if (inCart + 1 > product.qty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.notEnoughStock(product.name, product.qty))),
      );
      return;
    }
    ref.read(cartProvider.notifier).add(product);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final productsAsync = ref.watch(stockControllerProvider);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final cart = ref.watch(cartProvider);

    return Scaffold(
      backgroundColor: context.colors.surface,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final compact = width < 600;
          final showPanel = width >= 1000;
          final pad = compact ? 12.0 : ShopTokens.page;
          final cartQty = {
            for (final line in cart.lines) line.product.id: line.qty,
          };

          final searchField = TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l10n.stockSearchHint,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).deleteButtonTooltip,
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
            onChanged: (value) => setState(() => _query = value),
          );

          final categoryPills = <Widget>[
            FilterPill(
              label: l10n.filterAll,
              compact: compact,
              selected: _categoryId == null,
              onTap: () => setState(() => _categoryId = null),
            ),
            if (compact)
              FilterPill(
                label: l10n.inStockToggle,
                compact: true,
                selected: _inStockOnly,
                icon: Icons.check_circle_outline,
                onTap: () => setState(() => _inStockOnly = !_inStockOnly),
              ),
            for (final c in categories)
              FilterPill(
                label: c.name,
                compact: compact,
                selected: _categoryId == c.id,
                onTap: () => setState(
                  () => _categoryId = _categoryId == c.id ? null : c.id,
                ),
              ),
          ];

          final filters = compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(pad, 10, pad, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.navSell,
                              style: context.texts.titleLarge,
                            ),
                          ),
                          FilledButton.icon(
                            onPressed: () => showNewSaleDialog(context),
                            icon: const Icon(Icons.point_of_sale, size: 18),
                            label: Text(l10n.newSaleTitle),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              textStyle: context.texts.labelMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: ShopTokens.sm),
                    Padding(
                      padding: EdgeInsets.fromLTRB(pad, 0, pad, 0),
                      child: Row(
                        children: [
                          Expanded(child: searchField),
                          const SizedBox(width: ShopTokens.sm),
                          ViewToggle(
                            grid: _grid,
                            compact: true,
                            onChanged: (g) => setState(() => _grid = g),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 44,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsets.symmetric(horizontal: pad),
                        child: Row(
                          children: [
                            for (var i = 0; i < categoryPills.length; i++) ...[
                              if (i > 0) const SizedBox(width: 6),
                              categoryPills[i],
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        pad,
                        ShopTokens.page,
                        pad,
                        ShopTokens.sm,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.navSell,
                                  style: context.texts.headlineLarge,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  l10n.sellHint,
                                  style: context.texts.bodyMedium?.copyWith(
                                    color: context.colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: ShopTokens.sm),
                          FilledButton.icon(
                            onPressed: () => showNewSaleDialog(context),
                            icon: const Icon(Icons.point_of_sale, size: 18),
                            label: Text(l10n.newSaleTitle),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: pad),
                      child: Row(
                        children: [
                          FilterPill(
                            label: l10n.inStockOnly,
                            selected: _inStockOnly,
                            icon: Icons.check_circle_outline,
                            onTap: () =>
                                setState(() => _inStockOnly = !_inStockOnly),
                          ),
                          const SizedBox(width: ShopTokens.sm),
                          Expanded(child: searchField),
                          const SizedBox(width: ShopTokens.sm),
                          ViewToggle(
                            grid: _grid,
                            compact: false,
                            onChanged: (g) => setState(() => _grid = g),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: ShopTokens.sm),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.symmetric(horizontal: pad),
                      child: Row(
                        children: [
                          for (var i = 0; i < categoryPills.length; i++) ...[
                            if (i > 0) const SizedBox(width: ShopTokens.sm),
                            categoryPills[i],
                          ],
                        ],
                      ),
                    ),
                  ],
                );

          final grid = _buildGrid(
            context,
            l10n,
            productsAsync,
            cartQty,
            categories: categories,
            compact: compact,
            pad: pad,
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              filters,
              const SizedBox(height: ShopTokens.sm),
              Expanded(
                child: showPanel
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: grid),
                          const SizedBox(width: ShopTokens.md),
                          Padding(
                            padding: const EdgeInsets.only(
                              right: ShopTokens.md,
                              bottom: ShopTokens.md,
                            ),
                            child: SizedBox(
                              width: 360,
                              child: Card(
                                margin: EdgeInsets.zero,
                                clipBehavior: Clip.antiAlias,
                                child: const CheckoutSheet(embedded: true),
                              ),
                            ),
                          ),
                        ],
                      )
                    : grid,
              ),
              if (!showPanel && !cart.isEmpty)
                _CartBar(
                  label: l10n.cartBar(cart.itemCount, formatMoney(cart.total)),
                  checkoutLabel: l10n.checkoutTitle,
                  onTap: () => showCheckoutSheet(context),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildGrid(
    BuildContext context,
    AppLocalizations l10n,
    AsyncValue<List<Product>> productsAsync,
    Map<String, int> cartQty, {
    required List<Category> categories,
    required bool compact,
    required double pad,
  }) {
    if (!productsAsync.hasValue) {
      if (productsAsync.hasError) {
        return ErrorState(
          title: l10n.somethingWentWrong,
          message: friendlyError(productsAsync.error!, l10n),
          onRetry: () => ref.read(stockControllerProvider.notifier).refresh(),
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
    if (all.isEmpty) {
      return EmptyState(
        title: l10n.navSell,
        message: l10n.stockEmpty,
        icon: Icons.point_of_sale_outlined,
      );
    }

    var visible = filterProducts(all, query: _query, categoryId: _categoryId);
    if (_inStockOnly) {
      visible = visible.where((p) => p.qty > 0).toList();
    }

    if (visible.isEmpty) {
      return EmptyState(title: l10n.stockNoMatches, icon: Icons.search_off);
    }

    final storage = ref.read(productImageStorageProvider);
    final categoryNames = {for (final c in categories) c.id: c.name};

    if (!_grid) {
      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(pad, 0, pad, 96),
        child: Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < visible.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                _SellListRow(
                  product: visible[i],
                  thumbUrl: storage.publicUrl(visible[i].thumbPath),
                  categoryName: categoryNames[visible[i].categoryId],
                  compact: compact,
                  outOfStockLabel: l10n.outOfStock,
                  lowStockLabel: l10n.lowStock,
                  stockText: visible[i].isUnit
                      ? l10n.singleUnit
                      : l10n.leftCount(visible[i].qty),
                  cartQty: cartQty[visible[i].id] ?? 0,
                  onTap: () => _addToCart(context, visible[i]),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 1080
            ? 4
            : width >= 760
            ? 3
            : width >= 500
            ? 3
            : 2;
        final spacing = compact ? 8.0 : ShopTokens.md;
        final tileWidth = (width - pad * 2 - spacing * (columns - 1)) / columns;
        return GridView.builder(
          padding: EdgeInsets.fromLTRB(pad, 0, pad, 24),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: spacing,
            crossAxisSpacing: spacing,
            mainAxisExtent: productGridExtent(context, tileWidth),
          ),
          itemCount: visible.length,
          itemBuilder: (context, i) {
            final p = visible[i];
            return ProductCard(
              product: p,
              thumbUrl: storage.publicUrl(p.thumbPath),
              outOfStockLabel: l10n.outOfStock,
              lowStockLabel: l10n.lowStock,
              stockLabel: p.isUnit ? l10n.singleUnit : l10n.leftCount(p.qty),
              cartQty: cartQty[p.id] ?? 0,
              onTap: () => _addToCart(context, p),
            );
          },
        );
      },
    );
  }
}

class _SellListRow extends StatelessWidget {
  const _SellListRow({
    required this.product,
    required this.thumbUrl,
    required this.categoryName,
    required this.compact,
    required this.outOfStockLabel,
    required this.lowStockLabel,
    required this.stockText,
    required this.cartQty,
    required this.onTap,
  });

  final Product product;
  final String? thumbUrl;
  final String? categoryName;
  final bool compact;
  final String outOfStockLabel;
  final String lowStockLabel;
  final String stockText;
  final int cartQty;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final shop = context.shopColors;
    final selected = cartQty > 0;
    final thumbSize = compact ? 48.0 : 60.0;

    final badge = product.isOutOfStock
        ? (outOfStockLabel, StatusTone.danger)
        : product.isLowStock
        ? (lowStockLabel, StatusTone.warning)
        : null;

    final meta = [
      if (categoryName != null && categoryName!.isNotEmpty) categoryName!,
      if (product.compatibleModels?.isNotEmpty == true)
        product.compatibleModels!,
      stockText,
    ].join(' · ');

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? ShopTokens.md : 20,
          vertical: compact ? 10 : ShopTokens.md,
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
              child: Container(
                width: thumbSize,
                height: thumbSize,
                decoration: BoxDecoration(
                  border: Border.all(color: colors.outlineVariant),
                  borderRadius: BorderRadius.circular(
                    ShopTokens.radiusControl,
                  ),
                ),
                child: ProductImage(url: thumbUrl, iconSize: compact ? 20 : 24),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.titleMedium,
                      ),
                      if (badge != null)
                        StatusBadge(label: badge.$1, tone: badge.$2),
                    ],
                  ),
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: ShopTokens.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  formatMoney(product.salePrice),
                  style: ShopTheme.mono(
                    context,
                    size: 14,
                    weight: FontWeight.w600,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                if (selected)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '×$cartQty',
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.onPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                else
                  Icon(
                    Icons.add_circle_outline,
                    size: 22,
                    color: product.isOutOfStock
                        ? colors.onSurfaceVariant
                        : shop.success,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CartBar extends StatelessWidget {
  const _CartBar({
    required this.label,
    required this.checkoutLabel,
    required this.onTap,
  });

  final String label;
  final String checkoutLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.primary,
      child: SafeArea(
        top: false,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Icon(
                    Icons.shopping_cart_outlined,
                    size: 20,
                    color: colors.onPrimary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelLarge?.copyWith(
                        color: colors.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    checkoutLabel,
                    style: context.texts.labelMedium?.copyWith(
                      color: colors.onPrimary,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(Icons.arrow_forward, size: 18, color: colors.onPrimary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
