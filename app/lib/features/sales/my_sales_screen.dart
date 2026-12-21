import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/filter_pill.dart';
import '../../shared/widgets/price_text.dart';
import '../../shared/widgets/v2_ui.dart';
import '../auth/auth_providers.dart';
import '../inventory/inventory_providers.dart';
import 'offline_sale_queue.dart';
import 'sale_rules.dart';
import 'sales_providers.dart';

enum _SalesPayFilter { all, cash, card, easypaisa, udhar }

bool _isUdhaar(SaleSummary s) {
  final n = s.paymentMethodName.toLowerCase();
  return s.onCredit || n.contains('udhar') || n.contains('credit');
}

bool _isCash(SaleSummary s) {
  if (_isUdhaar(s)) return false;
  return s.paymentMethodName.toLowerCase().contains('cash');
}

bool _isEasypaisa(SaleSummary s) {
  if (_isUdhaar(s)) return false;
  final n = s.paymentMethodName.toLowerCase();
  return n.contains('paisa') || n.contains('jazz') || n.contains('easy');
}

bool _isCard(SaleSummary s) {
  if (_isUdhaar(s) || _isCash(s) || _isEasypaisa(s)) return false;
  return s.paymentMethodName.toLowerCase().contains('card');
}

bool _matchesFilter(SaleSummary s, _SalesPayFilter f) => switch (f) {
  _SalesPayFilter.all => true,
  _SalesPayFilter.cash => _isCash(s),
  _SalesPayFilter.card => _isCard(s),
  _SalesPayFilter.easypaisa => _isEasypaisa(s),
  _SalesPayFilter.udhar => _isUdhaar(s),
};

String _saleItemsTitle(SaleSummary sale, String fallback) {
  final names = sale.lines
      .map((l) => l.qty > 1 ? '${l.productName} × ${l.qty}' : l.productName)
      .toList();
  if (names.isEmpty) return fallback;
  if (names.length <= 2) return names.join(' + ');
  return '${names.take(2).join(' + ')} +${names.length - 2}';
}

String _invoiceNo(String id) =>
    '#${id.length >= 8 ? id.substring(0, 8).toUpperCase() : id.toUpperCase()}';

/// Employee "My sales" (uiv2): today's shift KPIs, payment filters + search,
/// and the invoice list. Employees never see cost or profit here.
class MySalesScreen extends ConsumerStatefulWidget {
  const MySalesScreen({super.key});

  @override
  ConsumerState<MySalesScreen> createState() => _MySalesScreenState();
}

class _MySalesScreenState extends ConsumerState<MySalesScreen> {
  final _search = TextEditingController();
  String _query = '';
  _SalesPayFilter _filter = _SalesPayFilter.all;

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
    final salesAsync = ref.watch(mySalesControllerProvider);
    final profile = ref.watch(authProfileProvider);
    final queued =
        ref.watch(offlineOutboxProvider).value?.sales ?? const <QueuedSale>[];
    final queuedSorted = [...queued]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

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
    final active = sales.where((s) => !s.voided).toList();
    final total = active.fold<double>(0, (sum, s) => sum + s.total);
    final units = active.fold<int>(0, (sum, s) => sum + s.itemCount);
    final cash = active
        .where(_isCash)
        .fold<double>(0, (sum, s) => sum + s.total);
    final cardPaisa = active
        .where((s) => !_isCash(s) && !_isUdhaar(s))
        .fold<double>(0, (sum, s) => sum + s.total);
    final credit = active.where(_isUdhaar).toList();
    final creditTotal = credit.fold<double>(0, (sum, s) => sum + s.total);

    final q = _query.trim().toLowerCase();
    final visible = sales.where((s) {
      if (!_matchesFilter(s, _filter)) return false;
      if (q.isEmpty) return true;
      final hay = [
        _invoiceNo(s.id),
        s.customerName ?? '',
        s.paymentMethodName,
        ...s.lines.map((l) => l.productName),
      ].join(' ').toLowerCase();
      return hay.contains(q);
    }).toList();

    final name = profile?.fullName.trim().isNotEmpty == true
        ? profile!.fullName.trim()
        : l10n.employeeLabel;

    final header = V2PageHeader(
      title: l10n.navMySales,
      subtitle: l10n.mySalesSubtitle(name),
      actions: [
        V2Button(
          label: l10n.newSaleButton,
          icon: Icons.shopping_cart_outlined,
          variant: V2ButtonVariant.primary,
          small: !isWide,
          onPressed: () => context.go('/new-sale'),
        ),
      ],
    );

