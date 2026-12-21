import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/detail_row.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/v2_ui.dart';
import '../inventory/inventory_providers.dart';
import 'phone_fields.dart';
import 'phone_providers.dart';

/// Admin phone history: search phones by IMEI, or open one phone's full
/// purchase / sale timeline.
class PhoneHistoryScreen extends ConsumerWidget {
  const PhoneHistoryScreen({super.key, this.productId});

  final String? productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (productId != null) {
      return _PhoneTimelineScreen(productId: productId!);
    }
    return const _PhoneSearchScreen();
  }
}

class _PhoneSearchScreen extends ConsumerStatefulWidget {
  const _PhoneSearchScreen();

  @override
  ConsumerState<_PhoneSearchScreen> createState() => _PhoneSearchScreenState();
}

class _PhoneSearchScreenState extends ConsumerState<_PhoneSearchScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isWide = context.isWide;
    final productsAsync = ref.watch(stockControllerProvider);

    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/phones');
      }
    }

    final all = productsAsync.value ?? const <Product>[];
    final q = _query.trim().toLowerCase();
    final phones = all.where((p) => p.isUnit).where((p) {
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) ||
          (p.imei ?? '').toLowerCase().contains(q) ||
          (p.imei2 ?? '').toLowerCase().contains(q) ||
          (p.brand ?? '').toLowerCase().contains(q) ||
          (p.compatibleModels ?? '').toLowerCase().contains(q);
    }).toList();

    Widget content;
    if (!productsAsync.hasValue) {
      if (productsAsync.hasError) {
        content = ErrorState(
          title: l10n.somethingWentWrong,
          message: friendlyError(productsAsync.error!, l10n),
          onRetry: () => ref.read(stockControllerProvider.notifier).refresh(),
          retryLabel: l10n.tryAgain,
        );
      } else {
        content = Center(
          child: Semantics(
            label: l10n.loading,
            child: const CircularProgressIndicator(),
          ),
        );
      }
    } else if (phones.isEmpty) {
      content = EmptyState(
        title: l10n.phoneHistoryTitle,
        message: q.isEmpty
            ? l10n.phoneHistoryNoPhonesYet
            : l10n.phoneHistoryEmpty,
        icon: Icons.phone_android,
      );
    } else {
      content = RefreshIndicator(
        onRefresh: () => ref.read(stockControllerProvider.notifier).refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            isWide ? 16 : 12,
            4,
            isWide ? 16 : 12,
            24,
          ),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: V2Card(
                  padding: EdgeInsets.zero,
                  clip: true,
                  child: Column(
                    children: [
                      for (var i = 0; i < phones.length; i++) ...[
                        if (i > 0)
                          Divider(height: 1, color: colors.outlineVariant),
                        _PhoneRow(phone: phones[i]),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                isWide ? 16 : 12,
                isWide ? 16 : 12,
                isWide ? 16 : 12,
                0,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 860),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      V2PageHeader(
                        leading: Align(
                          alignment: Alignment.centerLeft,
                          child: V2Link(label: l10n.backLabel, onTap: goBack),
                        ),
                        title: l10n.phoneHistoryTitle,
                      ),
                      SizedBox(height: isWide ? 12 : 8),
                      V2SearchField(
                        controller: _search,
                        hint: l10n.phoneHistorySearchHint,
                        onChanged: (v) => setState(() => _query = v),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(height: isWide ? 12 : 8),
            Expanded(child: content),
          ],
        ),
      ),
    );
  }
}

class _PhoneRow extends ConsumerWidget {
  const _PhoneRow({required this.phone});

