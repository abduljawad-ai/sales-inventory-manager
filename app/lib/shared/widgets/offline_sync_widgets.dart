import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/connectivity_provider.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../features/sales/offline_sale_queue.dart';
import '../../l10n/gen/app_localizations.dart';
import 'v2_ui.dart';

/// Small "Pending" pill shown on queued sales and payments.
class PendingTag extends StatelessWidget {
  const PendingTag({super.key, this.dense = true});

  final bool dense;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return V2Chip(
      label: l10n.offlinePendingTag,
      tone: V2Tone.warning,
      icon: Icons.schedule,
      dense: dense,
    );
  }
}

/// Warning pill shown when the server refused a queued item.
class NeedsFixingTag extends StatelessWidget {
  const NeedsFixingTag({super.key, this.dense = true});

  final bool dense;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return V2Chip(
      label: l10n.needsFixing,
      tone: V2Tone.danger,
      icon: Icons.error_outline,
      dense: dense,
    );
  }
}

/// Plain-English reason a queued item needs fixing.
String outboxEntryErrorText(OutboxEntry entry, AppLocalizations l10n) {
  return entry.isSale
      ? queuedSaleErrorText(entry.error, l10n)
      : queuedPaymentErrorText(entry.error, l10n);
}

/// Slim strip under the app bar (only while online) showing items waiting to
/// sync or needing fixing. Tapping opens the pending queue sheet.
class OfflineSyncStrip extends ConsumerWidget {
  const OfflineSyncStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final outbox = ref.watch(offlineOutboxProvider).value;
    if (outbox == null || outbox.isEmpty) return const SizedBox.shrink();
    final online = !isOfflineResults(ref.watch(connectivityProvider).value);
    if (!online) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context);
    final shop = context.shopColors;
    final colors = context.colors;
    final needsFixing = outbox.needsFixingCount;
    final pending = outbox.pendingCount;
    final hasFixing = needsFixing > 0;

    final label = hasFixing && pending == 0
        ? l10n.offlineNeedsFixingCount(needsFixing)
        : hasFixing
        ? '${l10n.offlinePendingCount(pending)} · '
              '${l10n.offlineNeedsFixingCount(needsFixing)}'
        : l10n.offlinePendingCount(pending);

    final fg = hasFixing ? colors.onErrorContainer : shop.onWarningContainer;
    final bg = hasFixing ? colors.errorContainer : shop.warningContainer;

    return Material(
      color: bg,
      child: InkWell(
        onTap: () => unawaited(showPendingQueueSheet(context)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              if (hasFixing)
                Icon(Icons.error_outline, size: 18, color: fg)
              else
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: context.texts.labelLarge?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (pending > 0)
                TextButton(
                  onPressed: () => unawaited(
                    ref.read(offlineOutboxProvider.notifier).retryAll(),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: fg,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(l10n.offlineSyncNow),
                )
              else
                Icon(Icons.chevron_right, size: 20, color: fg),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showPendingQueueSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const PendingQueueSheet(),
  );
}

/// All queued sales and payments with Retry / Remove.
class PendingQueueSheet extends ConsumerWidget {
  const PendingQueueSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final state = ref.watch(offlineOutboxProvider).value ?? OutboxState.empty;
    final entries = state.entries.reversed.toList();

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.offlinePendingQueueTitle,
                    style: context.texts.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: l10n.closeButton,
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (entries.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  l10n.offlineQueueEmpty,
                  style: context.texts.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: entries.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) => _PendingQueueRow(entry: entries[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PendingQueueRow extends ConsumerWidget {
  const _PendingQueueRow({required this.entry});

  final OutboxEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final fixing = entry.needsFixing;
    final reason = fixing ? outboxEntryErrorText(entry, l10n) : null;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(ShopTokens.radiusCard),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                entry.isSale
                    ? Icons.receipt_long_outlined
                    : Icons.payments_outlined,
                size: 18,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  entry.isSale ? l10n.saleLabel : l10n.paymentLabel,
                  style: context.texts.titleSmall,
                ),
              ),
              if (fixing) const NeedsFixingTag() else const PendingTag(),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            [
              if (entry.title.trim().isNotEmpty) entry.title.trim(),
              if ((entry.subtitle ?? '').trim().isNotEmpty)
                entry.subtitle!.trim(),
            ].join(' · '),
            style: context.texts.bodyMedium,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            '${formatMoney(entry.amount)} · '
            '${formatShopDateTime(entry.createdAt)}',
            style: context.texts.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          if (reason != null) ...[
            const SizedBox(height: 8),
            Text(
              l10n.offlineQueuedNeedsFix(reason),
              style: context.texts.bodySmall?.copyWith(color: colors.error),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: () => unawaited(
                  ref
                      .read(offlineOutboxProvider.notifier)
                      .remove(entry.clientRef),
                ),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: Text(l10n.removeItem),
              ),
              const SizedBox(width: 8),
              FilledButton.tonalIcon(
                onPressed: () => unawaited(
                  ref
                      .read(offlineOutboxProvider.notifier)
                      .retryOne(entry.clientRef),
                ),
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(l10n.offlineRetry),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One queued customer payment shown inside Udhaar / plan / customer lists.
class PendingPaymentRow extends StatelessWidget {
  const PendingPaymentRow({super.key, required this.payment});

  final QueuedPayment payment;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final shop = context.shopColors;
    final fixing = payment.needsFixing;
    final meta = [
      if (payment.paymentMethodName.trim().isNotEmpty)
        payment.paymentMethodName.trim(),
      if ((payment.paidDate ?? '').trim().isNotEmpty)
        '${l10n.emiPaidDateLabel}: ${payment.paidDate}',
      formatShopDateTime(payment.createdAt),
    ].join(' · ');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => unawaited(showPendingQueueSheet(context)),
        child: Padding(
          padding: const EdgeInsets.all(ShopTokens.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: fixing
                      ? colors.errorContainer
                      : shop.warningContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  fixing ? Icons.error_outline : Icons.schedule,
                  size: 18,
                  color: fixing
                      ? colors.onErrorContainer
                      : shop.onWarningContainer,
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
                        Text(
                          (payment.customerName ?? '').trim().isEmpty
                              ? l10n.paymentLabel
                              : payment.customerName!.trim(),
                          style: context.texts.titleSmall,
                        ),
                        if (fixing) const NeedsFixingTag() else const PendingTag(),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    if ((payment.note ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        payment.note!.trim(),
                        style: context.texts.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                    if (fixing) ...[
                      const SizedBox(height: 4),
                      Text(
                        queuedPaymentErrorText(payment.error, l10n),
                        style: context.texts.labelSmall?.copyWith(
                          color: colors.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: ShopTokens.sm),
              Text(
                formatMoney(payment.amount),
                style: context.texts.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: fixing ? colors.error : shop.warning,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One queued sale shown inside customer/profile lists.
class PendingSaleTile extends StatelessWidget {
  const PendingSaleTile({super.key, required this.sale, this.onTap});

  final QueuedSale sale;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final shop = context.shopColors;
    final fixing = sale.needsFixing;
    final meta = [
      if (sale.paymentMethodName.trim().isNotEmpty)
        sale.paymentMethodName.trim(),
      if ((sale.customerName ?? '').trim().isNotEmpty) sale.customerName!.trim(),
      formatShopDateTime(sale.createdAt),
    ].join(' · ');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap ?? () => unawaited(showPendingQueueSheet(context)),
        child: Padding(
          padding: const EdgeInsets.all(ShopTokens.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: fixing
                      ? colors.errorContainer
                      : shop.warningContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  fixing ? Icons.error_outline : Icons.hourglass_top_rounded,
                  size: 18,
                  color: fixing
                      ? colors.onErrorContainer
                      : shop.onWarningContainer,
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
                        Text(
                          sale.title.isEmpty ? l10n.saleLabel : sale.title,
                          style: context.texts.titleSmall,
                        ),
                        if (fixing) const NeedsFixingTag() else const PendingTag(),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    if ((sale.note ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        sale.note!.trim(),
                        style: context.texts.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                    if (fixing) ...[
                      const SizedBox(height: 4),
                      Text(
                        queuedSaleErrorText(sale.error, l10n),
                        style: context.texts.labelSmall?.copyWith(
                          color: colors.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: ShopTokens.sm),
              Text(
                formatMoney(sale.total),
                style: context.texts.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: fixing ? colors.error : shop.warning,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
