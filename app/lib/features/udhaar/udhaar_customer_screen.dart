import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/ids.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/filter_pill.dart';
import '../../shared/widgets/page_header.dart';
import '../../shared/widgets/price_text.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/theme_toggle_button.dart';
import '../dashboard/dashboard_providers.dart';
import '../sales/sales_providers.dart';
import 'udhaar_providers.dart';

/// Compact-screen customer udhaar detail (name, phone, balance, history,
/// Call and Customer paid).
class UdhaarCustomerScreen extends ConsumerWidget {
  const UdhaarCustomerScreen({super.key, required this.customerId});

  final String customerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: context.colors.surface,
      body: Column(
        children: [
          ContextualHeader(
            title: l10n.navUdhaar,
            backLabel: l10n.backLabel,
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/udhaar');
              }
            },
            trailing: const ThemeToggleButton(compact: true),
          ),
          Expanded(child: UdhaarCustomerBody(customerId: customerId)),
        ],
      ),
    );
  }
}

/// The customer's udhaar card + history. Used on its own screen and in the
/// wide split layout.
class UdhaarCustomerBody extends ConsumerWidget {
  const UdhaarCustomerBody({
    super.key,
    required this.customerId,
    this.embedded = false,
  });

  final String customerId;
  final bool embedded;

