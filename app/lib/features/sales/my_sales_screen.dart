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
    if (sales.isEmpty) {
      return EmptyState(
        title: l10n.navMySales,
        message: l10n.salesEmpty,
        icon: Icons.receipt_long_outlined,
      );
    }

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
              (_selectedId != null && sales.any((s) => s.id == _selectedId))
              ? _selectedId!
              : sales.first.id;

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

          final listCard = Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < sales.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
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
                            child: _SaleDetailPanel(saleId: selectedId),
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

IconData _paymentIcon(String name) {
  final lower = name.toLowerCase();
  if (lower.contains('cash')) return Icons.payments_outlined;
  if (lower.contains('bank')) return Icons.account_balance;
  if (lower.contains('wallet') || lower.contains('udhaar')) {
    return Icons.account_balance_wallet_outlined;
  }
  return Icons.phone_android;
}
