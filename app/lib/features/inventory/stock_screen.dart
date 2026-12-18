import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/product_card.dart';
import '../../shared/widgets/product_image.dart';
import 'inventory_providers.dart';
import 'product_filters.dart';

/// Admin Stock tab: live list/grid with search, category, low-stock and
/// hidden filters.
class StockScreen extends ConsumerStatefulWidget {
  const StockScreen({super.key, this.initialLowStock = false});

  final bool initialLowStock;

  @override
  ConsumerState<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends ConsumerState<StockScreen> {
  final _searchController = TextEditingController();
  bool _grid = true;
  late bool _lowStockOnly;
  bool _hiddenOnly = false;
  String? _categoryId;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _lowStockOnly = widget.initialLowStock;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final productsAsync = ref.watch(stockControllerProvider);
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navStock),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: _grid ? l10n.showAsList : l10n.showAsGrid,
            icon: Icon(
              _grid ? Icons.view_list_outlined : Icons.grid_view_outlined,
            ),
            onPressed: () => setState(() => _grid = !_grid),
          ),
          const SizedBox(width: ShopTokens.sm),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/stock/new'),
        icon: const Icon(Icons.add),
        label: Text(l10n.addProduct),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              ShopTokens.page,
              ShopTokens.sm,
              ShopTokens.page,
              ShopTokens.sm,
            ),
            child: TextField(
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
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: ShopTokens.page),
              children: [
                _chip(
                  label: l10n.filterAll,
                  selected: _categoryId == null && !_hiddenOnly,
                  onSelected: () => setState(() {
                    _categoryId = null;
                    _hiddenOnly = false;
                  }),
                ),
                for (final c in categories) ...[
                  const SizedBox(width: ShopTokens.sm),
                  _chip(
                    label: c.name,
                    selected: _categoryId == c.id,
                    onSelected: () => setState(() {
                      _categoryId = _categoryId == c.id ? null : c.id;
                      _hiddenOnly = false;
                    }),
                  ),
                ],
                const SizedBox(width: ShopTokens.sm),
                FilterChip(
                  label: Text(l10n.lowStock),
                  selected: _lowStockOnly,
                  onSelected: (v) => setState(() => _lowStockOnly = v),
                ),
                const SizedBox(width: ShopTokens.sm),
                FilterChip(
                  label: Text(l10n.filterHidden),
                  selected: _hiddenOnly,
                  onSelected: (v) => setState(() => _hiddenOnly = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: ShopTokens.sm),
          Expanded(child: _buildList(context, l10n, productsAsync)),
        ],
      ),
    );
  }

  Widget _chip({
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
    );
  }

  Widget _buildList(
    BuildContext context,
    AppLocalizations l10n,
    AsyncValue<List<Product>> productsAsync,
  ) {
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
    final visible = filterProducts(
      all,
      query: _query,
      categoryId: _categoryId,
      lowStockOnly: _lowStockOnly,
      hiddenOnly: _hiddenOnly,
    );

    if (all.isEmpty && !_hiddenOnly) {
      return EmptyState(
        title: l10n.navStock,
        message: l10n.stockEmpty,
        icon: Icons.inventory_2_outlined,
        action: FilledButton.icon(
          onPressed: () => context.push('/stock/new'),
          icon: const Icon(Icons.add),
          label: Text(l10n.addProduct),
        ),
      );
    }

    if (visible.isEmpty) {
      return EmptyState(title: l10n.stockNoMatches, icon: Icons.search_off);
    }

    if (_grid) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final columns = width >= 1400
              ? 6
              : width >= 1100
              ? 5
              : width >= 850
              ? 4
              : width >= 600
              ? 3
              : 2;
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(
              ShopTokens.page,
              0,
              ShopTokens.page,
              96,
            ),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: ShopTokens.md,
              crossAxisSpacing: ShopTokens.md,
              childAspectRatio: 0.68,
            ),
            itemCount: visible.length,
            itemBuilder: (context, i) {
              final p = visible[i];
              return ProductCard(
                product: p,
                thumbUrl: ref
                    .read(productImageStorageProvider)
                    .publicUrl(p.thumbPath),
                outOfStockLabel: l10n.outOfStock,
                lowStockLabel: l10n.lowStock,
                onTap: () => context.push('/stock/product/${p.id}'),
              );
            },
          );
        },
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        ShopTokens.page,
        0,
        ShopTokens.page,
        96,
      ),
      itemCount: visible.length,
      separatorBuilder: (_, _) => const SizedBox(height: ShopTokens.sm),
      itemBuilder: (context, i) {
        final p = visible[i];
        return _StockListRow(
          product: p,
          thumbUrl: ref
              .read(productImageStorageProvider)
              .publicUrl(p.thumbPath),
          outOfStockLabel: l10n.outOfStock,
          lowStockLabel: l10n.lowStock,
          hiddenLabel: l10n.filterHidden,
          inStockLabel: l10n.inStockCount(p.qty),
          onTap: () => context.push('/stock/product/${p.id}'),
        );
      },
    );
  }
}

class _StockListRow extends StatelessWidget {
  const _StockListRow({
    required this.product,
    required this.thumbUrl,
    required this.outOfStockLabel,
    required this.lowStockLabel,
    required this.hiddenLabel,
    required this.inStockLabel,
    required this.onTap,
  });

  final Product product;
  final String? thumbUrl;
  final String outOfStockLabel;
  final String lowStockLabel;
  final String hiddenLabel;
  final String inStockLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final shop = context.shopColors;
    final badge = !product.active
        ? (hiddenLabel, colors.surfaceContainerHighest, colors.onSurfaceVariant)
        : product.isOutOfStock
        ? (outOfStockLabel, colors.errorContainer, colors.onErrorContainer)
        : product.isLowStock
        ? (lowStockLabel, shop.warningContainer, shop.onWarningContainer)
        : null;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(ShopTokens.md),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: ProductImage(url: thumbUrl, iconSize: 24),
                ),
              ),
              const SizedBox(width: ShopTokens.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: ShopTokens.sm,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(inStockLabel, style: context.texts.labelSmall),
                        if (badge != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: badge.$2,
                              borderRadius: BorderRadius.circular(
                                ShopTokens.radiusPill,
                              ),
                            ),
                            child: Text(
                              badge.$1,
                              style: context.texts.labelSmall?.copyWith(
                                color: badge.$3,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: ShopTokens.sm),
              Text(
                formatMoney(product.salePrice),
                style: ShopTheme.mono(
                  context,
                  size: 15,
                  weight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
