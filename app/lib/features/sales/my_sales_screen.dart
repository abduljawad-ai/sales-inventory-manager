import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/price_text.dart';
import '../../shared/widgets/product_image.dart';
import '../../shared/widgets/status_badge.dart';
import '../inventory/inventory_providers.dart';
import 'offline_sale_queue.dart';
import 'sale_rules.dart';
import 'sale_detail_screen.dart';
import 'sales_providers.dart';

/// Employee "My sales": today's sales for the signed-in employee, live.
class MySalesScreen extends ConsumerStatefulWidget {
  const MySalesScreen({super.key});

  @override
  ConsumerState<MySalesScreen> createState() => _MySalesScreenState();
}

class _MySalesScreenState extends ConsumerState<MySalesScreen> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final salesAsync = ref.watch(mySalesControllerProvider);

    if (!salesAsync.hasValue) {
      if (salesAsync.hasError) {
        return ErrorState(
          title: l10n.somethingWentWrong,
          message: friendlyError(salesAsync.error!, l10n),
          onRetry: () => ref.read(mySalesControllerProvider.notifier).refresh(),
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

    final sales = salesAsync.requireValue;
    final queued = ref.watch(offlineQueueProvider).value ?? const <QueuedSale>[];
    if (sales.isEmpty && queued.isEmpty) {
      return EmptyState(
        title: l10n.navMySales,
        message: l10n.salesEmpty,
        icon: Icons.receipt_long_outlined,
      );
    }
    final queuedSorted = [...queued]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final storage = ref.read(productImageStorageProvider);
    final total = sales
        .where((s) => !s.voided)
        .fold<double>(0, (sum, s) => sum + s.total);

    return Scaffold(
      backgroundColor: context.colors.surface,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final compact = width < 600;
          final split = width >= 1000;
          final pad = compact ? 12.0 : ShopTokens.page;
          final selectedId =
              sales.isEmpty
              ? null
              : ((_selectedId != null &&
                        sales.any((s) => s.id == _selectedId))
                    ? _selectedId!
                    : sales.first.id);

          final header = Padding(
            padding: EdgeInsets.fromLTRB(
              pad,
              compact ? 12 : ShopTokens.page,
              pad,
              compact ? 10 : ShopTokens.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.navMySales,
                  style: compact
                      ? context.texts.headlineMedium
                      : context.texts.headlineLarge,
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.todaySalesRecorded(sales.length),
                  style: compact
                      ? context.texts.labelSmall
                      : context.texts.bodyMedium?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                ),
              ],
            ),
          );

          final summary = Padding(
            padding: EdgeInsets.symmetric(horizontal: pad),
            child: Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: EdgeInsets.all(
                  compact ? ShopTokens.md : ShopTokens.lg,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.todayTotal,
                            style: context.texts.labelSmall,
                          ),
                          const SizedBox(height: 2),
                          PriceText(
                            total,
                            size: compact ? 22 : 28,
                            weight: FontWeight.w700,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.receipt_long_outlined,
                      color: context.colors.primary,
                    ),
                  ],
                ),
              ),
            ),
          );

          final listChildren = <Widget>[
            for (final q in queuedSorted)
              _QueuedSaleRow(
                sale: q,
                compact: compact,
                onTap: () => showQueuedSaleSheet(context, q.clientRef),
              ),
            for (var i = 0; i < sales.length; i++)
              _SaleRow(
                sale: sales[i],
                thumbUrl: storage.publicUrl(
                  sales[i].lines.firstOrNull?.thumbPath,
                ),
                compact: compact,
                selected: split && sales[i].id == selectedId,
                onTap: split
                    ? () => setState(() => _selectedId = sales[i].id)
                    : () => context.push('/my-sales/${sales[i].id}'),
              ),
          ];
          final listCard = Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < listChildren.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  listChildren[i],
                ],
              ],
            ),
          );

          if (split) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                summary,
                const SizedBox(height: ShopTokens.md),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(pad, 0, pad, ShopTokens.page),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 5,
                          child: SingleChildScrollView(child: listCard),
                        ),
                        const SizedBox(width: ShopTokens.lg),
                        Expanded(
                          flex: 6,
                          child: Card(
                            margin: EdgeInsets.zero,
                            clipBehavior: Clip.antiAlias,
                            child: selectedId == null
                                ? Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(
                                        ShopTokens.lg,
                                      ),
                                      child: Text(
                                        l10n.noSalesSelected,
                                        textAlign: TextAlign.center,
                                        style: context.texts.bodyMedium?.copyWith(
                                          color: context.colors.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  )
                                : _SaleDetailPanel(saleId: selectedId),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }

          return ListView(
            padding: EdgeInsets.only(bottom: ShopTokens.section),
            children: [
              header,
              summary,
              const SizedBox(height: ShopTokens.md),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: pad),
                child: listCard,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SaleDetailPanel extends ConsumerWidget {
  const _SaleDetailPanel({required this.saleId});

  final String saleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final detailAsync = ref.watch(saleDetailProvider(saleId));
    return detailAsync.when(
      loading: () => Center(
        child: Semantics(
          label: l10n.loading,
          child: const CircularProgressIndicator(),
        ),
      ),
      error: (error, _) => ErrorState(
        title: l10n.somethingWentWrong,
        message: friendlyError(error, l10n),
        onRetry: () => ref.invalidate(saleDetailProvider(saleId)),
        retryLabel: l10n.tryAgain,
      ),
      data: (sale) => SaleDetailBody(sale: sale, embedded: true),
    );
  }
}

class _SaleRow extends StatelessWidget {
  const _SaleRow({
    required this.sale,
    required this.thumbUrl,
    required this.compact,
    required this.selected,
    required this.onTap,
  });

  final SaleSummary sale;
  final String? thumbUrl;
  final bool compact;
  final bool selected;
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
      saleCustomerName(
        customerName: sale.customerName,
        unknownLabel: l10n.unknownCustomerLabel,
      ),
      formatShopTime(sale.createdAt),
    ].join(' · ');

    return Material(
      color: selected ? colors.surfaceContainerLow : Colors.transparent,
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
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          _paymentIcon(sale.paymentMethodName),
                          size: 14,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            meta,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.texts.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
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


Future<void> showQueuedSaleSheet(BuildContext context, String clientRef) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (sheetContext) {
      final bottomInset = MediaQuery.viewInsetsOf(sheetContext).bottom;
      return Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.85,
          ),
          child: _QueuedSaleSheet(clientRef: clientRef),
        ),
      );
    },
  );
}