  final Product phone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final storage = ref.read(productImageStorageProvider);
    final thumbPath = phone.thumbPath?.isNotEmpty == true
        ? phone.thumbPath
        : phone.imagePath;
    final thumbUrl = storage.publicUrl(thumbPath);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.push('/phones/${phone.id}'),
        hoverColor: colors.surfaceContainerLow,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              V2Thumb(url: thumbUrl, icon: Icons.phone_android, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      phone.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        phoneImeiLine(phone).isEmpty
                            ? l10n.phoneIdLabel
                            : phoneImeiLine(phone),
                        if ((phone.brand ?? '').trim().isNotEmpty)
                          phone.brand!.trim(),
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              V2Chip(
                label: phone.qty > 0
                    ? l10n.phoneHistoryInStock
                    : l10n.phoneHistorySoldOut,
                tone: phone.qty > 0 ? V2Tone.success : V2Tone.neutral,
                dense: true,
                outlined: phone.qty <= 0,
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

class _PhoneTimelineScreen extends ConsumerWidget {
  const _PhoneTimelineScreen({required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final historyAsync = ref.watch(phoneHistoryProvider(productId));

    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/phones');
      }
    }

    return Scaffold(
      backgroundColor: context.colors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: V2PageHeader(
                leading: Align(
                  alignment: Alignment.centerLeft,
                  child: V2Link(label: l10n.backLabel, onTap: goBack),
                ),
                title: l10n.phoneHistoryTitle,
                actions: [
                  if (historyAsync.hasValue)
                    V2Button(
                      label: l10n.edit,
                      tooltip: l10n.edit,
                      icon: Icons.edit_outlined,
                      small: true,
                      onPressed: () => context.push('/phones/$productId/edit'),
                    ),
                  if (historyAsync.hasValue)
                    V2Button(
                      label: l10n.phoneHistoryProductLink,
                      icon: Icons.inventory_2_outlined,
                      small: true,
                      onPressed: () =>
                          context.push('/stock/product/$productId'),
                    ),
                ],
              ),
            ),
            Expanded(
              child: historyAsync.when(
                loading: () => Center(
                  child: Semantics(
                    label: l10n.loading,
                    child: const CircularProgressIndicator(),
                  ),
                ),
                error: (error, _) {
                  final notFound =
                      error is StateError &&
                      error.message == 'product_not_found';
                  return ErrorState(
                    title: notFound
                        ? l10n.phoneHistoryNoPhone
                        : l10n.somethingWentWrong,
                    message: notFound ? null : friendlyError(error, l10n),
                    onRetry: notFound
                        ? null
                        : () => ref.invalidate(phoneHistoryProvider(productId)),
                    retryLabel: l10n.tryAgain,
                  );
                },
                data: (history) => _TimelineBody(history: history),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineBody extends StatelessWidget {
  const _TimelineBody({required this.history});

  final PhoneHistory history;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final p = history.product;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                V2Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              p.name,
                              style: context.texts.titleMedium,
                            ),
                          ),
                          const SizedBox(width: 8),
                          V2Chip(
                            label: p.qty > 0
                                ? l10n.phoneHistoryInStock
                                : l10n.phoneHistorySoldOut,
                            tone: p.qty > 0 ? V2Tone.success : V2Tone.neutral,
                            dense: true,
                            outlined: p.qty <= 0,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      DetailRow(
                        label: l10n.phoneImei1Label,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          (p.imei ?? '').trim().isEmpty ? '—' : p.imei!.trim(),
                          style: ShopTheme.mono(context, size: 13),
                        ),
                      ),
                      DetailRow(
                        label: l10n.phoneImei2Label,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          (p.imei2 ?? '').trim().isEmpty
                              ? '—'
                              : p.imei2!.trim(),
                          style: ShopTheme.mono(context, size: 13),
                        ),
                      ),
                      if ((p.brand ?? '').trim().isNotEmpty)
                        DetailRow(
                          label: l10n.phoneHistoryBrandLabel,
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(
                            p.brand!.trim(),
                            style: context.texts.bodyMedium,
                          ),
                        ),
                      DetailRow(
                        label: l10n.conditionLabel,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          conditionLabel(l10n, p.condition),
                          style: context.texts.bodyMedium,
                        ),
                      ),
                      DetailRow(
                        label: l10n.buyingPriceLabel,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          p.costPrice == null ? '—' : formatMoney(p.costPrice!),
                          style: context.texts.bodyMedium,
                        ),
                      ),
                      DetailRow(
                        label: l10n.sellingPriceLabel,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          formatMoney(p.salePrice),
                          style: context.texts.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _SummaryPill(
                      label: l10n.phoneTotalsBought,
                      value: '${history.timesBought}',
                    ),
                    _SummaryPill(
                      label: l10n.phoneTotalsSold,
                      value: '${history.timesSold}',
                    ),
                    _SummaryPill(
                      label: l10n.phoneTotalBought,
                      value: formatMoney(history.totalBought),
                    ),
                    _SummaryPill(
                      label: l10n.phoneTotalSold,
                      value: formatMoney(history.totalSold),
                    ),
                    _SummaryPill(
                      label: l10n.phoneTotalProfit,
                      value: formatMoney(history.totalProfit),
                      valueColor: history.totalProfit >= 0
                          ? context.shopColors.success
                          : colors.error,
                    ),
                    _SummaryPill(
                      label: l10n.phoneCurrentStatus,
                      value: p.qty > 0
                          ? l10n.phoneHistoryInStock
                          : l10n.phoneHistorySoldOut,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                V2SectionHeading(title: l10n.phoneHistoryTitle),
                const SizedBox(height: 8),
                if (history.events.isEmpty)
                  V2Card(
                    child: Text(
                      l10n.phoneHistoryNoEvents,
                      style: context.texts.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  V2Card(
                    padding: EdgeInsets.zero,
                    clip: true,
                    child: Column(
                      children: [
                        for (var i = 0; i < history.events.length; i++) ...[
                          if (i > 0)
                            Divider(height: 1, color: colors.outlineVariant),
                          _EventRow(event: history.events[i]),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event});

  final PhoneHistoryEvent event;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final shop = context.shopColors;
    final isSale = event.isSale;

    final kind = event.purchaseKind ?? 'initial';
    final seller = (event.sellerName ?? '').trim();
    final String title;
    if (isSale) {
      title = l10n.phoneHistorySold(
        (event.buyerName ?? '').trim().isEmpty
            ? l10n.phoneHistoryUnknownBuyer
            : event.buyerName!.trim(),
      );
    } else if (kind == 'buyback') {
      title = l10n.phoneHistoryBoughtBack(
        seller.isEmpty ? l10n.sellerNotRecorded : seller,
      );
    } else if (kind == 'old_stock') {
      title = l10n.phoneHistoryOldStock;
    } else {
      title = l10n.phoneHistoryBought(
        seller.isEmpty ? l10n.sellerNotRecorded : seller,
      );
    }

    final details = <String>[
      if (isSale && (event.paymentMethodName ?? '').isNotEmpty)
        event.paymentMethodName!,
      if (isSale && (event.soldByName ?? '').isNotEmpty) event.soldByName!,
      if (!isSale &&
          event.purchaseKind == 'buyback' &&
          (event.note ?? '').trim().isNotEmpty)
        event.note!.trim(),
      formatShopDateTime(event.date),
    ];

    final row = Padding(
      padding: const EdgeInsets.all(ShopTokens.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: isSale
                  ? shop.success.withValues(alpha: 0.12)
                  : colors.surfaceContainerHighest,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isSale ? Icons.sell_outlined : Icons.shopping_cart_outlined,
              size: 18,
              color: isSale ? shop.success : colors.primary,
            ),
          ),
          const SizedBox(width: ShopTokens.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(title, style: context.texts.titleSmall),
                    if (event.voided)
                      V2Chip(
                        label: l10n.phoneHistoryCancelledSale,
                        tone: V2Tone.danger,
                        dense: true,
                      ),
                    if (event.isSale && !event.voided)
                      V2Chip(
                        label: l10n.phoneHistoryOpenSale,
                        tone: V2Tone.success,
                        dense: true,
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  details.join(' · '),
                  style: context.texts.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                if (isSale && event.profit != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    l10n.phoneHistoryProfit(formatMoney(event.profit!)),
                    style: context.texts.labelSmall?.copyWith(
                      color: event.profit! >= 0 ? shop.success : colors.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: ShopTokens.sm),
          Text(
            formatMoney(event.amount),
            style: ShopTheme.mono(context, size: 13, weight: FontWeight.w600),
          ),
          if ((event.customerId ?? '').isNotEmpty)
            IconButton(
              tooltip: l10n.customerProfileTitle,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 36, height: 36),
              icon: const Icon(Icons.person_outline, size: 18),
              onPressed: () => context.push('/customers/${event.customerId}'),
            ),
          if (isSale && event.saleId != null)
            IconButton(
              tooltip: l10n.phoneHistoryViewSale,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 36, height: 36),
              icon: const Icon(Icons.open_in_new, size: 18),
              onPressed: () => context.push('/sales/${event.saleId}'),
            ),
        ],
      ),
    );
    if (event.plan == null) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        Padding(
          padding: const EdgeInsets.fromLTRB(58, 0, 16, 10),
          child: _EventPlan(plan: event.plan!),
        ),
      ],
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: context.texts.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: context.texts.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _EventPlan extends StatelessWidget {
  const _EventPlan({required this.plan});

  final EmiPlan plan;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final status = plan.isCancelled
        ? l10n.emiCancelledPlan
        : plan.isFullyPaid
        ? l10n.emiPlanPaidOff
        : l10n.emiActivePlan;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.phoneHistoryPlanTitle,
            style: context.texts.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            [
              '${l10n.phoneHistoryAdvanceLabel} ${formatMoney(plan.downPayment)}',
              '${l10n.phoneHistoryFinancedLabel} ${formatMoney(plan.financedAmount)}',
              '${l10n.phoneHistoryMonthsLabel} ${plan.months}',
              '${l10n.phoneHistoryPlanStatusLabel} $status',
            ].join(' · '),
            style: context.texts.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          if (plan.installments.isNotEmpty) ...[
            const SizedBox(height: 4),
            Material(
              type: MaterialType.transparency,
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  l10n.phoneHistoryShowMonths,
                  style: context.texts.labelMedium,
                ),
                children: [
                  for (final item in plan.installments)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${l10n.installmentMonthLabel(item.seq)} · ${formatDateOnly(item.dueDate)}',
                              style: context.texts.bodySmall,
                            ),
                          ),
                          Text(
                            '${formatMoney(item.paidAmount)} / ${formatMoney(item.amount)}',
                            style: ShopTheme.mono(context, size: 12),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
