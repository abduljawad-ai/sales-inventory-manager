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
import 'sales_providers.dart';

/// Read-only detail of one sale (employee view).
class SaleDetailScreen extends ConsumerWidget {
  const SaleDetailScreen({super.key, required this.saleId});

  final String saleId;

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
                context.go('/my-sales');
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
              data: (sale) => SaleDetailBody(sale: sale),
            ),
          ),
        ],
      ),
    );
  }
}

/// Scrollable content of a sale detail; reused in the wide My sales split view.
class SaleDetailBody extends StatelessWidget {
  const SaleDetailBody({super.key, required this.sale, this.embedded = false});

  final SaleDetail sale;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final shop = context.shopColors;
    final totalUnits = sale.lines.fold<int>(0, (sum, l) => sum + l.qty);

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
                ],
              ),
            ),
            if (sale.voided)
              StatusBadge(label: l10n.moveSaleVoid, tone: StatusTone.danger),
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
              for (final line in sale.lines) _LineRow(line: line),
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
                      Text(l10n.paidAtCounter, style: context.texts.labelSmall),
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
  const _LineRow({required this.line});

  final SaleLine line;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final meta = [
      l10n.qtyCount(line.qty),
      if (line.listPrice != null)
        l10n.listPricePrefix(formatMoney(line.listPrice!)),
    ].join(' · ');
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
