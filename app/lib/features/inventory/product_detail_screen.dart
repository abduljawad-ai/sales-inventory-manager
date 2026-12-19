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
import '../../shared/widgets/page_header.dart';
import '../../shared/widgets/price_text.dart';
import '../../shared/widgets/product_image.dart';
import '../../shared/widgets/theme_toggle_button.dart';
import 'inventory_providers.dart';

/// Admin product detail: big photo, fields, stock history and stock actions.
class ProductDetailScreen extends ConsumerWidget {
  const ProductDetailScreen({super.key, required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final detailAsync = ref.watch(productDetailProvider(productId));
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];

    final wide = context.isWide;
    return Scaffold(
      backgroundColor: context.colors.surface,
      body: Column(
        children: [
          ContextualHeader(
            title: detailAsync.value?.product.name ?? l10n.navStock,
            backLabel: wide ? l10n.backToStock : l10n.backLabel,
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/stock');
              }
            },
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (detailAsync.hasValue)
                  IconButton(
                    tooltip: l10n.editButton,
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () =>
                        context.push('/stock/product/$productId/edit'),
                  ),
                const ThemeToggleButton(compact: true),
              ],
            ),
          ),
          Expanded(
            child: detailAsync.when(
              loading: () => Center(
                child: Semantics(
                  label: l10n.loading,
                  child: const CircularProgressIndicator(),
                ),
              ),
              error: (error, _) {
                final notFound =
                    error is StateError && error.message == 'product_not_found';
                return ErrorState(
                  title: notFound
                      ? l10n.productNotFound
                      : l10n.somethingWentWrong,
                  message: notFound ? null : friendlyError(error, l10n),
                  onRetry: notFound
                      ? null
                      : () => ref.invalidate(productDetailProvider(productId)),
                  retryLabel: l10n.tryAgain,
                );
              },
              data: (detail) {
                final p = detail.product;
                final storage = ref.read(productImageStorageProvider);
                final fullUrl = storage.publicUrl(
                  p.imagePath?.isNotEmpty == true ? p.imagePath : p.thumbPath,
                );
                final categoryName = categories
                    .where((c) => c.id == p.categoryId)
                    .map((c) => c.name)
                    .firstOrNull;

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    ShopTokens.page,
                    ShopTokens.sm,
                    ShopTokens.page,
                    ShopTokens.section,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 920),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!p.active) ...[
                            _HiddenNotice(message: l10n.hiddenNotice),
                            const SizedBox(height: ShopTokens.md),
                          ],
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 520),
                              child: AspectRatio(
                                aspectRatio: 4 / 3,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    ShopTokens.radiusLarge,
                                  ),
                                  child: ProductImage(
                                    url: fullUrl,
                                    iconSize: 56,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: ShopTokens.lg),
                          Text(p.name, style: context.texts.headlineMedium),
                          const SizedBox(height: ShopTokens.sm),
                          Wrap(
                            spacing: ShopTokens.md,
                            runSpacing: ShopTokens.sm,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              PriceText(
                                p.salePrice,
                                size: 24,
                                weight: FontWeight.w700,
                              ),
                              if (p.isOutOfStock)
                                _Badge(
                                  label: l10n.outOfStock,
                                  background: context.colors.errorContainer,
                                  foreground: context.colors.onErrorContainer,
                                )
                              else if (p.isLowStock)
                                _Badge(
                                  label: l10n.lowStock,
                                  background:
                                      context.shopColors.warningContainer,
                                  foreground:
                                      context.shopColors.onWarningContainer,
                                ),
                            ],
                          ),
                          const SizedBox(height: ShopTokens.lg),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(ShopTokens.lg),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (detail.costPrice != null)
                                    _InfoRow(
                                      label: l10n.buyingPriceLabel,
                                      child: PriceText(detail.costPrice!),
                                    ),
                                  _InfoRow(
                                    label: l10n.howManyLabel,
                                    child: Text(
                                      '${p.qty}',
                                      style: ShopTheme.mono(context, size: 16),
                                    ),
                                  ),
                                  if (p.isUnit)
                                    _InfoRow(
                                      label: l10n.oneUsedPhone,
                                      child: Text(
                                        p.imei?.isNotEmpty == true
                                            ? p.imei!
                                            : '—',
                                        style: ShopTheme.mono(
                                          context,
                                          size: 15,
                                        ),
                                      ),
                                    ),
                                  if (categoryName != null)
                                    _InfoRow(
                                      label: l10n.categoryLabel,
                                      child: Text(categoryName),
                                    ),
                                  if (p.brand?.isNotEmpty == true)
                                    _InfoRow(
                                      label: l10n.brandLabel,
                                      child: Text(p.brand!),
                                    ),
                                  if (p.compatibleModels?.isNotEmpty == true)
                                    _InfoRow(
                                      label: l10n.compatibleModelsLabel,
                                      child: Text(p.compatibleModels!),
                                    ),
                                  _InfoRow(
                                    label: l10n.conditionLabel,
                                    child: Text(
                                      _conditionLabel(l10n, p.condition),
                                    ),
                                  ),
                                  if (p.shelfLocation?.isNotEmpty == true)
                                    _InfoRow(
                                      label: l10n.shelfLabel,
                                      child: Text(p.shelfLocation!),
                                    ),
                                  if (p.notes?.isNotEmpty == true)
                                    _InfoRow(
                                      label: l10n.notesLabel,
                                      child: Text(p.notes!),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: ShopTokens.lg),
                          Wrap(
                            spacing: ShopTokens.md,
                            runSpacing: ShopTokens.sm,
                            children: [
                              if (p.isUnit)
                                FilledButton.icon(
                                  onPressed: () =>
                                      context.push('/more/phones/${p.id}'),
                                  icon: const Icon(Icons.history),
                                  label: Text(l10n.phoneHistoryView),
                                ),
                              if (!p.isUnit)
                                FilledButton.icon(
                                  onPressed: () => _openStockDialog(
                                    context,
                                    ref,
                                    p,
                                    fix: false,
                                  ),
                                  icon: const Icon(Icons.add_box_outlined),
                                  label: Text(l10n.addStock),
                                ),
                              OutlinedButton.icon(
                                onPressed: () => _openStockDialog(
                                  context,
                                  ref,
                                  p,
                                  fix: true,
                                ),
                                icon: const Icon(Icons.tune),
                                label: Text(l10n.fixStockCount),
                              ),
                              if (p.active)
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      _hideProduct(context, ref, p),
                                  icon: const Icon(
                                    Icons.visibility_off_outlined,
                                  ),
                                  label: Text(l10n.hideProduct),
                                )
                              else
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      _showProduct(context, ref, p),
                                  icon: const Icon(Icons.visibility_outlined),
                                  label: Text(l10n.showProduct),
                                ),
                            ],
                          ),
                          const SizedBox(height: ShopTokens.section),
                          Text(
                            l10n.stockHistory,
                            style: context.texts.titleLarge,
                          ),
                          const SizedBox(height: ShopTokens.md),
                          if (detail.movements.isEmpty)
                            Text(
                              l10n.noHistory,
                              style: context.texts.bodyMedium?.copyWith(
                                color: context.colors.onSurfaceVariant,
                              ),
                            )
                          else
                            Card(
                              child: Column(
                                children: [
                                  for (
                                    var i = 0;
                                    i < detail.movements.length;
                                    i++
                                  ) ...[
                                    if (i > 0) const Divider(),
                                    _MovementRow(
                                      movement: detail.movements[i],
                                      label: _movementLabel(
                                        l10n,
                                        detail.movements[i].reason,
                                      ),
                                      inStockLabel: l10n.inStockCount(
                                        detail.movements[i].qtyAfter,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openStockDialog(
    BuildContext context,
    WidgetRef ref,
    Product product, {
    required bool fix,
  }) async {
    final l10n = AppLocalizations.of(context);
    final done = await showDialog<bool>(
      context: context,
      builder: (_) => _StockDialog(product: product, fix: fix),
    );
    if (done == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(fix ? l10n.countFixed : l10n.stockUpdated)),
      );
    }
  }

  Future<void> _hideProduct(
    BuildContext context,
    WidgetRef ref,
    Product product,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.hideConfirmTitle),
        content: Text(l10n.hideConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.hideProduct),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref
          .read(stockRepositoryProvider)
          .setProductActive(product.id, false);
      await ref.read(stockControllerProvider.notifier).refresh();
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.productHidden)));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(e, l10n))));
      }
    }
  }

  Future<void> _showProduct(
    BuildContext context,
    WidgetRef ref,
    Product product,
  ) async {
    final l10n = AppLocalizations.of(context);
    try {
      await ref
          .read(stockRepositoryProvider)
          .setProductActive(product.id, true);
      await ref.read(stockControllerProvider.notifier).refresh();
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.productShown)));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(e, l10n))));
      }
    }
  }
}

