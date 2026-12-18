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
import 'sales_providers.dart';

/// Employee "My sales": today's sales for the signed-in employee, live.
class MySalesScreen extends ConsumerWidget {
  const MySalesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final salesAsync = ref.watch(mySalesControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navMySales),
        automaticallyImplyLeading: false,
      ),
      body: _body(context, ref, l10n, salesAsync),
    );
  }

  Widget _body(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    AsyncValue<List<SaleSummary>> salesAsync,
  ) {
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
    if (sales.isEmpty) {
      return EmptyState(
        title: l10n.navMySales,
        message: l10n.salesEmpty,
        icon: Icons.receipt_long_outlined,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(ShopTokens.page),
      itemCount: sales.length,
      separatorBuilder: (_, _) => const SizedBox(height: ShopTokens.sm),
      itemBuilder: (context, i) => _SaleTile(sale: sales[i]),
    );
  }
}

class _SaleTile extends StatelessWidget {
  const _SaleTile({required this.sale});

  final SaleSummary sale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final itemsPreview = sale.lines
        .map((l) => '${l.qty} × ${l.productName}')
        .join(', ');

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/my-sales/${sale.id}'),
        child: Padding(
          padding: const EdgeInsets.all(ShopTokens.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          formatShopTime(sale.createdAt),
                          style: context.texts.titleMedium,
                        ),
                        if (sale.voided) ...[
                          const SizedBox(width: ShopTokens.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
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
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${l10n.itemsCount(sale.itemCount)} · ${sale.paymentMethodName}',
                      style: context.texts.labelMedium,
                    ),
                    if (itemsPreview.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        itemsPreview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.labelSmall,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: ShopTokens.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  PriceText(
                    sale.total,
                    size: 17,
                    weight: FontWeight.w700,
                    color: sale.voided ? colors.onSurfaceVariant : null,
                  ),
                  const SizedBox(height: 4),
                  Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: colors.onSurfaceVariant,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
