import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/price_text.dart';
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
      appBar: AppBar(title: Text(l10n.saleDetailTitle)),
      body: detailAsync.when(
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
        data: (sale) => _SaleDetailBody(sale: sale),
      ),
    );
  }
}

class _SaleDetailBody extends StatelessWidget {
  const _SaleDetailBody({required this.sale});

  final SaleDetail sale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(ShopTokens.page),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      formatShopDateTime(sale.createdAt),
                      style: context.texts.titleLarge,
                    ),
                  ),
                  if (sale.voided)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.errorContainer,
                        borderRadius: BorderRadius.circular(
                          ShopTokens.radiusPill,
                        ),
                      ),
                      child: Text(
                        l10n.moveSaleVoid,
                        style: context.texts.labelSmall?.copyWith(
                          color: colors.onErrorContainer,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: ShopTokens.xs),
              Text(
                sale.paymentMethodName,
                style: context.texts.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: ShopTokens.lg),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(ShopTokens.lg),
                  child: Column(
                    children: [
                      for (final line in sale.lines) _LineRow(line: line),
                      const Divider(height: ShopTokens.section),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.totalLabel,
                              style: context.texts.titleMedium,
                            ),
                          ),
                          PriceText(
                            sale.total,
                            size: 18,
                            weight: FontWeight.w700,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (sale.customerName?.isNotEmpty == true ||
                  sale.customerPhone?.isNotEmpty == true) ...[
                const SizedBox(height: ShopTokens.lg),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(ShopTokens.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.customerLabel,
                          style: context.texts.labelMedium,
                        ),
                        const SizedBox(height: ShopTokens.xs),
                        if (sale.customerName?.isNotEmpty == true)
                          Text(
                            sale.customerName!,
                            style: context.texts.bodyLarge,
                          ),
                        if (sale.customerPhone?.isNotEmpty == true)
                          Text(
                            sale.customerPhone!,
                            style: context.texts.bodyMedium,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              if (sale.note?.isNotEmpty == true) ...[
                const SizedBox(height: ShopTokens.lg),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(ShopTokens.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.notesLabel, style: context.texts.labelMedium),
                        const SizedBox(height: ShopTokens.xs),
                        Text(sale.note!, style: context.texts.bodyLarge),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LineRow extends StatelessWidget {
  const _LineRow({required this.line});

  final SaleLine line;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line.productName, style: context.texts.titleSmall),
                const SizedBox(height: 2),
                Text(
                  '${line.qty} × ${formatMoney(line.unitPrice)}',
                  style: context.texts.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: ShopTokens.md),
          PriceText(line.qty * line.unitPrice),
        ],
      ),
    );
  }
}
