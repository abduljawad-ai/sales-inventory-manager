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
import '../../shared/widgets/v2_ui.dart';
import '../sales/sale_rules.dart';
import 'udhaar_customer_screen.dart';
import 'udhaar_providers.dart';
import '../sales/offline_sale_queue.dart';
import '../../shared/widgets/offline_sync_widgets.dart';

/// Admin Udhaar (credits) v2: KPI tiles, credit ledger and recent repayments.
class UdhaarScreen extends ConsumerStatefulWidget {
  const UdhaarScreen({super.key});

  @override
  ConsumerState<UdhaarScreen> createState() => _UdhaarScreenState();
}

class _UdhaarScreenState extends ConsumerState<UdhaarScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  UdhaarDueFilter _dueFilter = UdhaarDueFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      await ref.read(udhaarCustomersProvider.notifier).refresh();
    } catch (_) {}
    ref.invalidate(recentRepaymentsProvider);
  }

  Future<void> _collect(UdhaarCustomer customer) async {
    final l10n = AppLocalizations.of(context);
    final combined = UdhaarCustomer(
      id: customer.id,
      name: customer.name,
      phone: customer.phone,
      balance: customer.balance + customer.installmentUnpaid,
      nextReminderDate: customer.nextReminderDate,
      installmentUnpaid: customer.installmentUnpaid,
    );
    final saved = await showCustomerPaidSheet(
      context,
      combined,
      note: customer.hasInstallments ? l10n.udhaarHasInstallmentsNote : null,
    );
    if (saved != null && mounted) {
      await _refresh();
      if (!mounted) return;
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

  Future<void> _pickCustomerAndCollect(List<UdhaarCustomer> customers) async {
    if (customers.isEmpty) return;
    final sorted = sortUdhaarByDue(customers);
    final l10n = AppLocalizations.of(context);
    final picked = await showDialog<UdhaarCustomer>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.pickCustomerTitle),
        contentPadding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final c in sorted)
                  ListTile(
                    dense: true,
                    title: Text(
                      c.name,
                      style: dialogContext.texts.labelLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      formatMoney(c.balance),
                      style: dialogContext.texts.labelMedium?.copyWith(
                        color: dialogContext.colors.onSurfaceVariant,
                      ),
                    ),
                    onTap: () => Navigator.of(dialogContext).pop(c),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancelButton),
          ),
        ],
      ),
    );
    if (picked != null && mounted) {
      await _collect(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isWide = context.isWide;
    final combinedAsync = ref.watch(udhaarCustomersProvider);
    final customersAsync = ref.watch(plainUdhaarCustomersProvider);
    final repaymentsAsync = ref.watch(recentRepaymentsProvider);

    if (!customersAsync.hasValue) {
      if (customersAsync.hasError) {
        return ErrorState(
          title: l10n.somethingWentWrong,
          message: friendlyError(customersAsync.error!, l10n),
          onRetry: _refresh,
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

    final all = customersAsync.requireValue;
    final combinedCustomers = combinedAsync.value ?? all;
    final hasAnyInstallments = combinedCustomers.any((c) => c.hasInstallments);
    final repayments = repaymentsAsync.value ?? const <RecentRepayment>[];
    final pendingPayments = [
      ...(ref.watch(offlineOutboxProvider).value?.payments ??
          const <QueuedPayment>[]),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final today = shopToday();
    final totalOwed = all.fold<double>(0, (sum, c) => sum + c.balance);

    double dueThisWeek = 0;
    double overdue = 0;
    var overdueCount = 0;
    DateTime? nextDue;
    for (final c in all) {
      final due = c.effectiveDueDate;
      if (due == null) continue;
      final days = daysBetweenDateOnly(due, today);
      if (nextDue == null || due.isBefore(nextDue)) nextDue = due;
      if (days < 0) {
        overdue += c.balance;
        overdueCount++;
      } else if (days <= 7) {
        dueThisWeek += c.balance;
      }
    }

    final todayRange = shopDayRange(DateTime.now());
    final todayPayments = repayments
        .where(
          (r) =>
              !r.createdAt.toUtc().isBefore(todayRange.from) &&
              r.createdAt.toUtc().isBefore(todayRange.to),
        )
        .toList();
    final collectedToday = todayPayments.fold<double>(
      0,
      (sum, r) => sum + r.amount,
    );

    final q = _query.trim().toLowerCase();
    var visible = all.where((c) {
      if (!matchesUdhaarDueFilter(c, _dueFilter, today)) return false;
      if (q.isEmpty) return true;
      return c.name.toLowerCase().contains(q) ||
          (c.phone ?? '').toLowerCase().contains(q);
    }).toList();
    visible = sortUdhaarByDue(visible);

    final header = V2PageHeader(
      title: l10n.navUdhaarCredits,
      subtitle: l10n.udhaarSubtitle,
      actions: [
        V2Button(
          label: l10n.recordPaymentButton,
          icon: Icons.payments_outlined,
          small: !isWide,
          onPressed: all.isEmpty ? null : () => _pickCustomerAndCollect(all),
        ),
        V2Button(
          label: l10n.newCreditButton,
          icon: Icons.add,
          variant: V2ButtonVariant.primary,
          small: !isWide,
          onPressed: () => context.push('/sales/new'),
        ),
      ],
    );

    final nextDueLabel = nextDue == null
        ? l10n.noDueDateLabel
        : l10n.nextDueDateValue(formatDateOnly(nextDue));

    final kpis = <Widget>[
      V2KpiCard(
        title: l10n.totalOutstanding,
        value: formatMoney(totalOwed),
        brand: true,
        compact: !isWide,
        icon: Icons.account_balance_wallet_outlined,
        footer: Text(l10n.acrossActiveAccounts(all.length)),
      ),
      V2KpiCard(
        title: l10n.dueThisWeek,
        value: formatMoney(dueThisWeek),
        compact: !isWide,
        icon: Icons.schedule_outlined,
        tone: V2Tone.warning,
        footer: Text(nextDueLabel),
      ),
      V2KpiCard(
        title: l10n.udhaarFilterOverdue,
        value: formatMoney(overdue),
        compact: !isWide,
        icon: Icons.warning_amber_outlined,
        tone: V2Tone.danger,
        footer: Text(l10n.overdueAccountsCount(overdueCount)),
      ),
      V2KpiCard(
        title: l10n.collectedToday,
        value: formatMoney(collectedToday),
        compact: !isWide,
        icon: Icons.check_circle_outline,
        tone: V2Tone.success,
        footer: Text(l10n.paymentsReceivedToday(todayPayments.length)),
      ),
    ];

    final filterRow = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (value, label) in [
            (UdhaarDueFilter.all, l10n.udhaarFilterAll),
            (UdhaarDueFilter.overdue, l10n.udhaarFilterOverdue),
            (UdhaarDueFilter.dueToday, l10n.udhaarFilterDueToday),
            (UdhaarDueFilter.upcoming, l10n.udhaarFilterUpcoming),
            (UdhaarDueFilter.noDate, l10n.udhaarFilterNoDate),
          ]) ...[
            FilterPill(
              label: label,
              compact: true,
              selected: _dueFilter == value,
              onTap: () => setState(() => _dueFilter = value),
            ),
            const SizedBox(width: 6),
          ],
        ],
      ),
    );

    final ledgerToolbar = Padding(
      padding: EdgeInsets.fromLTRB(isWide ? 16 : 12, 12, isWide ? 16 : 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.creditLedgerTitle,
                      style: context.texts.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.creditLedgerSubtitle,
                      style: context.texts.labelMedium?.copyWith(
                        fontSize: 11,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              V2Link(
                label: l10n.exportPdfLink,
                onTap: () => context.push('/more/export'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: V2SearchField(
                  controller: _searchController,
                  hint: l10n.udhaarSearchHint,
                  dense: true,
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          filterRow,
          if (hasAnyInstallments) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: ShopTokens.sm,
                vertical: 6,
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
                    Icons.info_outline,
                    size: 16,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.udhaarPlainBalanceNote,
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  V2Link(
                    label: l10n.udhaarOpenInstallments,
                    onTap: () => context.push('/installments'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );

    final ledgerCard = V2Card(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ledgerToolbar,
          Divider(height: 1, color: colors.outlineVariant),
          if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                all.isEmpty
                    ? l10n.udhaarEmpty
                    : (q.isNotEmpty
                          ? l10n.udhaarNoMatches
                          : l10n.udhaarNoFilterMatches),
                textAlign: TextAlign.center,
                style: context.texts.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else if (isWide)
            V2TableScroll(
              minWidth: 584,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    color: colors.surfaceContainerLow,
                    child: Row(
                      children: [
                        V2Th(l10n.customerCol),
                        V2Th(l10n.phoneCol, width: 100),
                        V2Th(l10n.dueDateCol, width: 120),
                        V2Th(
                          l10n.balanceCol,
                          width: 80,
                          align: TextAlign.right,
                        ),
                        V2Th(l10n.statusCol, width: 92),
                        V2Th(l10n.colAction, width: 64, align: TextAlign.right),
                      ],
                    ),
                  ),
                  for (var i = 0; i < visible.length; i++) ...[
                    Divider(height: 1, color: colors.outlineVariant),
                    _UdhaarDesktopRow(
                      customer: visible[i],
                      today: today,
                      onTap: () => context.push('/udhaar/${visible[i].id}'),
                      onCollect: () => _collect(visible[i]),
                      onRemind: () => context.push('/udhaar/${visible[i].id}'),
                    ),
                  ],
                ],
              ),
            )
          else
            for (var i = 0; i < visible.length; i++) ...[
              if (i > 0) Divider(height: 1, color: colors.outlineVariant),
              _UdhaarMobileRow(
                customer: visible[i],
                today: today,
                onTap: () => context.push('/udhaar/${visible[i].id}'),
                onCollect: () => _collect(visible[i]),
                onRemind: () => context.push('/udhaar/${visible[i].id}'),
              ),
            ],
        ],
      ),
    );

    final repaymentsCard = V2Card(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.recentRepayments,
                    style: context.texts.titleMedium,
                  ),
                ),
                V2Chip(
                  label: l10n.last7Days,
                  dense: true,
                  tone: V2Tone.neutral,
                ),
              ],
            ),
          ),
          Divider(height: 1, color: colors.outlineVariant),
          if (repayments.isEmpty && pendingPayments.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.noRecentRepayments,
                style: context.texts.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else ...[
            for (final p in pendingPayments) ...[
              PendingPaymentRow(payment: p),
              Divider(height: 1, color: colors.outlineVariant),
            ],
            for (var i = 0; i < repayments.length; i++) ...[
              if (i > 0) Divider(height: 1, color: colors.outlineVariant),
              _RepaymentRow(repayment: repayments[i], today: today),
            ],
          ],
        ],
      ),
    );

    return RefreshIndicator(
      onRefresh: _refresh,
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
          if (isWide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 8, child: ledgerCard),
                const SizedBox(width: 16),
                Expanded(flex: 4, child: repaymentsCard),
              ],
            )
          else ...[
            ledgerCard,
            const SizedBox(height: 10),
            repaymentsCard,
          ],
        ],
      ),
    );
  }
}

