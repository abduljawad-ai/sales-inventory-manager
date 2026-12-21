import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/offline_actions.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/detail_row.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/price_text.dart';
import '../../shared/widgets/product_image.dart';
import '../../shared/widgets/v2_ui.dart';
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

    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/stock');
      }
    }

    final title = detailAsync.value?.product.name ?? l10n.navStock;

    return Scaffold(
      backgroundColor: context.colors.surface,
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(wide ? 16 : 12, 12, wide ? 16 : 12, 4),
            child: V2PageHeader(
              leading: Align(
                alignment: Alignment.centerLeft,
                child: V2Link(
                  label: wide ? l10n.backToInventory : l10n.backLabel,
                  onTap: goBack,
                ),
              ),
              title: title,
              actions: [
                if (detailAsync.hasValue) ...[
                  V2Button(
                    label: l10n.editButton,
                    icon: Icons.edit_outlined,
                    small: !wide,
                    onPressed: () =>
                        context.push('/stock/product/$productId/edit'),
                  ),
                ],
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

                final infoCard = V2Card(
                  padding: EdgeInsets.zero,
                  clip: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                        child: Text(
                          l10n.itemDetailsTitle,
                          style: context.texts.titleMedium,
                        ),
                      ),
                      Divider(height: 1, color: context.colors.outlineVariant),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (detail.costPrice != null)
                              _InfoRow(
                                label: l10n.buyingPriceLabel,
                                child: PriceText(
                                  detail.costPrice!,
                                  size: 14,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            _InfoRow(
                              label: l10n.howManyLabel,
                              child: Text(
                                '${p.qty}',
                                style: ShopTheme.mono(context, size: 14),
                              ),
                            ),
                            if (p.isUnit)
                              _InfoRow(
                                label: l10n.oneUsedPhone,
                                child: Text(
                                  p.imei?.isNotEmpty == true ? p.imei! : '—',
                                  style: ShopTheme.mono(context, size: 13),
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
                              child: Text(_conditionLabel(l10n, p.condition)),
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
                    ],
                  ),
                );

                final actionsCard = V2Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (p.isUnit)
                        V2Button(
                          label: l10n.phoneHistoryView,
                          icon: Icons.history,
                          expand: true,
                          onPressed: () => context.push('/phones/${p.id}'),
                        ),
                      if (!p.isUnit)
                        V2Button(
                          label: l10n.addStock,
                          icon: Icons.add_box_outlined,
                          variant: V2ButtonVariant.primary,
                          expand: true,
                          onPressed: () =>
                              _openStockDialog(context, ref, p, fix: false),
                        ),
                      const SizedBox(height: 8),
                      V2Button(
                        label: l10n.fixStockCount,
                        icon: Icons.tune,
                        expand: true,
                        onPressed: () =>
                            _openStockDialog(context, ref, p, fix: true),
                      ),
                      const SizedBox(height: 8),
                      V2Button(
                        label: p.active ? l10n.hideProduct : l10n.showProduct,
                        icon: p.active
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        variant: V2ButtonVariant.ghost,
                        expand: true,
                        onPressed: () => p.active
                            ? _hideProduct(context, ref, p)
                            : _showProduct(context, ref, p),
                      ),
                    ],
                  ),
                );

                final historyCard = V2Card(
                  padding: EdgeInsets.zero,
                  clip: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                        child: Text(
                          l10n.stockHistory,
                          style: context.texts.titleMedium,
                        ),
                      ),
                      Divider(height: 1, color: context.colors.outlineVariant),
                      if (detail.movements.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            l10n.noHistory,
                            style: context.texts.bodySmall?.copyWith(
                              color: context.colors.onSurfaceVariant,
                            ),
                          ),
                        )
                      else
                        for (var i = 0; i < detail.movements.length; i++) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              color: context.colors.outlineVariant,
                            ),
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
                );

                final heroCard = V2Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(
                          ShopTokens.radiusControl,
                        ),
                        child: AspectRatio(
                          aspectRatio: 4 / 3,
                          child: ProductImage(url: fullUrl, iconSize: 48),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(p.name, style: context.texts.titleMedium),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          PriceText(
                            p.salePrice,
                            size: 22,
                            weight: FontWeight.w700,
                          ),
                          if (p.isOutOfStock)
                            V2Chip(
                              label: l10n.outOfStock,
                              tone: V2Tone.danger,
                              dense: true,
                            )
                          else if (p.isLowStock)
                            V2Chip(
                              label: l10n.lowStock,
                              tone: V2Tone.warning,
                              dense: true,
                            ),
                        ],
                      ),
                    ],
                  ),
                );

                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    wide ? 16 : 12,
                    8,
                    wide ? 16 : 12,
                    24,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 980),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!p.active) ...[
                            _HiddenNotice(message: l10n.hiddenNotice),
                            const SizedBox(height: 12),
                          ],
                          if (wide)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 7,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      heroCard,
                                      const SizedBox(height: 12),
                                      infoCard,
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  flex: 5,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      actionsCard,
                                      const SizedBox(height: 12),
                                      historyCard,
                                    ],
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            heroCard,
                            const SizedBox(height: 10),
                            actionsCard,
                            const SizedBox(height: 10),
                            infoCard,
                            const SizedBox(height: 10),
                            historyCard,
                          ],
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
    if (!requireOnline(context, ref)) return;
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
        ).showSnackBar(SnackBar(content: Text(setupError(e, l10n))));
      }
    }
  }

  Future<void> _showProduct(
    BuildContext context,
    WidgetRef ref,
    Product product,
  ) async {
    if (!requireOnline(context, ref)) return;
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
        ).showSnackBar(SnackBar(content: Text(setupError(e, l10n))));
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
    return DetailRow(
      label: label,
      labelWidth: 170,
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: child,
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
    if (!requireOnline(context, ref)) return;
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
          _error = setupError(e, l10n);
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
