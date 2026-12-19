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
import '../../shared/widgets/page_header.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/theme_toggle_button.dart';
import '../inventory/inventory_providers.dart';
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
    final productsAsync = ref.watch(stockControllerProvider);

    return Scaffold(
      backgroundColor: colors.surface,
      body: Column(
        children: [
          ContextualHeader(
            title: l10n.phoneHistoryTitle,
            backLabel: l10n.backLabel,
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/more');
              }
            },
            trailing: const ThemeToggleButton(compact: true),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final pad = constraints.maxWidth < 700
                    ? 12.0
                    : ShopTokens.page;
                final all = productsAsync.value ?? const <Product>[];
                final q = _query.trim().toLowerCase();
                final phones = all
                    .where((p) => p.isUnit)
                    .where((p) {
                      if (q.isEmpty) return true;
                      return p.name.toLowerCase().contains(q) ||
                          (p.imei ?? '').toLowerCase().contains(q) ||
                          (p.brand ?? '').toLowerCase().contains(q) ||
                          (p.compatibleModels ?? '').toLowerCase().contains(q);
                    })
                    .toList();

                Widget content;
                if (!productsAsync.hasValue) {
                  if (productsAsync.hasError) {
                    content = ErrorState(
                      title: l10n.somethingWentWrong,
                      message: friendlyError(productsAsync.error!, l10n),
                      onRetry: () =>
                          ref.read(stockControllerProvider.notifier).refresh(),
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
                    onRefresh: () =>
                        ref.read(stockControllerProvider.notifier).refresh(),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        pad,
                        ShopTokens.sm,
                        pad,
                        ShopTokens.section,
                      ),
                      children: [
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 860),
                            child: Card(
                              margin: EdgeInsets.zero,
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                children: [
                                  for (var i = 0; i < phones.length; i++) ...[
                                    if (i > 0) const Divider(height: 1),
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

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        pad,
                        ShopTokens.md,
                        pad,
                        ShopTokens.sm,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 860),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextField(
                                controller: _search,
                                textInputAction: TextInputAction.search,
                                decoration: InputDecoration(
                                  hintText: l10n.phoneHistorySearchHint,
                                  prefixIcon: const Icon(Icons.search),
                                  suffixIcon: _query.isEmpty
                                      ? null
                                      : IconButton(
                                          tooltip: MaterialLocalizations.of(
                                            context,
                                          ).deleteButtonTooltip,
                                          icon: const Icon(Icons.close),
                                          onPressed: () {
                                            _search.clear();
                                            setState(() => _query = '');
                                          },
                                        ),
                                ),
                                onChanged: (v) =>
                                    setState(() => _query = v),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(child: content),
                  ],
                );
              },
            ),
          ),
        ],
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
    final hasThumb = thumbUrl != null && thumbUrl.isNotEmpty;
    return InkWell(
      onTap: () => context.push('/more/phones/${phone.id}'),
      child: Padding(
        padding: const EdgeInsets.all(ShopTokens.md),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
              child: Container(
                width: 44,
                height: 44,
                color: colors.surfaceContainer,
                child: hasThumb
                    ? Image.network(
                        thumbUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.phone_android,
                          size: 20,
                          color: colors.primary,
                        ),
                      )
                    : Icon(
                        Icons.phone_android,
                        size: 20,
                        color: colors.primary,
                      ),
              ),
            ),
            const SizedBox(width: ShopTokens.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    phone.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      (phone.imei ?? '').trim().isEmpty
                          ? l10n.phoneIdLabel
                          : phone.imei!.trim(),
                      if ((phone.brand ?? '').trim().isNotEmpty)
                        phone.brand!.trim(),
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: ShopTokens.sm),
            StatusBadge(
              label: phone.qty > 0
                  ? l10n.phoneHistoryInStock
                  : l10n.phoneHistorySoldOut,
              tone: phone.qty > 0 ? StatusTone.success : StatusTone.neutral,
            ),
            Icon(
              Icons.chevron_right,
              size: 18,
              color: colors.onSurfaceVariant,
            ),
          ],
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

    return Scaffold(
      backgroundColor: context.colors.surface,
      body: Column(
        children: [
          ContextualHeader(
            title: l10n.phoneHistoryTitle,
            backLabel: l10n.backLabel,
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/more/phones');
              }
            },
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (historyAsync.hasValue)
                  IconButton(
                    tooltip: l10n.phoneHistoryProductLink,
                    icon: const Icon(Icons.inventory_2_outlined),
                    onPressed: () =>
                        context.push('/stock/product/$productId'),
                  ),
                const ThemeToggleButton(compact: true),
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
                    error is StateError && error.message == 'product_not_found';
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
      padding: const EdgeInsets.fromLTRB(
        ShopTokens.md,
        ShopTokens.md,
        ShopTokens.md,
        ShopTokens.section,
      ),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(ShopTokens.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                p.name,
                                style: context.texts.titleLarge,
                              ),
                            ),
                            StatusBadge(
                              label: p.qty > 0
                                  ? l10n.phoneHistoryInStock
                                  : l10n.phoneHistorySoldOut,
                              tone: p.qty > 0
                                  ? StatusTone.success
                                  : StatusTone.neutral,
                            ),
                          ],
                        ),
                        const SizedBox(height: ShopTokens.sm),
                        DetailRow(
                          label: l10n.phoneIdLabel,
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(
                            (p.imei ?? '').trim().isEmpty
                                ? '—'
                                : p.imei!.trim(),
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
                ),
                const SizedBox(height: ShopTokens.lg),
                Text(
                  l10n.phoneHistoryTitle,
                  style: context.texts.titleMedium,
                ),
                const SizedBox(height: ShopTokens.sm),
                if (history.events.isEmpty)
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(ShopTokens.lg),
                      child: Text(
                        l10n.phoneHistoryNoEvents,
                        style: context.texts.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                else
                  Card(
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (var i = 0; i < history.events.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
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
                      StatusBadge(
                        label: l10n.phoneHistoryCancelledSale,
                        tone: StatusTone.danger,
                      ),
                    if (event.isSale && !event.voided)
                      StatusBadge(
                        label: l10n.phoneHistoryOpenSale,
                        tone: StatusTone.success,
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
              onPressed: () =>
                  context.push('/more/customers/${event.customerId}'),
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
    return row;
  }
}