    final kpis = <Widget>[
      V2KpiCard(
        title: l10n.totalSalesToday,
        value: formatMoney(total),
        brand: true,
        compact: !isWide,
        icon: Icons.point_of_sale,
        footer: Text(l10n.itemsAndInvoices(units, active.length)),
      ),
      V2KpiCard(
        title: l10n.cashCollected,
        value: formatMoney(cash),
        compact: !isWide,
        icon: Icons.payments_outlined,
        tone: V2Tone.success,
        footer: Text(l10n.paidAtCounter),
      ),
      V2KpiCard(
        title: l10n.cardEasyPaisa,
        value: formatMoney(cardPaisa),
        compact: !isWide,
        icon: Icons.credit_card_outlined,
        tone: V2Tone.primary,
        footer: Text(l10n.cardEasyPaisa),
      ),
      V2KpiCard(
        title: l10n.udharBilled,
        value: formatMoney(creditTotal),
        compact: !isWide,
        icon: Icons.schedule_outlined,
        tone: V2Tone.warning,
        footer: Text(l10n.creditSalesCount(credit.length)),
      ),
    ];

    final filterLabels = <(_SalesPayFilter, String)>[
      (_SalesPayFilter.all, l10n.allPaymentsFilter),
      (_SalesPayFilter.cash, l10n.paymentCashLabel),
      (_SalesPayFilter.card, l10n.paymentCardLabel),
      (_SalesPayFilter.easypaisa, l10n.paymentEasyPaisaLabel),
      (_SalesPayFilter.udhar, l10n.paymentUdharLabel),
    ];

    final filterRow = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < filterLabels.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            FilterPill(
              label: i == 0
                  ? '${filterLabels[i].$2} (${active.length})'
                  : filterLabels[i].$2,
              compact: true,
              selected: _filter == filterLabels[i].$1,
              onTap: () => setState(() => _filter = filterLabels[i].$1),
            ),
          ],
        ],
      ),
    );
    final searchField = V2SearchField(
      controller: _search,
      hint: l10n.filterInvoiceItemCustomerHint,
      dense: true,
      onChanged: (v) => setState(() => _query = v),
    );
    final toolbar = Padding(
      padding: EdgeInsets.fromLTRB(isWide ? 16 : 12, 12, isWide ? 16 : 12, 12),
      child: isWide
          ? Row(
              children: [
                Expanded(child: filterRow),
                const SizedBox(width: 12),
                SizedBox(width: 280, child: searchField),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [filterRow, const SizedBox(height: 8), searchField],
            ),
    );

    final storage = ref.read(productImageStorageProvider);

    final rows = <Widget>[];
    for (final item in queuedSorted) {
      rows.add(
        QueuedSaleRow(
          sale: item,
          compact: !isWide,
          onTap: () => showQueuedSaleSheet(context, item.clientRef),
        ),
      );
      rows.add(Divider(height: 1, color: colors.outlineVariant));
    }
    if (isWide && visible.isNotEmpty) {
      rows.add(
        Container(
          color: colors.surfaceContainerLow,
          child: Row(
            children: [
              V2Th(l10n.colInvoice, width: 92),
              V2Th(l10n.colItems),
              V2Th(l10n.colCustomer, width: 168),
              V2Th(l10n.colTime, width: 88),
              V2Th(l10n.colPayment, width: 110),
              V2Th(l10n.colAmount, width: 108, align: TextAlign.right),
            ],
          ),
        ),
      );
      rows.add(Divider(height: 1, color: colors.outlineVariant));
    }
    for (var i = 0; i < visible.length; i++) {
      final sale = visible[i];
      final thumbUrl = storage.publicUrl(sale.lines.firstOrNull?.thumbPath);
      if (isWide) {
        rows.add(
          _MySaleRow(
            sale: sale,
            thumbUrl: thumbUrl,
            onTap: () => context.push('/my-sales/${sale.id}'),
          ),
        );
      } else {
        rows.add(
          _MySaleMobileRow(
            sale: sale,
            thumbUrl: thumbUrl,
            onTap: () => context.push('/my-sales/${sale.id}'),
          ),
        );
      }
      if (i < visible.length - 1) {
        rows.add(Divider(height: 1, color: colors.outlineVariant));
      }
    }

    final listCard = V2Card(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          toolbar,
          Divider(height: 1, color: colors.outlineVariant),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                sales.isEmpty ? l10n.salesEmpty : l10n.salesNoMatches,
                textAlign: TextAlign.center,
                style: context.texts.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else if (isWide)
            V2TableScroll(
              minWidth: 860,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: rows,
              ),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: rows,
            ),
        ],
      ),
    );

    return RefreshIndicator(
      onRefresh: () => ref.read(mySalesControllerProvider.notifier).refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          isWide ? 16 : 12,
          isWide ? 16 : 12,
          isWide ? 16 : 12,
          isWide ? 16 : 24,
        ),
        children: [
          header,
          SizedBox(height: isWide ? 16 : 10),
          V2KpiGrid(desktopColumns: 4, firstFlex: 1, children: kpis),
          SizedBox(height: isWide ? 16 : 10),
          listCard,
        ],
      ),
    );
  }
}