String _dueStatusLabel(
  AppLocalizations l10n,
  UdhaarCustomer customer,
  DateTime today,
) {
  final due = customer.effectiveDueDate;
  if (due == null) return l10n.noDueDateLabel;
  final days = daysBetweenDateOnly(due, today);
  if (days < 0) return l10n.daysOverdueLabel(-days);
  if (days == 0) return l10n.dueTodayShort;
  if (days == 1) return l10n.dueTomorrowLabel;
  if (days <= 7) return l10n.dueInDaysLabel(days);
  return l10n.scheduledLabel;
}

V2Tone _dueTone(UdhaarCustomer customer, DateTime today) {
  final due = customer.effectiveDueDate;
  if (due == null) return V2Tone.neutral;
  final days = daysBetweenDateOnly(due, today);
  if (days < 0) return V2Tone.danger;
  if (days <= 2) return V2Tone.warning;
  if (days <= 7) return V2Tone.primary;
  return V2Tone.neutral;
}

class _UdhaarDesktopRow extends StatelessWidget {
  const _UdhaarDesktopRow({
    required this.customer,
    required this.today,
    required this.onTap,
    required this.onCollect,
    required this.onRemind,
  });

  final UdhaarCustomer customer;
  final DateTime today;
  final VoidCallback onTap;
  final VoidCallback onCollect;
  final VoidCallback onRemind;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final due = customer.effectiveDueDate;
    final overdue = due != null && daysBetweenDateOnly(due, today) < 0;
    final dueTone = _dueTone(customer, today);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        hoverColor: colors.surfaceContainerLow,
        child: Row(
          children: [
            V2Td(
              Row(
                children: [
                  V2Avatar(name: customer.name, size: 30, primary: false),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      customer.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelLarge,
                    ),
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            ),
            V2Td(
              V2CellText(
                (customer.phone?.trim().isNotEmpty ?? false)
                    ? customer.phone!.trim()
                    : '—',
                mono: true,
                color: colors.onSurfaceVariant,
              ),
              width: 100,
            ),
            V2Td(
              V2CellText(
                due == null ? '—' : formatDateOnly(due),
                color: dueTone == V2Tone.danger
                    ? colors.error
                    : dueTone == V2Tone.warning
                    ? const Color(0xFFB45309)
                    : colors.onSurfaceVariant,
                bold: dueTone == V2Tone.danger || dueTone == V2Tone.warning,
              ),
              width: 120,
            ),
            V2Td(
              V2CellText(
                formatMoney(customer.balance),
                align: TextAlign.right,
                bold: true,
              ),
              width: 80,
            ),
            V2Td(
              Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: V2Chip(
                    label: _dueStatusLabel(l10n, customer, today),
                    tone: _dueTone(customer, today),
                    outlined: false,
                    dense: true,
                  ),
                ),
              ),
              width: 92,
            ),
            V2Td(
              Align(
                alignment: Alignment.centerRight,
                child: V2Link(
                  label: overdue ? l10n.remindButton : l10n.collectButton,
                  onTap: overdue ? onRemind : onCollect,
                ),
              ),
              width: 64,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            ),
          ],
        ),
      ),
    );
  }
}

