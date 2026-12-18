import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/formatters.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/product_card.dart';
import '../inventory/inventory_providers.dart';
import '../inventory/product_filters.dart';
import 'checkout_sheet.dart';
import 'sales_providers.dart';

/// Employee Sell tab: search, category chips, in-stock toggle, product grid,
/// cart bar and checkout sheet.
class SellScreen extends ConsumerStatefulWidget {
  const SellScreen({super.key});

  @override
  ConsumerState<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends ConsumerState<SellScreen> {
  final _searchController = TextEditingController();
  bool _inStockOnly = true;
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
      appBar: AppBar(
        title: Text(l10n.navSell),
        automaticallyImplyLeading: false,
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
                ChoiceChip(
                  label: Text(l10n.filterAll),
                  selected: _categoryId == null,
                  onSelected: (_) => setState(() => _categoryId = null),
                ),
                for (final c in categories) ...[
                  const SizedBox(width: ShopTokens.sm),
                  ChoiceChip(
                    label: Text(c.name),
                    selected: _categoryId == c.id,
                    onSelected: (_) => setState(
                      () => _categoryId = _categoryId == c.id ? null : c.id,
                    ),
                  ),
                ],
                const SizedBox(width: ShopTokens.sm),
                FilterChip(
                  label: Text(l10n.inStockToggle),
                  selected: _inStockOnly,
                  onSelected: (v) => setState(() => _inStockOnly = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: ShopTokens.sm),
          Expanded(child: _buildGrid(context, l10n, productsAsync)),
          if (!cart.isEmpty)
            _CartBar(
              label: l10n.cartBar(cart.itemCount, formatMoney(cart.total)),
              onTap: () => showCheckoutSheet(context),
            ),
        ],
      ),
    );
  }

  Widget _buildGrid(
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
            ShopTokens.lg,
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
              thumbUrl: storage.publicUrl(p.thumbPath),
              outOfStockLabel: l10n.outOfStock,
              lowStockLabel: l10n.lowStock,
              onTap: () => _addToCart(context, p),
            );
          },
        );
      },
    );
  }
}

class _CartBar extends StatelessWidget {
  const _CartBar({required this.label, required this.onTap});

  final String label;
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
            child: Center(
              child: Text(
                label,
                style: context.texts.titleMedium?.copyWith(
                  color: colors.onPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
