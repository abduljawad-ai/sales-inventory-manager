import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/ids.dart';
import '../../core/models.dart';
import '../../core/offline_actions.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../sales/offline_sale_queue.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/filter_pill.dart';
import '../../shared/widgets/price_text.dart';
import '../../shared/widgets/v2_ui.dart';
import '../dashboard/dashboard_providers.dart';
import '../installments/emi_plan_card.dart';
import '../sales/sales_providers.dart';
import 'udhaar_providers.dart';
import '../../shared/widgets/offline_sync_widgets.dart';

/// Compact-screen customer udhaar detail (name, phone, balance, history,
/// Call and Customer paid).
class UdhaarCustomerScreen extends ConsumerWidget {
  const UdhaarCustomerScreen({super.key, required this.customerId});

  final String customerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/udhaar');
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
                title: l10n.navUdhaar,
              ),
            ),
            Expanded(child: UdhaarCustomerBody(customerId: customerId)),
          ],
        ),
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
          title: notFound
              ? l10n.udhaarCustomerNotFound
              : l10n.somethingWentWrong,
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
        final outbox =
            ref.watch(offlineOutboxProvider).value ?? OutboxState.empty;
        final pendingSales = [
          ...outbox.sales.where((s) => s.customerId == customer.id),
        ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final pendingPayments = [
          ...outbox.payments.where((p) => p.customerId == customer.id),
        ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final pendingCount = pendingSales.length + pendingPayments.length;

        final content = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            V2Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      V2Avatar(
                        name: customer.name.isEmpty
                            ? l10n.customerLabel
                            : customer.name,
                        size: 44,
                        primary: true,
                      ),
                      const SizedBox(width: 12),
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
                  const SizedBox(height: 16),
                  Text(
                    l10n.udhaarOwesLabel,
                    style: context.texts.labelMedium?.copyWith(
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
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(
                          ShopTokens.radiusControl,
                        ),
                        border: Border.all(color: colors.outlineVariant),
                      ),
                      child: Row(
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
                          const SizedBox(width: 6),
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
                    ),
                  ],
                  const SizedBox(height: 14),
                  V2Button(
                    label: owes ? l10n.udhaarCustomerPaid : l10n.udhaarPaidUp,
                    icon: Icons.payments_outlined,
                    variant: V2ButtonVariant.primary,
                    expand: true,
                    onPressed: owes
                        ? () async {
                            final saved = await showCustomerPaidSheet(
                              context,
                              customer,
                              note: customer.hasInstallments
                                  ? l10n.udhaarHasInstallmentsNote
                                  : null,
                            );
                            if (saved != null && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    saved == PaymentSheetOutcome.pending
                                        ? l10n.offlineQueuedPayment
                                        : l10n.udhaarPaymentSaved,
                                  ),
                                ),
                              );
                            }
                          }
                        : null,
                  ),
                  if (hasPhone) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: V2Button(
                            label: l10n.callButton,
                            icon: Icons.call_outlined,
                            expand: true,
                            onPressed: () =>
                                _call(context, l10n, customer.phone),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: V2Button(
                            label: l10n.udhaarWhatsAppButton,
                            icon: Icons.chat_outlined,
                            expand: true,
                            onPressed: () => _whatsApp(context, l10n, customer),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: V2Link(
                      label: l10n.customerProfileTitle,
                      onTap: () =>
                          context.push('/customers/${customer.id}'),
                    ),
                  ),
                ],
              ),
            ),
            if (ledger.plans.isNotEmpty) ...[
              const SizedBox(height: 16),
              V2SectionHeading(title: l10n.emiPlansTitle),
              const SizedBox(height: 8),
              for (final plan in ledger.plans) ...[
                EmiPlanCard(plan: plan, today: today),
                const SizedBox(height: ShopTokens.sm),
              ],
            ],
            const SizedBox(height: 16),
            V2SectionHeading(title: l10n.udhaarHistoryTitle),
            const SizedBox(height: 8),
            if (ledger.entries.isEmpty && pendingCount == 0)
              V2Card(
                child: Text(
                  l10n.udhaarNoHistory,
                  style: context.texts.bodyMedium?.copyWith(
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
                    for (final s in pendingSales) ...[
                      PendingSaleTile(sale: s),
                      const Divider(height: 1),
                    ],
                    for (final p in pendingPayments) ...[
                      PendingPaymentRow(payment: p),
                      const Divider(height: 1),
                    ],
                    for (var i = 0; i < ledger.entries.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      _LedgerRow(
                        entry: ledger.entries[i],
                        today: today,
                        onExtend:
                            ledger.entries[i].isPayment ||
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
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: content,
            ),
          ),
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

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({required this.entry, required this.today, this.onExtend});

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
                      V2Chip(
                        label: l10n.moveSaleVoid,
                        tone: V2Tone.danger,
                        dense: true,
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
                          icon: const Icon(
                            Icons.edit_calendar_outlined,
                            size: 16,
                          ),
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
    if (!requireOnline(context, ref)) return;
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
        _error = setupError(e, l10n);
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

/// Opens the "Customer paid" sheet. Returns true when a payment was saved.
/// How the payment sheet finished: saved to the server or saved on this
/// device to sync later.
enum PaymentSheetOutcome { saved, pending }

Future<PaymentSheetOutcome?> showCustomerPaidSheet(
  BuildContext context,
  UdhaarCustomer customer, {
  String? note,
}) {
  return showModalBottomSheet<PaymentSheetOutcome>(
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
          child: CustomerPaidSheet(customer: customer, note: note),
        ),
      );
    },
  );
}

class CustomerPaidSheet extends ConsumerStatefulWidget {
  const CustomerPaidSheet({super.key, required this.customer, this.note});

  final UdhaarCustomer customer;

  /// Optional plain-English note shown under the header (for example when the
  /// customer also has a monthly payment plan).
  final String? note;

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
    if (method == null) {
      setState(() => _error = l10n.paymentMethodsFailed);
      return;
    }

    // Offline pre-check uses the cached balance minus payments already waiting
    // in the outbox for this customer; the server re-checks on sync.
    final outbox = await ref.read(offlineOutboxProvider.future);
    final pendingTotal = outbox.payments
        .where((p) => p.customerId == widget.customer.id)
        .fold<double>(0, (sum, p) => sum + p.amount);
    if (amount > widget.customer.balance - pendingTotal + 0.005) {
      if (!mounted) return;
      setState(() => _error = l10n.udhaarAmountTooBig);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    final clientRef = generateClientRef();
    final note = _note.text.trim().isEmpty ? null : _note.text.trim();
    final paidDate = isoDateOnly(_paidDate);
    final offline = isDeviceOffline(ref);
    // Spec §10.3: save to the outbox first, then let the background flush make
    // it real. The same client_ref is reused on every retry.
    try {
      await ref
          .read(offlineOutboxProvider.notifier)
          .enqueuePayment(
            QueuedPayment(
              clientRef: clientRef,
              customerId: widget.customer.id,
              customerName: widget.customer.name,
              amount: amount,
              paymentMethodId: method.id,
              paymentMethodName: method.name,
              paidDate: paidDate,
              note: note,
              createdAt: DateTime.now().toUtc(),
            ),
          );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = l10n.noInternetTryAgain;
      });
      return;
    }
    if (!mounted) return;
    Navigator.of(
      context,
    ).pop(offline ? PaymentSheetOutcome.pending : PaymentSheetOutcome.saved);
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
                  if (widget.note != null) ...[
                    Container(
                      padding: const EdgeInsets.all(ShopTokens.sm),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(
                          ShopTokens.radiusControl,
                        ),
                        border: Border.all(color: colors.outlineVariant),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 16,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: ShopTokens.xs),
                          Expanded(
                            child: Text(
                              widget.note!,
                              style: context.texts.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: ShopTokens.md),
                  ],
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
