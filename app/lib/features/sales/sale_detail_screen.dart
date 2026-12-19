import 'package:flutter/material.dart';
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
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/theme_toggle_button.dart';
import 'admin_sales_providers.dart';
import 'sales_providers.dart';

/// Detail of one sale. Employees see their own sale read-only; the admin
/// also sees buying price + profit, who sold it, and can cancel the sale.
class SaleDetailScreen extends ConsumerWidget {
  const SaleDetailScreen({
    super.key,
    required this.saleId,
    this.admin = false,
  });

  final String saleId;
  final bool admin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final detailAsync = ref.watch(saleDetailProvider(saleId));

    return Scaffold(
      backgroundColor: context.colors.surface,
      body: Column(
        children: [
          ContextualHeader(
            title: l10n.saleDetailTitle,
            backLabel: l10n.backLabel,
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(admin ? '/sales' : '/my-sales');
              }
            },
            trailing: const ThemeToggleButton(compact: true),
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
                    error is StateError && error.message == 'sale_not_found';
                return ErrorState(
                  title: notFound ? l10n.saleNotFound : l10n.somethingWentWrong,
                  message: notFound ? null : friendlyError(error, l10n),
                  onRetry: notFound
                      ? null
                      : () => ref.invalidate(saleDetailProvider(saleId)),
                  retryLabel: l10n.tryAgain,
                );
              },
              data: (sale) =>
                  SaleDetailBody(sale: sale, admin: admin),
            ),
          ),
        ],
      ),
    );
  }
}

/// Scrollable content of a sale detail; reused in the wide split views.
class SaleDetailBody extends ConsumerWidget {
  const SaleDetailBody({
    super.key,
    required this.sale,
    this.embedded = false,
    this.admin = false,
  });

  final SaleDetail sale;
  final bool embedded;
  final bool admin;

  Future<void> _cancelSale(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _CancelSaleDialog(sale: sale),
    );
    if (reason == null || !context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.saleCancelled)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final shop = context.shopColors;
    final totalUnits = sale.lines.fold<int>(0, (sum, l) => sum + l.qty);
    final showAdminCosts = admin && sale.hasCosts;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatShopDateTime(sale.createdAt),
                    style: embedded
                        ? context.texts.titleMedium
                        : context.texts.headlineMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sale.paymentMethodName,
                    style: context.texts.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  if (admin && sale.soldByName.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      '${l10n.soldByLabel}: ${sale.soldByName}',
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (sale.onCredit)
                  StatusBadge(
                    label: l10n.onUdhaarBadge,
                    tone: StatusTone.warning,
                  ),
                if (sale.voided)
                  StatusBadge(
                    label: l10n.moveSaleVoid,
                    tone: StatusTone.danger,
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: ShopTokens.lg),
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  ShopTokens.lg,
                  ShopTokens.md,
                  ShopTokens.lg,
                  ShopTokens.sm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.itemsSold,
                        style: context.texts.titleMedium,
                      ),
                    ),
                    Text(
                      l10n.itemsSoldUnits(totalUnits),
                      style: context.texts.labelSmall,
                    ),
                  ],
                ),
              ),
              for (final line in sale.lines)
                _LineRow(line: line, showCosts: showAdminCosts),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: ShopTokens.lg,
                  vertical: ShopTokens.md,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.totalPaid,
                        style: context.texts.titleMedium,
                      ),
                    ),
                    PriceText(sale.total, size: 18, weight: FontWeight.w700),
                  ],
                ),
              ),
              if (showAdminCosts) ...[
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: ShopTokens.lg,
                    vertical: ShopTokens.md,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.saleTotalProfit,
                          style: context.texts.titleMedium,
                        ),
                      ),
                      Text(
                        formatMoney(sale.totalProfit),
                        style: ShopTheme.mono(
                          context,
                          size: 16,
                          weight: FontWeight.w700,
                          color: shop.success,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: ShopTokens.md),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(ShopTokens.lg),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(
                      ShopTokens.radiusControl,
                    ),
                  ),
                  child: Icon(
                    _paymentIcon(sale.paymentMethodName),
                    size: 20,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(width: ShopTokens.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sale.paymentMethodName,
                        style: context.texts.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sale.onCredit
                            ? l10n.onUdhaarBadge
                            : l10n.paidAtCounter,
                        style: context.texts.labelSmall,
                      ),
                    ],
                  ),
                ),
                PriceText(sale.total, size: 15, weight: FontWeight.w600),
              ],
            ),
          ),
        ),
        if (sale.customerName?.isNotEmpty == true ||
            sale.customerPhone?.isNotEmpty == true) ...[
          const SizedBox(height: ShopTokens.md),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(ShopTokens.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.customerLabel, style: context.texts.labelSmall),
                  const SizedBox(height: 4),
                  if (sale.customerName?.isNotEmpty == true)
                    Text(sale.customerName!, style: context.texts.bodyLarge),
                  if (sale.customerPhone?.isNotEmpty == true)
                    Text(
                      sale.customerPhone!,
                      style: context.texts.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  if (admin && sale.customerId != null) ...[
                    const SizedBox(height: ShopTokens.sm),
                    TextButton.icon(
                      onPressed: () =>
                          context.push('/udhaar/${sale.customerId}'),
                      icon: const Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 18,
                      ),
                      label: Text(l10n.viewUdhaar),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
        if (sale.note?.isNotEmpty == true) ...[
          const SizedBox(height: ShopTokens.md),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(ShopTokens.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.notesLabel, style: context.texts.labelSmall),
                  const SizedBox(height: 4),
                  Text(sale.note!, style: context.texts.bodyLarge),
                ],
              ),
            ),
          ),
        ],
        if (sale.voided) ...[
          const SizedBox(height: ShopTokens.md),
          Container(
            padding: const EdgeInsets.all(ShopTokens.md),
            decoration: BoxDecoration(
              color: colors.errorContainer,
              borderRadius: BorderRadius.circular(ShopTokens.radiusCard),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.cancel_outlined,
                  size: 18,
                  color: colors.onErrorContainer,
                ),
                const SizedBox(width: ShopTokens.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.moveSaleVoid,
                        style: context.texts.labelLarge?.copyWith(
                          color: colors.onErrorContainer,
                        ),
                      ),
                      if ((sale.voidReason ?? '').trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          l10n.cancelledBecause(sale.voidReason!.trim()),
                          style: context.texts.bodyMedium?.copyWith(
                            color: colors.onErrorContainer,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        if (!admin) ...[
          const SizedBox(height: ShopTokens.md),
          Container(
            padding: const EdgeInsets.all(ShopTokens.md),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(ShopTokens.radiusCard),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 18, color: shop.success),
                const SizedBox(width: ShopTokens.sm),
                Expanded(
                  child: Text(
                    l10n.saleFixNotice,
                    style: context.texts.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (admin && !sale.voided) ...[
          const SizedBox(height: ShopTokens.lg),
          SizedBox(
            height: ShopTokens.tapTarget,
            child: OutlinedButton.icon(
              onPressed: () => _cancelSale(context, ref, l10n),
              icon: const Icon(Icons.cancel_outlined, size: 18),
              label: Text(l10n.cancelSaleButton),
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.error,
                side: BorderSide(color: colors.outlineVariant),
              ),
            ),
          ),
        ],
      ],
    );

    if (embedded) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(ShopTokens.lg),
        child: content,
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        ShopTokens.page,
        ShopTokens.md,
        ShopTokens.page,
        ShopTokens.section,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: content,
        ),
      ),
    );
  }
}