  Future<void> _call(
    BuildContext context,
    AppLocalizations l10n,
    String? phone,
  ) async {
    final cleaned = (phone ?? '').replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) return;
    var ok = false;
    try {
      ok = await launchUrl(Uri(scheme: 'tel', path: cleaned));
    } catch (_) {
      ok = false;
    }
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.udhaarCallFailed)));
    }
  }

  Future<void> _whatsApp(
    BuildContext context,
    AppLocalizations l10n,
    UdhaarCustomer customer,
  ) async {
    final phone = (customer.phone ?? '').trim();
    if (phone.isEmpty) return;
    var digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return;
    if (digits.startsWith('0092')) {
      digits = digits.substring(2);
    } else if (digits.startsWith('0')) {
      digits = '92${digits.substring(1)}';
    }
    final name = customer.name.trim().isEmpty
        ? l10n.customerLabel
        : customer.name.trim();
    final message = l10n.udhaarWhatsAppMessage(
      name,
      formatMoney(customer.balance),
    );
    final uri = Uri.https('wa.me', '/$digits', {'text': message});
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.udhaarWhatsAppFailed)));
    }
  }

  Future<void> _extendReminder(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    CustomerLedgerEntry entry,
  ) async {
    final saved = await showModalBottomSheet<bool>(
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
            child: _ExtendReminderSheet(entry: entry),
          ),
        );
      },
    );
    if (saved != true || !context.mounted) return;
    ref.invalidate(customerLedgerProvider(customerId));
    try {
      await ref.read(udhaarCustomersProvider.notifier).refresh();
      await ref.read(dashboardControllerProvider.notifier).refresh();
    } catch (_) {
      // Reminder is saved; a list refresh failure must not look like an error.
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.udhaarReminderSaved)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final ledgerAsync = ref.watch(customerLedgerProvider(customerId));

    return ledgerAsync.when(
      loading: () => Center(
        child: Semantics(
          label: l10n.loading,
          child: const CircularProgressIndicator(),
        ),
      ),
      error: (error, _) {
        final notFound =
            error is StateError && error.message == 'customer_not_found';
        return ErrorState(
          title: notFound ? l10n.udhaarCustomerNotFound : l10n.somethingWentWrong,
          message: notFound ? null : friendlyError(error, l10n),
          onRetry: notFound
              ? null
              : () => ref.invalidate(customerLedgerProvider(customerId)),
          retryLabel: l10n.tryAgain,
        );
      },
      data: (ledger) {
        final customer = ledger.customer;
        final colors = context.colors;
        final shop = context.shopColors;
        final owes = customer.balance > 0.005;
        final today = shopToday();
        final hasPhone = (customer.phone ?? '').trim().isNotEmpty;

        final content = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(ShopTokens.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            _initials(customer.name),
                            style: context.texts.labelLarge?.copyWith(
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(width: ShopTokens.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                customer.name.isEmpty
                                    ? l10n.customerLabel
                                    : customer.name,
                                style: context.texts.titleLarge,
                              ),
                              if (hasPhone) ...[
                                const SizedBox(height: 2),
                                Text(
                                  customer.phone!,
                                  style: context.texts.bodyMedium?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: ShopTokens.lg),
                    Text(
                      l10n.udhaarOwesLabel,
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (owes)
                      PriceText(
                        customer.balance,
                        size: 28,
                        weight: FontWeight.w700,
                        color: shop.warning,
                      )
                    else
                      Text(
                        l10n.udhaarPaidUp,
                        style: context.texts.titleLarge?.copyWith(
                          color: shop.success,
                        ),
                      ),
                    if (customer.effectiveDueDate != null) ...[
                      const SizedBox(height: ShopTokens.sm),
                      Row(
                        children: [
                          Icon(
                            Icons.event_outlined,
                            size: 16,
                            color: _dueColor(
                              context,
                              customer.effectiveDueDate!,
                              today,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '${l10n.udhaarNextDue}: '
                              '${_dueLine(l10n, customer.effectiveDueDate!, today)}',
                              style: context.texts.labelMedium?.copyWith(
                                color: _dueColor(
                                  context,
                                  customer.effectiveDueDate!,
                                  today,
                                ),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: ShopTokens.md),
                    SizedBox(
                      height: ShopTokens.tapTarget,
                      child: FilledButton.icon(
                        onPressed: owes
                            ? () async {
                                final saved = await showCustomerPaidSheet(
                                  context,
                                  customer,
                                );
                                if (saved == true && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(l10n.udhaarPaymentSaved),
                                    ),
                                  );
                                }
                              }
                            : null,
                        icon: const Icon(Icons.payments_outlined, size: 20),
                        label: Text(
                          owes
                              ? l10n.udhaarCustomerPaid
                              : l10n.udhaarPaidUp,
                        ),
                      ),
                    ),
                    if (hasPhone) ...[
                      const SizedBox(height: ShopTokens.sm),
                      Wrap(
                        spacing: ShopTokens.sm,
                        runSpacing: ShopTokens.xs,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () =>
                                _call(context, l10n, customer.phone),
                            icon: const Icon(Icons.call_outlined, size: 18),
                            label: Text(l10n.callButton),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () =>
                                _whatsApp(context, l10n, customer),
                            icon: const Icon(
                              Icons.chat_outlined,
                              size: 18,
                            ),
                            label: Text(l10n.udhaarWhatsAppButton),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: ShopTokens.sm),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () =>
                            context.push('/more/customers/${customer.id}'),
                        icon: const Icon(Icons.person_outline, size: 18),
                        label: Text(l10n.customerProfileTitle),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (ledger.plans.isNotEmpty) ...[
              const SizedBox(height: ShopTokens.lg),
              Text(l10n.emiPlansTitle, style: context.texts.titleMedium),
              const SizedBox(height: ShopTokens.sm),
              for (final plan in ledger.plans) ...[
                _EmiPlanCard(plan: plan, today: today),
                const SizedBox(height: ShopTokens.sm),
              ],
            ],
            const SizedBox(height: ShopTokens.lg),
            Text(l10n.udhaarHistoryTitle, style: context.texts.titleMedium),
            const SizedBox(height: ShopTokens.sm),
            if (ledger.entries.isEmpty)
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(ShopTokens.lg),
                  child: Text(
                    l10n.udhaarNoHistory,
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
                    for (var i = 0; i < ledger.entries.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      _LedgerRow(
                        entry: ledger.entries[i],
                        today: today,
                        onExtend: ledger.entries[i].isPayment ||
                                ledger.entries[i].voided
                            ? null
                            : () => _extendReminder(
                                context,
                                ref,
                                l10n,
                                ledger.entries[i],
                              ),
                      ),
                    ],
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
            ShopTokens.md,
            ShopTokens.md,
            ShopTokens.md,
            ShopTokens.section,
          ),
          child: content,
        );
      },
    );
  }
}

String _dueLine(AppLocalizations l10n, DateTime due, DateTime today) {
  final diff = daysBetweenDateOnly(due, today);
  final date = formatDateOnly(due);
  if (diff < 0) return '${l10n.udhaarDueOverdue} · $date';
  if (diff == 0) return '${l10n.udhaarDueToday} · $date';
  if (diff == 1) return '${l10n.udhaarDueTomorrow} · $date';
  return '${l10n.udhaarDueInDays(diff)} · $date';
}

Color _dueColor(BuildContext context, DateTime due, DateTime today) {
  final diff = daysBetweenDateOnly(due, today);
  if (diff < 0) return context.colors.error;
  if (diff == 0) return context.shopColors.warning;
  return context.colors.onSurfaceVariant;
}

String _initials(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return '?';
  final parts = trimmed.split(RegExp(r'\s+'));
  if (parts.length >= 2 && parts.last.isNotEmpty) {
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
  return trimmed.substring(0, 1).toUpperCase();
}

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({
    required this.entry,
    required this.today,
    this.onExtend,
  });

  final CustomerLedgerEntry entry;
  final DateTime today;
  final VoidCallback? onExtend;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final shop = context.shopColors;

    final itemCount = entry.itemCount;
    final title = entry.isPayment
        ? l10n.udhaarPaymentHistoryLabel
        : l10n.udhaarCreditSaleLabel;

    final detail = <String>[
      if (entry.paymentMethodName.isNotEmpty) entry.paymentMethodName,
      if (!entry.isPayment && entry.downPayment > 0)
        '${l10n.emiDownPaymentLine}: ${formatMoney(entry.downPayment)}',
      if (!entry.isPayment && itemCount > 0) l10n.itemsSoldUnits(itemCount),
      if (entry.isPayment && entry.paidDate != null)
        '${l10n.emiPaidDateLabel}: ${formatDateOnly(entry.paidDate)}',
      formatShopDateTime(entry.createdAt),
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ShopTokens.md,
        vertical: ShopTokens.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: entry.isPayment
                  ? shop.success.withValues(alpha: 0.12)
                  : colors.surfaceContainerHighest,
              shape: BoxShape.circle,
            ),
            child: Icon(
              entry.isPayment
                  ? Icons.check_circle_outline
                  : Icons.account_balance_wallet_outlined,
              size: 18,
              color: entry.isPayment ? shop.success : colors.primary,
            ),
          ),
          const SizedBox(width: ShopTokens.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: context.texts.titleMedium?.copyWith(
                          decoration: entry.voided
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                    if (entry.voided) ...[
                      const SizedBox(width: 6),
                      StatusBadge(
                        label: l10n.moveSaleVoid,
                        tone: StatusTone.danger,
                      ),
                    ],
                  ],
                ),
                if (!entry.isPayment && entry.lines.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    entry.lines
                        .map(
                          (l) =>
                              '${l.productName}${l.qty > 1 ? ' ×${l.qty}' : ''}',
                        )
                        .join(', '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.bodyMedium,
                  ),
                ],
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: context.texts.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                if ((entry.note ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    entry.note!.trim(),
                    style: context.texts.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
                if (!entry.isPayment) ...[
                  const SizedBox(height: ShopTokens.xs),
                  Wrap(
                    spacing: ShopTokens.sm,
                    runSpacing: ShopTokens.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (entry.nextReminderDate != null) ...[
                        Icon(
                          Icons.event_outlined,
                          size: 15,
                          color: _dueColor(
                            context,
                            entry.nextReminderDate!,
                            today,
                          ),
                        ),
                        Text(
                          '${l10n.reminderDateLabel}: '
                          '${_dueLine(l10n, entry.nextReminderDate!, today)}',
                          style: context.texts.labelSmall?.copyWith(
                            color: _dueColor(
                              context,
                              entry.nextReminderDate!,
                              today,
                            ),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      if (onExtend != null)
                        TextButton.icon(
                          onPressed: onExtend,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, 32),
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(Icons.edit_calendar_outlined, size: 16),
                          label: Text(l10n.udhaarExtendDate),
                        ),
                      if (!entry.voided)
                        TextButton.icon(
                          onPressed: () => context.push('/sales/${entry.id}'),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, 32),
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(Icons.open_in_new, size: 15),
                          label: Text(l10n.phoneHistoryViewSale),
                        ),
                    ],
                  ),
                  if ((entry.reminderNote ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      entry.reminderNote!.trim(),
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if (entry.reminderLogs.isNotEmpty) ...[
                    const SizedBox(height: ShopTokens.xs),
                    Container(
                      padding: const EdgeInsets.all(ShopTokens.sm),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(
                          ShopTokens.radiusControl,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.udhaarReminderHistoryTitle,
                            style: context.texts.labelMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          for (final log in entry.reminderLogs)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                [
                                  '${l10n.udhaarReminderOldDate}: '
                                      '${log.oldDate == null ? '—' : formatDateOnly(log.oldDate)}',
                                  '${l10n.udhaarReminderNewDate}: '
                                      '${formatDateOnly(log.newDate)}',
                                  if ((log.note ?? '').trim().isNotEmpty)
                                    log.note!.trim(),
                                  formatShopDateTime(log.createdAt),
                                ].join(' · '),
                                style: context.texts.labelSmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(width: ShopTokens.sm),
          Text(
            entry.isPayment
                ? '−${formatMoney(entry.amount)}'
                : formatMoney(entry.amount),
            style: ShopTheme.mono(
              context,
              size: 14,
              weight: FontWeight.w600,
              color: entry.voided
                  ? colors.onSurfaceVariant
                  : entry.isPayment
                  ? shop.success
                  : colors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmiPlanCard extends ConsumerWidget {
  const _EmiPlanCard({required this.plan, required this.today});

  final EmiPlan plan;
  final DateTime today;

  Future<void> _refreshAfterAction(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    String message,
  ) async {
    ref.invalidate(customerLedgerProvider(plan.customerId));
    try {
      await ref.read(udhaarCustomersProvider.notifier).refresh();
      await ref.read(dashboardControllerProvider.notifier).refresh();
    } catch (_) {
      // Change is saved; a list refresh failure must not look like an error.
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _editInstallment(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    Installment inst,
  ) async {
    final unpaid = plan.installments.where((i) => !i.isPaid).toList()
      ..sort((a, b) => b.seq.compareTo(a.seq));
    final isLast = unpaid.isNotEmpty && unpaid.first.id == inst.id;
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _EditInstallmentDialog(
        installment: inst,
        isLastUnpaid: isLast,
      ),
    );
    if (saved != true || !context.mounted) return;
    await _refreshAfterAction(context, ref, l10n, l10n.emiEditSaved);
  }

  Future<void> _shiftDates(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _ShiftDatesDialog(planId: plan.id),
    );
    if (saved != true || !context.mounted) return;
    await _refreshAfterAction(context, ref, l10n, l10n.emiPushDatesSaved);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final active = plan.isActive;
    final hasUnpaid = plan.installments.any((i) => !i.isPaid);

    final summary = [
      '${l10n.emiRemainingLabel}: ${formatMoney(plan.remainingBalance)}',
      '${l10n.emiPaidLabel}: ${formatMoney(plan.paidTowardPlan)}',
      if (plan.downPayment > 0)
        '${l10n.emiDownPaymentLine}: ${formatMoney(plan.downPayment)}'
            '${(plan.downPaymentMethodName ?? '').trim().isEmpty ? '' : ' (${plan.downPaymentMethodName!.trim()})'}',
      l10n.emiPaymentCount(plan.months),
    ].join(' · ');

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(ShopTokens.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    '${l10n.emiPlanTitle} · ${formatMoney(plan.totalPrice)}',
                    style: context.texts.titleSmall,
                  ),
                ),
                const SizedBox(width: ShopTokens.sm),
                StatusBadge(
                  label: plan.isCancelled
                      ? l10n.emiCancelledPlan
                      : plan.isFullyPaid
                      ? l10n.emiPlanPaidOff
                      : l10n.emiActivePlan,
                  tone: plan.isCancelled
                      ? StatusTone.danger
                      : plan.isFullyPaid
                      ? StatusTone.success
                      : StatusTone.primary,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${l10n.emiFinancedLabel}: ${formatMoney(plan.financedAmount)}',
              style: context.texts.labelSmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              summary,
              style: context.texts.labelSmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            if (plan.isCancelled) ...[
              const SizedBox(height: ShopTokens.xs),
              Text(
                l10n.emiCancelledHelp,
                style: context.texts.labelSmall?.copyWith(
                  color: colors.error,
                ),
              ),
            ],
            if (active && hasUnpaid) ...[
              const SizedBox(height: ShopTokens.xs),
              Text(
                l10n.emiPaymentAllocHint,
                style: context.texts.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: ShopTokens.sm),
            const Divider(height: 1),
            if (plan.installments.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: ShopTokens.md),
                child: Text(
                  l10n.emiEmptySchedule,
                  style: context.texts.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              )
            else
              for (final inst in plan.installments)
                _InstallmentRow(
                  plan: plan,
                  inst: inst,
                  today: today,
                  active: active,
                  onEdit: active && !inst.isPaid
                      ? () => _editInstallment(context, ref, l10n, inst)
                      : null,
                ),
            if (active && hasUnpaid) ...[
              const SizedBox(height: ShopTokens.sm),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () => _shiftDates(context, ref, l10n),
                  icon: const Icon(Icons.date_range_outlined, size: 18),
                  label: Text(l10n.emiPushDatesButton),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                  ),
                ),
              ),
            ],
            if (plan.isCancelled)
              Padding(
                padding: const EdgeInsets.only(top: ShopTokens.xs),
                child: Text(
                  l10n.emiPlanCancelledNote,
                  style: context.texts.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _InstallmentRow extends StatelessWidget {
  const _InstallmentRow({
    required this.plan,
    required this.inst,
    required this.today,
    required this.active,
    this.onEdit,
  });

  final EmiPlan plan;
  final Installment inst;
  final DateTime today;
  final bool active;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;

    final badges = <Widget>[];
    if (inst.isPaid) {
      badges.add(
        StatusBadge(label: l10n.emiPaid, tone: StatusTone.success),
      );
      final timing = inst.paidTiming;
      final diff = inst.paidDayDifference;
      if (timing == InstallmentPaidTiming.early && diff != null) {
        badges.add(
          StatusBadge(
            label: l10n.emiPaidEarlyDays(-diff),
            tone: StatusTone.primary,
          ),
        );
      } else if (timing == InstallmentPaidTiming.late && diff != null) {
        badges.add(
          StatusBadge(
            label: l10n.emiPaidLateDays(diff),
            tone: StatusTone.danger,
          ),
        );
      } else if (timing == InstallmentPaidTiming.onTime) {
        badges.add(
          StatusBadge(label: l10n.emiPaidOnTime, tone: StatusTone.success),
        );
      }
    } else {
      badges.add(
        StatusBadge(
          label: inst.isPartlyPaid ? l10n.emiPartlyPaid : l10n.emiUnpaid,
          tone: inst.isPartlyPaid ? StatusTone.warning : StatusTone.neutral,
        ),
      );
      if (active) {
        final timing = inst.timingOn(today);
        badges.add(
          StatusBadge(
            label: timing == InstallmentTiming.overdue
                ? l10n.emiOverdue
                : timing == InstallmentTiming.dueToday
                ? l10n.emiDueToday
                : l10n.emiUpcoming,
            tone: timing == InstallmentTiming.overdue
                ? StatusTone.danger
                : timing == InstallmentTiming.dueToday
                ? StatusTone.warning
                : StatusTone.neutral,
          ),
        );
      }
    }

    final paidDetail = inst.isPaid
        ? [
            if (inst.paidDate != null)
              l10n.emiPaidOnLabel(formatDateOnly(inst.paidDate)),
            formatMoney(inst.paidAmount),
          ].join(' · ')
        : inst.partlyDetailLabel(l10n);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ShopTokens.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                      l10n.emiInstallmentNumber(inst.seq),
                      style: context.texts.titleSmall,
                    ),
                    ...badges,
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${l10n.emiEditDueDateLabel}: ${formatDateOnly(inst.dueDate)}'
                  '${paidDetail.isEmpty ? '' : ' · $paidDetail'}',
                  style: context.texts.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: ShopTokens.sm),
          Text(
            formatMoney(inst.amount),
            style: ShopTheme.mono(context, size: 13, weight: FontWeight.w600),
          ),
          if (onEdit != null)
            IconButton(
              tooltip: l10n.emiEditTitle,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.edit_outlined, size: 18),
              onPressed: onEdit,
            )
          else
            const SizedBox(width: 40),
        ],
      ),
    );
  }
}

extension on Installment {
  String partlyDetailLabel(AppLocalizations l10n) {
    if (!isPartlyPaid) return '';
    return '${l10n.emiPaidLabel}: '
        '${formatMoney(paidAmount)} / ${formatMoney(amount)}';
  }
}

class _ExtendReminderSheet extends ConsumerStatefulWidget {
  const _ExtendReminderSheet({required this.entry});

  final CustomerLedgerEntry entry;

  @override
  ConsumerState<_ExtendReminderSheet> createState() =>
      _ExtendReminderSheetState();
}

class _ExtendReminderSheetState extends ConsumerState<_ExtendReminderSheet> {
  final _note = TextEditingController();
  DateTime? _newDate;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.entry.nextReminderDate;
    _newDate = existing == null || existing.isBefore(shopToday())
        ? shopToday()
        : existing;
    _note.text = widget.entry.reminderNote ?? '';
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = shopToday();
    final initial = _newDate ?? today;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.utc(today.year - 1, 1, 1),
      lastDate: DateTime.utc(today.year + 5, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _newDate = DateTime.utc(picked.year, picked.month, picked.day);
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final date = _newDate;
    if (date == null) {
      setState(() => _error = l10n.udhaarReminderDateMissing);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(udhaarRepositoryProvider)
          .extendSaleReminder(
            saleId: widget.entry.id,
            newDate: isoDateOnly(date),
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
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
    final date = _newDate;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ShopTokens.page,
        0,
        ShopTokens.md,
        ShopTokens.page,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.udhaarExtendTitle,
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
          const Divider(),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(top: ShopTokens.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.udhaarExtendNewDateLabel,
                    style: context.texts.labelLarge,
                  ),
                  const SizedBox(height: ShopTokens.xs),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _pickDate,
                    icon: const Icon(Icons.event_outlined, size: 18),
                    label: Text(formatDateOnly(date)),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      alignment: Alignment.centerLeft,
                    ),
                  ),
                  const SizedBox(height: ShopTokens.md),
                  TextField(
                    controller: _note,
                    enabled: !_busy,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: l10n.udhaarExtendNoteLabel,
                    ),
                  ),
                  if (_error != null) ...[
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
                        _error!,
                        style: context.texts.bodyMedium?.copyWith(
                          color: colors.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: ShopTokens.lg),
                  SizedBox(
                    height: ShopTokens.tapTarget,
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _submit,
                      icon: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_circle_outline, size: 20),
                      label: Text(
                        _busy ? l10n.savingLabel : l10n.udhaarExtendSave,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditInstallmentDialog extends ConsumerStatefulWidget {
  const _EditInstallmentDialog({
    required this.installment,
    required this.isLastUnpaid,
  });

  final Installment installment;
  final bool isLastUnpaid;

  @override
  ConsumerState<_EditInstallmentDialog> createState() =>
      _EditInstallmentDialogState();
}

class _EditInstallmentDialogState
    extends ConsumerState<_EditInstallmentDialog> {
  late DateTime _dueDate;
  late final TextEditingController _amount;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _dueDate = widget.installment.dueDate;
    final a = widget.installment.amount;
    _amount = TextEditingController(
      text: a == a.roundToDouble()
          ? a.toStringAsFixed(0)
          : a.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = shopToday();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.utc(today.year - 2, 1, 1),
      lastDate: DateTime.utc(today.year + 10, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dueDate = DateTime.utc(picked.year, picked.month, picked.day);
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final inst = widget.installment;
    final dateChanged = daysBetweenDateOnly(_dueDate, inst.dueDate) != 0;
    double? newAmount;
    if (!widget.isLastUnpaid) {
      final raw = _amount.text.trim().replaceAll(',', '');
      if (raw.isEmpty) {
        setState(() => _error = l10n.emiEditAmountInvalid);
        return;
      }
      final parsed = double.tryParse(raw);
      if (parsed == null || !parsed.isFinite) {
        setState(() => _error = l10n.emiEditAmountInvalid);
        return;
      }
      if (parsed <= inst.paidAmount + 0.005) {
        setState(() => _error = l10n.emiEditAmountTooSmall);
        return;
      }
      if ((parsed - inst.amount).abs() > 0.005) {
        newAmount = parsed;
      }
    }
    if (!dateChanged && newAmount == null) {
      Navigator.of(context).pop(false);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(udhaarRepositoryProvider)
          .editInstallment(
            installmentId: inst.id,
            dueDate: dateChanged ? isoDateOnly(_dueDate) : null,
            amount: newAmount,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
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
    final inst = widget.installment;
    return AlertDialog(
      title: Text(l10n.emiEditTitle),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.emiInstallmentNumber(inst.seq),
              style: context.texts.labelMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: ShopTokens.sm),
            Text(
              l10n.emiEditDueDateLabel,
              style: context.texts.labelLarge,
            ),
            const SizedBox(height: ShopTokens.xs),
            OutlinedButton.icon(
              onPressed: _busy ? null : _pickDate,
              icon: const Icon(Icons.event_outlined, size: 18),
              label: Text(formatDateOnly(_dueDate)),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 44),
                alignment: Alignment.centerLeft,
              ),
            ),
            const SizedBox(height: ShopTokens.md),
            TextField(
              controller: _amount,
              enabled: !_busy && !widget.isLastUnpaid,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: l10n.emiEditAmountLabel,
                prefixText: 'Rs ',
                helperText: widget.isLastUnpaid
                    ? l10n.emiEditLastHint
                    : l10n.emiEditAmountHelp,
                helperMaxLines: 3,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: ShopTokens.sm),
              Text(
                _error!,
                style: context.texts.bodyMedium?.copyWith(
                  color: context.colors.error,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? l10n.savingLabel : l10n.emiEditSave),
        ),
      ],
    );
  }
}

class _ShiftDatesDialog extends ConsumerStatefulWidget {
  const _ShiftDatesDialog({required this.planId});

  final String planId;

  @override
  ConsumerState<_ShiftDatesDialog> createState() => _ShiftDatesDialogState();
}

class _ShiftDatesDialogState extends ConsumerState<_ShiftDatesDialog> {
  final _days = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _days.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final raw = _days.text.trim();
    if (raw.isEmpty) {
      setState(() => _error = l10n.emiPushDaysRequired);
      return;
    }
    final days = int.tryParse(raw);
    if (days == null) {
      setState(() => _error = l10n.emiPushDaysRequired);
      return;
    }
    if (days == 0) {
      setState(() => _error = l10n.emiPushDaysZero);
      return;
    }
    if (days < -3650 || days > 3650) {
      setState(() => _error = l10n.emiPushDaysRange);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(udhaarRepositoryProvider)
          .shiftInstallmentDates(planId: widget.planId, days: days);
      if (!mounted) return;
      Navigator.of(context).pop(true);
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
    return AlertDialog(
      title: Text(l10n.emiPushDatesTitle),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _days,
              enabled: !_busy,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                signed: true,
              ),
              decoration: InputDecoration(
                labelText: l10n.emiPushDatesDaysLabel,
                helperText: l10n.emiPushDaysHelp,
                helperMaxLines: 2,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: ShopTokens.sm),
              Text(
                _error!,
                style: context.texts.bodyMedium?.copyWith(
                  color: context.colors.error,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? l10n.savingLabel : l10n.emiPushDatesSave),
        ),
      ],
    );
  }
}

/// Opens the "Customer paid" sheet. Returns true when a payment was saved.
Future<bool?> showCustomerPaidSheet(
  BuildContext context,
  UdhaarCustomer customer,
) {
  return showModalBottomSheet<bool>(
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
          child: CustomerPaidSheet(customer: customer),
        ),
      );
    },
  );
}

class CustomerPaidSheet extends ConsumerStatefulWidget {
  const CustomerPaidSheet({super.key, required this.customer});

  final UdhaarCustomer customer;

  @override
  ConsumerState<CustomerPaidSheet> createState() => _CustomerPaidSheetState();
}

class _CustomerPaidSheetState extends ConsumerState<CustomerPaidSheet> {
  late final TextEditingController _amount;
  final _note = TextEditingController();
  late DateTime _paidDate;
  String? _methodId;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final balance = widget.customer.balance;
    _amount = TextEditingController(
      text: balance == balance.roundToDouble()
          ? balance.toStringAsFixed(0)
          : balance.toStringAsFixed(2),
    );
    _paidDate = shopToday();
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  PaymentMethod? _selected(List<PaymentMethod> methods) {
    final usable = methods.where((m) => !m.isCredit).toList();
    if (usable.isEmpty) return null;
    if (_methodId != null) {
      for (final m in usable) {
        if (m.id == _methodId) return m;
      }
    }
    for (final m in usable) {
      if (m.name.toLowerCase() == 'cash') return m;
    }
    return usable.first;
  }

  Future<void> _pickPaidDate() async {
    final today = shopToday();
    final picked = await showDatePicker(
      context: context,
      initialDate: _paidDate.isAfter(today) ? today : _paidDate,
      firstDate: DateTime.utc(today.year - 2, 1, 1),
      lastDate: DateTime(today.year, today.month, today.day),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _paidDate = DateTime.utc(picked.year, picked.month, picked.day);
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final methods = ref.read(paymentMethodsProvider).value ?? const [];
    final method = _selected(methods);
    final raw = _amount.text.trim().replaceAll(',', '');
    if (raw.isEmpty) {
      setState(() => _error = l10n.udhaarAmountRequired);
      return;
    }
    final amount = double.tryParse(raw);
    if (amount == null) {
      setState(() => _error = l10n.udhaarAmountInvalid);
      return;
    }
    if (amount <= 0) {
      setState(() => _error = l10n.udhaarAmountRequired);
      return;
    }
    if (amount > widget.customer.balance + 0.005) {
      setState(() => _error = l10n.udhaarAmountTooBig);
      return;
    }
    if (method == null) {
      setState(() => _error = l10n.paymentMethodsFailed);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await ref
          .read(udhaarRepositoryProvider)
          .recordCustomerPayment(
            clientRef: generateClientRef(),
            customerId: widget.customer.id,
            amount: amount,
            paymentMethodId: method.id,
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
            paidDate: isoDateOnly(_paidDate),
          );

      ref.invalidate(customerLedgerProvider(widget.customer.id));
      try {
        await ref.read(udhaarCustomersProvider.notifier).refresh();
        await ref.read(dashboardControllerProvider.notifier).refresh();
      } catch (_) {
        // Payment is saved; a list refresh failure must not look like an error.
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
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
    final methodsAsync = ref.watch(paymentMethodsProvider);
    final methods = methodsAsync.value ?? const <PaymentMethod>[];
    final selected = _selected(methods);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ShopTokens.page,
        0,
        ShopTokens.md,
        ShopTokens.page,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.udhaarCustomerPaid,
                      style: context.texts.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${widget.customer.name} · ${l10n.udhaarOwesLabel} ${formatMoney(widget.customer.balance)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.closeButton,
                icon: const Icon(Icons.close),
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const Divider(),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(top: ShopTokens.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _amount,
                    enabled: !_busy,
                    autofocus: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.udhaarAmountLabel,
                      prefixText: 'Rs ',
                    ),
                  ),
                  const SizedBox(height: ShopTokens.md),
                  Text(
                    l10n.udhaarPaymentDateLabel,
                    style: context.texts.labelLarge,
                  ),
                  const SizedBox(height: ShopTokens.xs),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _pickPaidDate,
                    icon: const Icon(Icons.event_outlined, size: 18),
                    label: Text(formatDateOnly(_paidDate)),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      alignment: Alignment.centerLeft,
                    ),
                  ),
                  const SizedBox(height: ShopTokens.md),
                  Text(
                    l10n.paymentMethodLabel,
                    style: context.texts.labelLarge,
                  ),
                  const SizedBox(height: ShopTokens.sm),
                  if (methodsAsync.isLoading && methods.isEmpty)
                    const LinearProgressIndicator()
                  else if (methodsAsync.hasError && methods.isEmpty)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.paymentMethodsFailed,
                            style: context.texts.bodyMedium?.copyWith(
                              color: colors.error,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => ref.invalidate(paymentMethodsProvider),
                          child: Text(l10n.tryAgain),
                        ),
                      ],
                    )
                  else
                    Wrap(
                      spacing: ShopTokens.sm,
                      runSpacing: ShopTokens.sm,
                      children: [
                        for (final m in methods.where((m) => !m.isCredit))
                          FilterPill(
                            label: m.name,
                            compact: true,
                            selected: selected?.id == m.id,
                            onTap: _busy
                                ? null
                                : () => setState(() => _methodId = m.id),
                          ),
                      ],
                    ),
                  const SizedBox(height: ShopTokens.md),
                  TextField(
                    controller: _note,
                    enabled: !_busy,
                    decoration: InputDecoration(
                      labelText: l10n.udhaarPaymentNoteHint,
                    ),
                  ),
                  if (_error != null) ...[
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
                        _error!,
                        style: context.texts.bodyMedium?.copyWith(
                          color: colors.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: ShopTokens.lg),
                  SizedBox(
                    height: ShopTokens.tapTarget,
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _submit,
                      icon: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_circle_outline, size: 20),
                      label: Text(
                        _busy
                            ? l10n.savingLabel
                            : l10n.udhaarRecordPaymentPlain,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