String _conditionLabel(AppLocalizations l10n, String condition) {
  switch (condition) {
    case 'used':
      return l10n.conditionUsed;
    case 'refurbished':
      return l10n.conditionRefurbished;
    case 'new':
    default:
      return l10n.conditionNew;
  }
}

String _movementLabel(AppLocalizations l10n, String reason) {
  switch (reason) {
    case 'initial':
      return l10n.moveInitial;
    case 'restock':
      return l10n.moveRestock;
    case 'sale':
      return l10n.moveSale;
    case 'sale_void':
      return l10n.moveSaleVoid;
    case 'adjustment':
      return l10n.moveAdjustment;
    case 'damage':
      return l10n.moveDamage;
    default:
      return reason;
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 170,
            child: Text(
              label,
              style: context.texts.labelMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(ShopTokens.radiusPill),
      ),
      child: Text(
        label,
        style: context.texts.labelSmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _HiddenNotice extends StatelessWidget {
  const _HiddenNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final shop = context.shopColors;
    return Container(
      padding: const EdgeInsets.all(ShopTokens.md),
      decoration: BoxDecoration(
        color: shop.warningContainer,
        borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
      ),
      child: Row(
        children: [
          Icon(
            Icons.visibility_off_outlined,
            size: 20,
            color: shop.onWarningContainer,
          ),
          const SizedBox(width: ShopTokens.sm),
          Expanded(
            child: Text(
              message,
              style: context.texts.bodyMedium?.copyWith(
                color: shop.onWarningContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MovementRow extends StatelessWidget {
  const _MovementRow({
    required this.movement,
    required this.label,
    required this.inStockLabel,
  });

  final StockMovement movement;
  final String label;
  final String inStockLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final increase = movement.isIncrease;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ShopTokens.lg,
        vertical: ShopTokens.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            increase ? Icons.arrow_upward : Icons.arrow_downward,
            size: 18,
            color: increase ? colors.primary : colors.error,
          ),
          const SizedBox(width: ShopTokens.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: context.texts.titleSmall),
                const SizedBox(height: 2),
                Text(
                  [
                    formatShopDateTime(movement.createdAt),
                    if (movement.note?.isNotEmpty == true) movement.note!,
                  ].join(' · '),
                  style: context.texts.labelSmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: ShopTokens.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${increase ? '+' : ''}${movement.delta}',
                style: ShopTheme.mono(
                  context,
                  size: 15,
                  weight: FontWeight.w600,
                  color: increase ? colors.primary : colors.error,
                ),
              ),
              Text(inStockLabel, style: context.texts.labelSmall),
            ],
          ),
        ],
      ),
    );
  }
}

class _StockDialog extends ConsumerStatefulWidget {
  const _StockDialog({required this.product, required this.fix});

  final Product product;
  final bool fix;

  @override
  ConsumerState<_StockDialog> createState() => _StockDialogState();
}

class _StockDialogState extends ConsumerState<_StockDialog> {
  late final TextEditingController _countController;
  final _noteController = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _countController = TextEditingController(
      text: widget.fix ? '${widget.product.qty}' : '',
    );
  }

  @override
  void dispose() {
    _countController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final raw = _countController.text.trim().replaceAll(',', '');
    final n = int.tryParse(raw);

    String? error;
    int? delta;
    if (raw.isEmpty) {
      error = l10n.errQtyRequired;
    } else if (n == null) {
      error = l10n.errQtyInvalid;
    } else if (widget.fix) {
      if (n < 0) {
        error = l10n.errQtyNegative;
      } else if (widget.product.isUnit && n > 1) {
        error = l10n.errUnitMaxStock;
      } else {
        delta = n - widget.product.qty;
        if (delta == 0) {
          Navigator.pop(context, false);
          return;
        }
      }
    } else {
      if (n <= 0) {
        error = l10n.errQtyNegative;
      } else if (widget.product.isUnit && widget.product.qty + n > 1) {
        error = l10n.errUnitMaxStock;
      } else {
        delta = n;
      }
    }

    if (error != null || delta == null) {
      setState(() => _error = error ?? l10n.errQtyInvalid);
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
            delta: delta,
            reason: widget.fix ? 'adjustment' : 'restock',
            note: _noteController.text.trim().isEmpty
                ? null
                : _noteController.text.trim(),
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
      title: Text(widget.fix ? l10n.fixStockCount : l10n.addStock),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.fix ? l10n.fixStockHelp : l10n.addStockHelp),
            const SizedBox(height: ShopTokens.md),
            TextField(
              controller: _countController,
              enabled: !_busy,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: widget.fix ? l10n.howManyLabel : l10n.addStockHelp,
                errorText: _error,
              ),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: ShopTokens.md),
            TextField(
              controller: _noteController,
              enabled: !_busy,
              decoration: InputDecoration(labelText: l10n.noteOptional),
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
              : Text(widget.fix ? l10n.fixStockCount : l10n.addStock),
        ),
      ],
    );
  }
}