class _QueuedSaleRow extends StatelessWidget {
  const _QueuedSaleRow({
    required this.sale,
    required this.compact,
    required this.onTap,
  });

  final QueuedSale sale;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final shop = context.shopColors;

    final title = sale.title.isEmpty ? l10n.saleLabel : sale.title;
    final meta = [
      if (sale.paymentMethodName.isNotEmpty) sale.paymentMethodName,
      saleCustomerName(
        customerName: sale.customerName,
        unknownLabel: l10n.unknownCustomerLabel,
      ),
      formatShopTime(sale.createdAt),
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
              Container(
                width: compact ? 40 : 48,
                height: compact ? 40 : 48,
                decoration: BoxDecoration(
                  color: sale.needsFixing
                      ? colors.errorContainer
                      : shop.warningContainer,
                  borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
                ),
                child: Icon(
                  sale.needsFixing
                      ? Icons.error_outline
                      : Icons.hourglass_top_rounded,
                  size: 20,
                  color: sale.needsFixing
                      ? colors.onErrorContainer
                      : shop.onWarningContainer,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusBadge(
                          label: sale.needsFixing
                              ? l10n.needsFixing
                              : l10n.waitingForInternet,
                          tone: sale.needsFixing
                              ? StatusTone.danger
                              : StatusTone.warning,
                        ),
                        Text(
                          meta,
                          style: context.texts.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    if (sale.needsFixing) ...[
                      const SizedBox(height: 2),
                      Text(
                        queuedSaleErrorText(sale.error, l10n),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.labelSmall?.copyWith(
                          color: colors.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PriceText(sale.total, size: compact ? 13 : 15, weight: FontWeight.w600),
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

class _QueuedSaleSheet extends ConsumerStatefulWidget {
  const _QueuedSaleSheet({required this.clientRef});

  final String clientRef;

  @override
  ConsumerState<_QueuedSaleSheet> createState() => _QueuedSaleSheetState();
}

class _QueuedSaleSheetState extends ConsumerState<_QueuedSaleSheet> {
  bool _busy = false;

  Future<void> _tryNow() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(offlineQueueProvider.notifier)
          .retryOne(widget.clientRef);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    final stillThere = (ref.read(offlineQueueProvider).value ?? const [])
        .any((s) => s.clientRef == widget.clientRef);
    if (!stillThere) {
      if (context.mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).saleSaved)),
        );
      }
    }
  }

  Future<void> _remove() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.removeQueuedTitle),
        content: Text(l10n.removeQueuedBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.colors.error,
              foregroundColor: context.colors.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.removeQueuedConfirm),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await ref.read(offlineQueueProvider.notifier).remove(widget.clientRef);
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(SnackBar(content: Text(l10n.queuedSaleRemoved)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final sale = (ref.watch(offlineQueueProvider).value ?? const <QueuedSale>[])
        .where((s) => s.clientRef == widget.clientRef)
        .firstOrNull;
    if (sale == null) {
      return const SizedBox(height: 120);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ShopTokens.page,
        0,
        ShopTokens.page,
        ShopTokens.page,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    sale.title.isEmpty ? l10n.saleLabel : sale.title,
                    style: context.texts.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: l10n.closeButton,
                  icon: const Icon(Icons.close),
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: ShopTokens.sm),
            Wrap(
              spacing: ShopTokens.sm,
              runSpacing: ShopTokens.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StatusBadge(
                  label: sale.needsFixing
                      ? l10n.needsFixing
                      : l10n.waitingForInternet,
                  tone: sale.needsFixing
                      ? StatusTone.danger
                      : StatusTone.warning,
                ),
                Text(
                  '${sale.paymentMethodName} · ${formatShopDateTime(sale.createdAt)}',
                  style: context.texts.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (sale.needsFixing) ...[
              const SizedBox(height: ShopTokens.md),
              Container(
                padding: const EdgeInsets.all(ShopTokens.md),
                decoration: BoxDecoration(
                  color: colors.errorContainer,
                  borderRadius: BorderRadius.circular(
                    ShopTokens.radiusControl,
                  ),
                ),
                child: Text(
                  '${l10n.queuedSaleErrorTitle}: ${queuedSaleErrorText(sale.error, l10n)}',
                  style: context.texts.bodyMedium?.copyWith(
                    color: colors.onErrorContainer,
                  ),
                ),
              ),
            ] else ...[
              const SizedBox(height: ShopTokens.sm),
              Text(
                l10n.saleQueueRetryHint,
                style: context.texts.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: ShopTokens.md),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(ShopTokens.md),
                child: Column(
                  children: [
                    for (final item in sale.items) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${item.productName}${item.qty > 1 ? ' ×${item.qty}' : ''}',
                              style: context.texts.bodyMedium,
                            ),
                          ),
                          const SizedBox(width: ShopTokens.sm),
                          Text(
                            formatMoney(item.qty * item.unitPrice),
                            style: ShopTheme.mono(
                              context,
                              size: 13,
                              weight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      if (item != sale.items.last)
                        const Divider(height: ShopTokens.md),
                    ],
                  ],
                ),
              ),
            ),
            if ((sale.customerName ?? '').isNotEmpty ||
                (sale.customerPhone ?? '').isNotEmpty ||
                (sale.note ?? '').isNotEmpty) ...[
              const SizedBox(height: ShopTokens.md),
              Text(
                [
                  if ((sale.customerName ?? '').isNotEmpty) sale.customerName,
                  if ((sale.customerPhone ?? '').isNotEmpty) sale.customerPhone,
                  if ((sale.note ?? '').isNotEmpty) sale.note,
                ].join(' · '),
                style: context.texts.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: ShopTokens.lg),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.totalLabel,
                    style: context.texts.titleMedium,
                  ),
                ),
                PriceText(sale.total, size: 18, weight: FontWeight.w700),
              ],
            ),
            const SizedBox(height: ShopTokens.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _tryNow,
                    icon: _busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh, size: 18),
                    label: Text(l10n.tryNow),
                  ),
                ),
                const SizedBox(width: ShopTokens.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _remove,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.error,
                    ),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: Text(l10n.removeQueuedConfirm),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

IconData _paymentIcon(String name) {
  final lower = name.toLowerCase();
  if (lower.contains('cash')) return Icons.payments_outlined;
  if (lower.contains('bank')) return Icons.account_balance;
  if (lower.contains('wallet') || lower.contains('udhaar')) {
    return Icons.account_balance_wallet_outlined;
  }
  return Icons.phone_android;
}