class _CancelSaleDialog extends ConsumerStatefulWidget {
  const _CancelSaleDialog({required this.sale});

  final SaleDetail sale;

  @override
  ConsumerState<_CancelSaleDialog> createState() => _CancelSaleDialogState();
}

class _CancelSaleDialogState extends ConsumerState<_CancelSaleDialog> {
  final _reason = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final reason = _reason.text.trim();
    if (reason.isEmpty) {
      setState(() => _error = l10n.cancelSaleReasonRequired);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(adminSalesControllerProvider.notifier)
          .cancelSale(widget.sale.id, reason);
      if (!mounted) return;
      Navigator.of(context).pop(reason);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = friendlyError(e, l10n);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return AlertDialog(
      title: Text(l10n.cancelSaleTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.cancelSaleBody, style: context.texts.bodyMedium),
          const SizedBox(height: ShopTokens.md),
          TextField(
            controller: _reason,
            enabled: !_busy,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.cancelSaleReasonLabel,
              errorText: _error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancelSaleKeep),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colors.error,
            foregroundColor: colors.onError,
          ),
          onPressed: _busy ? null : _confirm,
          child: Text(
            _busy ? l10n.savingLabel : l10n.cancelSaleButton,
          ),
        ),
      ],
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

class _LineRow extends StatelessWidget {
  const _LineRow({required this.line, required this.showCosts});

  final SaleLine line;
  final bool showCosts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final shop = context.shopColors;
    final meta = [
      l10n.qtyCount(line.qty),
      if (line.listPrice != null)
        l10n.listPricePrefix(formatMoney(line.listPrice!)),
    ].join(' · ');
    final cost = line.unitCost;
    final profit = line.profit;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ShopTokens.lg,
        vertical: ShopTokens.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line.productName, style: context.texts.titleMedium),
                const SizedBox(height: 2),
                Text(
                  meta,
                  style: context.texts.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                if (showCosts && cost != null && profit != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    l10n.costProfitLine(
                      formatMoney(cost * line.qty),
                      formatMoney(profit),
                    ),
                    style: context.texts.labelSmall?.copyWith(
                      color: profit >= 0 ? shop.success : colors.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: ShopTokens.md),
          PriceText(line.qty * line.unitPrice, size: 15),
        ],
      ),
    );
  }
}