class _MySaleRow extends StatelessWidget {
  const _MySaleRow({
    required this.sale,
    required this.thumbUrl,
    required this.onTap,
  });

  final SaleSummary sale;
  final String? thumbUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final first = sale.lines.firstOrNull;
    final title = _saleItemsTitle(sale, l10n.saleLabel);
    final customer = saleCustomerName(
      customerName: sale.customerName,
      unknownLabel: l10n.unknownCustomerLabel,
    );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        hoverColor: colors.surfaceContainerLow,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              V2Td(
                Text(
                  _invoiceNo(sale.id),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ShopTheme.mono(
                    context,
                    size: 11,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                width: 92,
              ),
              V2Td(
                Row(
                  children: [
                    V2Thumb(
                      url: thumbUrl,
                      size: 32,
                      icon: first?.isUnit == true
                          ? Icons.smartphone
                          : Icons.build_outlined,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.texts.labelLarge?.copyWith(
                                decoration: sale.voided
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                          if (sale.voided) ...[
                            const SizedBox(width: 6),
                            V2Chip(
                              label: l10n.moveSaleVoid,
                              tone: V2Tone.danger,
                              outlined: false,
                              dense: true,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              ),
              V2Td(
                V2CellText(customer, color: colors.onSurfaceVariant),
                width: 168,
              ),
              V2Td(
                V2CellText(
                  formatShopTime(sale.createdAt),
                  color: colors.onSurfaceVariant,
                ),
                width: 88,
              ),
              V2Td(
                Align(
                  alignment: Alignment.centerLeft,
                  child: V2PayBadge(name: sale.paymentMethodName),
                ),
                width: 110,
              ),
              V2Td(
                V2CellText(
                  formatMoney(sale.total),
                  align: TextAlign.right,
                  bold: true,
                  color: sale.voided
                      ? colors.onSurfaceVariant
                      : colors.onSurface,
                ),
                width: 108,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MySaleMobileRow extends StatelessWidget {
  const _MySaleMobileRow({
    required this.sale,
    required this.thumbUrl,
    required this.onTap,
  });

  final SaleSummary sale;
  final String? thumbUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final first = sale.lines.firstOrNull;
    final title = _saleItemsTitle(sale, l10n.saleLabel);
    final customer = saleCustomerName(
      customerName: sale.customerName,
      unknownLabel: l10n.unknownCustomerLabel,
    );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              V2Thumb(
                url: thumbUrl,
                size: 38,
                icon: first?.isUnit == true
                    ? Icons.smartphone
                    : Icons.build_outlined,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelLarge?.copyWith(
                        decoration: sale.voided
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_invoiceNo(sale.id)} · $customer · ${formatShopTime(sale.createdAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelMedium?.copyWith(
                        fontSize: 11,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    V2PayBadge(name: sale.paymentMethodName),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatMoney(sale.total),
                style: context.texts.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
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

class QueuedSaleRow extends StatelessWidget {
  const QueuedSaleRow({
    super.key,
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
                        V2Chip(
                          label: sale.needsFixing
                              ? l10n.needsFixing
                              : l10n.waitingForInternet,
                          tone: sale.needsFixing
                              ? V2Tone.danger
                              : V2Tone.warning,
                          dense: true,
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
              PriceText(
                sale.total,
                size: compact ? 13 : 15,
                weight: FontWeight.w600,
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
      await ref.read(offlineOutboxProvider.notifier).retryOne(widget.clientRef);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    final stillThere = (ref.read(offlineOutboxProvider).value?.sales ?? const []).any(
      (s) => s.clientRef == widget.clientRef,
    );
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
    await ref.read(offlineOutboxProvider.notifier).remove(widget.clientRef);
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
    final sale = (ref.watch(offlineOutboxProvider).value?.sales ?? const <QueuedSale>[])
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
                V2Chip(
                  label: sale.needsFixing
                      ? l10n.needsFixing
                      : l10n.waitingForInternet,
                  tone: sale.needsFixing ? V2Tone.danger : V2Tone.warning,
                  dense: true,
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
                  borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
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
            V2Card(
              child: Padding(
                padding: EdgeInsets.zero,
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
                  child: V2Button(
                    label: l10n.tryNow,
                    icon: Icons.refresh,
                    expand: true,
                    onPressed: _busy ? null : _tryNow,
                  ),
                ),
                const SizedBox(width: ShopTokens.sm),
                Expanded(
                  child: V2Button(
                    label: l10n.removeQueuedConfirm,
                    icon: Icons.delete_outline,
                    variant: V2ButtonVariant.danger,
                    expand: true,
                    onPressed: _busy ? null : _remove,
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
