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
import '../../shared/widgets/product_card.dart';
import '../../shared/widgets/product_image.dart';
import '../../shared/widgets/status_badge.dart';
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
  bool _grid = false;
  late bool _lowStockOnly;
  bool _outOfStockOnly = false;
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
      backgroundColor: context.colors.surface,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final compact = width < 600;
          final pad = compact ? 12.0 : ShopTokens.page;
          final all = productsAsync.value ?? const <Product>[];
          final active = all.where((p) => p.active).toList();
          final lowCount = active
              .where((p) => p.qty <= p.lowStockThreshold)
              .length;
          final outCount = active.where((p) => p.qty <= 0).length;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  pad,
                  compact ? 12 : ShopTokens.page,
                  pad,
                  compact ? 10 : ShopTokens.md,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.navStock,
                            style: compact
                                ? context.texts.headlineMedium
                                : context.texts.headlineLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.stockSummary(
                              active.length,
                              lowCount,
                              outCount,
                            ),
                            style: compact
                                ? context.texts.labelSmall
                                : context.texts.bodyMedium?.copyWith(
                                    color: context.colors.onSurfaceVariant,
                                  ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: ShopTokens.sm),
                    FilledButton.icon(
                      onPressed: () => context.push('/stock/new'),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l10n.addProduct),
                      style: compact
                          ? FilledButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              textStyle: context.texts.labelMedium,
                            )
                          : null,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: pad),
                child: Row(
                  children: [
                    Expanded(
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
                    const SizedBox(width: ShopTokens.sm),
                    _ViewToggle(
                      grid: _grid,
                      compact: compact,
                      onChanged: (g) => setState(() => _grid = g),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: ShopTokens.sm),
              SizedBox(
                height: compact ? 44 : 48,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: pad),
                  child: Row(
                    children: [
                      for (final pill in _pills(l10n, categories, compact)) ...[
                        pill,
                        SizedBox(width: compact ? 6 : ShopTokens.sm),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: ShopTokens.sm),
              Expanded(
                child: _buildContent(
                  context,
                  l10n,
                  productsAsync,
                  categories,
                  compact: compact,
                  pad: pad,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _pills(
    AppLocalizations l10n,
    List<Category> categories,
    bool compact,
  ) {
    final all = ref.watch(stockControllerProvider).value ?? const <Product>[];
    final active = all.where((p) => p.active).toList();
    final lowCount = active.where((p) => p.qty <= p.lowStockThreshold).length;
    final outCount = active.where((p) => p.qty <= 0).length;
    final hiddenCount = all.length - active.length;

    final allSelected =
        _categoryId == null &&
        !_lowStockOnly &&
        !_outOfStockOnly &&
        !_hiddenOnly;

    final pills = <Widget>[
      FilterPill(
        label: l10n.allCount(active.length),
        selected: allSelected,
        compact: compact,
        onTap: () => setState(() {
          _categoryId = null;
          _lowStockOnly = false;
          _outOfStockOnly = false;
          _hiddenOnly = false;
        }),
      ),
      FilterPill(
        label: l10n.lowCount(lowCount),
        selected: _lowStockOnly,
        compact: compact,
        onTap: () => setState(() {
          _lowStockOnly = !_lowStockOnly;
          _outOfStockOnly = false;
          _hiddenOnly = false;
          if (_lowStockOnly) _categoryId = null;
        }),
      ),
      FilterPill(
        label: l10n.outCount(outCount),
        selected: _outOfStockOnly,
        compact: compact,
        onTap: () => setState(() {
          _outOfStockOnly = !_outOfStockOnly;
          _lowStockOnly = false;
          _hiddenOnly = false;
          if (_outOfStockOnly) _categoryId = null;
        }),
      ),
      for (final c in categories)
        FilterPill(
          label: c.name,
          selected: _categoryId == c.id,
          compact: compact,
          onTap: () => setState(() {
            _categoryId = _categoryId == c.id ? null : c.id;
            _hiddenOnly = false;
          }),
        ),
      FilterPill(
        label: l10n.hiddenCount(hiddenCount),
        selected: _hiddenOnly,
        compact: compact,
        onTap: () => setState(() {
          _hiddenOnly = !_hiddenOnly;
          _lowStockOnly = false;
          _outOfStockOnly = false;
          if (_hiddenOnly) _categoryId = null;
        }),
      ),
    ];

    return pills;
  }

  Widget _buildContent(
    BuildContext context,
    AppLocalizations l10n,
    AsyncValue<List<Product>> productsAsync,
    List<Category> categories, {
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
    final visible = filterProducts(
      all,
      query: _query,
      categoryId: _categoryId,
      lowStockOnly: _lowStockOnly,
      outOfStockOnly: _outOfStockOnly,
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

    final storage = ref.read(productImageStorageProvider);
    final categoryNames = {for (final c in categories) c.id: c.name};

    if (_grid) {
      final columns = compact
          ? 2
          : (MediaQuery.sizeOf(context).width >= 1280
                ? 5
                : MediaQuery.sizeOf(context).width >= 1000
                ? 4
                : MediaQuery.sizeOf(context).width >= 760
                ? 3
                : 2);
      return GridView.builder(
        padding: EdgeInsets.fromLTRB(pad, 0, pad, 96),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisSpacing: ShopTokens.md,
          crossAxisSpacing: ShopTokens.md,
          childAspectRatio: 0.8,
        ),
        itemCount: visible.length,
        itemBuilder: (context, i) {
          final p = visible[i];
          return ProductCard(
            product: p,
            thumbUrl: storage.publicUrl(p.thumbPath),
            outOfStockLabel: l10n.outOfStock,
            lowStockLabel: l10n.lowStock,
            onTap: () => context.push('/stock/product/${p.id}'),
          );
        },
      );
    }

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(pad, 0, pad, 96),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < visible.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              _StockListRow(
                product: visible[i],
                thumbUrl: storage.publicUrl(visible[i].thumbPath),
                categoryName: categoryNames[visible[i].categoryId],
                compact: compact,
                outOfStockLabel: l10n.outOfStock,
                lowStockLabel: l10n.lowStock,
                hiddenLabel: l10n.filterHidden,
                onTap: () => context.push('/stock/product/${visible[i].id}'),
                onAddStock: () => _openAddStock(context, visible[i]),
                onEdit: () =>
                    context.push('/stock/product/${visible[i].id}/edit'),
              ),
            ],
          ],
        ),
      ),
    );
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
}

class _ViewToggle extends StatelessWidget {
  const _ViewToggle({
    required this.grid,
    required this.compact,
    required this.onChanged,
  });

  final bool grid;
  final bool compact;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;

    Widget button({
      required bool selected,
      required IconData icon,
      required String label,
      required VoidCallback onTap,
    }) {
      return Material(
        color: selected ? colors.surfaceContainerHighest : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: 40,
              minHeight: 40,
              maxHeight: 40,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: selected ? colors.primary : colors.onSurfaceVariant,
                  ),
                  if (!compact) ...[
                    const SizedBox(width: 4),
                    Text(
                      label,
                      style: context.texts.labelMedium?.copyWith(
                        color: selected
                            ? colors.primary
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(
            selected: !grid,
            icon: Icons.view_list_outlined,
            label: l10n.viewList,
            onTap: () => onChanged(false),
          ),
          button(
            selected: grid,
            icon: Icons.grid_view_outlined,
            label: l10n.viewGrid,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }
}

class _StockListRow extends StatelessWidget {
  const _StockListRow({
    required this.product,
    required this.thumbUrl,
    required this.categoryName,
    required this.compact,
    required this.outOfStockLabel,
    required this.lowStockLabel,
    required this.hiddenLabel,
    required this.onTap,
    required this.onAddStock,
    required this.onEdit,
  });

  final Product product;
  final String? thumbUrl;
  final String? categoryName;
  final bool compact;
  final String outOfStockLabel;
  final String lowStockLabel;
  final String hiddenLabel;
  final VoidCallback onTap;
  final VoidCallback onAddStock;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final shop = context.shopColors;

    final (badgeLabel, badgeTone) = !product.active
        ? (hiddenLabel, StatusTone.neutral)
        : product.isOutOfStock
        ? (outOfStockLabel, StatusTone.danger)
        : product.isLowStock
        ? (lowStockLabel, StatusTone.warning)
        : ('', StatusTone.neutral);

    final meta = [
      if (categoryName != null && categoryName!.isNotEmpty) categoryName!,
      if (product.shelfLocation?.isNotEmpty == true) product.shelfLocation!,
      if (product.compatibleModels?.isNotEmpty == true)
        product.compatibleModels!,
    ].join(' · ');

    final buying = product.costPrice == null
        ? null
        : '${l10n.buyingPriceLabel} ${formatMoney(product.costPrice!)}';

    final qtyColor = !product.active
        ? colors.onSurfaceVariant
        : product.isOutOfStock
        ? colors.error
        : product.isLowStock
        ? shop.warning
        : colors.onSurface;

    final stockText = product.isUnit
        ? l10n.singleUnit
        : l10n.leftCount(product.qty);

    final actionLabel = product.isUnit ? l10n.editButton : l10n.addStock;
    final action = OutlinedButton(
      onPressed: product.isUnit ? onEdit : onAddStock,
      style: OutlinedButton.styleFrom(
        minimumSize: Size(compact ? 0 : 48, compact ? 40 : 44),
        padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 16),
        textStyle: compact
            ? context.texts.labelMedium
            : context.texts.labelMedium,
        foregroundColor: colors.primary,
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Text(actionLabel),
    );

    final thumbSize = compact ? 44.0 : 64.0;
    final thumb = ClipRRect(
      borderRadius: BorderRadius.circular(
        compact ? ShopTokens.radiusControl : ShopTokens.radiusCard,
      ),
      child: Container(
        width: thumbSize,
        height: thumbSize,
        decoration: BoxDecoration(
          border: Border.all(color: colors.outlineVariant),
          borderRadius: BorderRadius.circular(
            compact ? ShopTokens.radiusControl : ShopTokens.radiusCard,
          ),
        ),
        child: ProductImage(url: thumbUrl, iconSize: compact ? 20 : 24),
      ),
    );

    final titleRow = Wrap(
      spacing: ShopTokens.sm,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          product.name,
          style: context.texts.titleMedium?.copyWith(
            decoration: product.active ? null : TextDecoration.lineThrough,
          ),
        ),
        if (badgeLabel.isNotEmpty)
          StatusBadge(label: badgeLabel, tone: badgeTone),
      ],
    );

    final subtitle = [
      if (meta.isNotEmpty) meta,
      if (buying != null && compact) buying,
    ].where((s) => s.isNotEmpty).join(' · ');

    if (compact) {
      return InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(ShopTokens.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  thumb,
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        titleRow,
                        if (subtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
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
                  const SizedBox(width: 8),
                  Text(
                    formatMoney(product.salePrice),
                    style: ShopTheme.mono(
                      context,
                      size: 14,
                      weight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      product.isUnit
                          ? stockText
                          : '$stockText (${l10n.warnBelowShort(product.lowStockThreshold)})',
                      style: context.texts.labelMedium?.copyWith(
                        color: qtyColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  action,
                ],
              ),
            ],
          ),
        ),
      );
    }

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            thumb,
            const SizedBox(width: ShopTokens.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  titleRow,
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: ShopTokens.lg),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  stockText,
                  style: context.texts.titleMedium?.copyWith(color: qtyColor),
                ),
                if (!product.isUnit) ...[
                  const SizedBox(height: 2),
                  Text(
                    l10n.warnBelowShort(product.lowStockThreshold),
                    style: context.texts.labelSmall,
                  ),
                ],
              ],
            ),
            const SizedBox(width: ShopTokens.xl),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatMoney(product.salePrice),
                    style: ShopTheme.mono(
                      context,
                      size: 15,
                      weight: FontWeight.w600,
                    ),
                  ),
                  if (buying != null) ...[
                    const SizedBox(height: 2),
                    Text(buying, style: context.texts.labelSmall),
                  ],
                ],
              ),
            ),
            const SizedBox(width: ShopTokens.xl),
            action,
          ],
        ),
      ),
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