class _UdhaarMobileRow extends StatelessWidget {
  const _UdhaarMobileRow({
    required this.customer,
    required this.today,
    required this.onTap,
    required this.onCollect,
    required this.onRemind,
  });

  final UdhaarCustomer customer;
  final DateTime today;
  final VoidCallback onTap;
  final VoidCallback onCollect;
  final VoidCallback onRemind;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final due = customer.effectiveDueDate;
    final overdue = due != null && daysBetweenDateOnly(due, today) < 0;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              V2Avatar(name: customer.name, size: 34, primary: false),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      customer.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (customer.phone?.trim().isNotEmpty ?? false)
                          customer.phone!.trim(),
                        if (due != null) formatDateOnly(due),
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelMedium?.copyWith(
                        fontSize: 11,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    V2Chip(
                      label: _dueStatusLabel(l10n, customer, today),
                      tone: _dueTone(customer, today),
                      outlined: false,
                      dense: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    formatMoney(customer.balance),
                    style: context.texts.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  V2Link(
                    label: overdue ? l10n.remindButton : l10n.collectButton,
                    onTap: overdue ? onRemind : onCollect,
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

class _RepaymentRow extends StatelessWidget {
  const _RepaymentRow({required this.repayment, required this.today});

  final RecentRepayment repayment;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final shop = context.shopColors;
    final local = toShopTime(repayment.createdAt);
    final isToday =
        local.year == today.year &&
        local.month == today.month &&
        local.day == today.day;
    final dateLabel = isToday
        ? l10n.repaymentToday
        : formatDateOnly(DateTime.utc(local.year, local.month, local.day));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  repayment.customerName.isEmpty
                      ? l10n.customerUnknown
                      : repayment.customerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.labelLarge,
                ),
                const SizedBox(height: 2),
                Text(
                  '$dateLabel · ${repayment.methodName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.labelMedium?.copyWith(
                    fontSize: 11,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '+${formatMoney(repayment.amount)}',
            style: context.texts.labelLarge?.copyWith(
              color: shop.success,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
