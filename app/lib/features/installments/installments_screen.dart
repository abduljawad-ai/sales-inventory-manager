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
import '../udhaar/udhaar_customer_screen.dart';
import 'installment_providers.dart';

/// Admin Installments page: all payment plans with KPIs, filters/search,
/// Collect (record payment) and Open → plan detail.
class InstallmentsScreen extends ConsumerStatefulWidget {
  const InstallmentsScreen({super.key});

  @override
  ConsumerState<InstallmentsScreen> createState() => _InstallmentsScreenState();
}

class _InstallmentsScreenState extends ConsumerState<InstallmentsScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  InstallmentsFilter _filter = InstallmentsFilter.active;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      await ref.read(installmentsListProvider.notifier).refresh();
    } catch (_) {}
  }

  Future<void> _collect(InstallmentPlanRow row) async {
    final l10n = AppLocalizations.of(context);
    final combined = UdhaarCustomer(
      id: row.customerId,
      name: row.customerName,
      phone: row.customerPhone,
      balance: row.customerBalance > 0.005
          ? row.customerBalance
          : row.remaining,
      installmentUnpaid: row.customerInstallmentUnpaid,
    );
    final saved = await showCustomerPaidSheet(
      context,
      combined,
      note: row.hasPlainUdhaar ? l10n.installmentsMixNote : null,
    );
    if (saved != null && mounted) {
      await _refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved == PaymentSheetOutcome.pending
                ? l10n.offlineQueuedPayment
                : l10n.installmentsRecordPaymentSaved,
          ),
        ),
      );
    }
  }

  String _filterLabel(AppLocalizations l10n, InstallmentsFilter filter) {
    return switch (filter) {
      InstallmentsFilter.active => l10n.installmentsFilterActive,
      InstallmentsFilter.overdue => l10n.installmentsFilterOverdue,
      InstallmentsFilter.paid => l10n.installmentsFilterPaid,
      InstallmentsFilter.all => l10n.installmentsFilterAll,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isWide = context.isWide;
    final rowsAsync = ref.watch(installmentsListProvider);

    if (!rowsAsync.hasValue) {
      if (rowsAsync.hasError) {
        return ErrorState(
          title: l10n.somethingWentWrong,
          message: friendlyError(rowsAsync.error!, l10n),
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

    final all = rowsAsync.requireValue;
    final today = shopToday();

    var activeCount = 0;
    var outstanding = 0.0;
    var dueThisWeek = 0.0;
    var dueThisWeekCount = 0;
    var overdueSum = 0.0;
    var overdueCount = 0;
    for (final row in all) {
      final plan = row.plan;
      if (!plan.isActive) continue;
      if (plan.remainingBalance > 0.005) activeCount++;
      outstanding += plan.remainingBalance;
      for (final inst in plan.installments) {
        if (inst.isPaid) continue;
        final left = inst.remainingAmount;
        if (left <= 0.005) continue;
        final days = daysBetweenDateOnly(inst.dueDate, today);
        if (days < 0) {
          overdueSum += left;
          overdueCount++;
        } else if (days <= 7) {
          dueThisWeek += left;
          dueThisWeekCount++;
        }
      }
    }

    final visible = filterInstallmentRows(
      all,
      filter: _filter,
      query: _query,
      today: today,
    );

    final header = V2PageHeader(
      title: l10n.installmentsTitle,
      subtitle: l10n.installmentsSubtitle,
      actions: [
        V2Button(
          label: l10n.newSaleButton,
          icon: Icons.add,
          variant: V2ButtonVariant.primary,
          small: !isWide,
          onPressed: () => context.push('/sales/new'),
        ),
      ],
    );

    final kpis = <Widget>[
      V2KpiCard(
        title: l10n.installmentsKpiActive,
        value: '$activeCount',
        brand: true,
        compact: !isWide,
        icon: Icons.event_repeat_outlined,
      ),
      V2KpiCard(
        title: l10n.installmentsKpiOutstanding,
        value: formatMoney(outstanding),
        compact: !isWide,
        icon: Icons.account_balance_wallet_outlined,
        tone: V2Tone.warning,
      ),
      V2KpiCard(
        title: l10n.installmentsKpiDueWeek,
        value: formatMoney(dueThisWeek),
        compact: !isWide,
        icon: Icons.schedule_outlined,
        tone: V2Tone.primary,
        footer: dueThisWeekCount > 0
            ? Text(l10n.emiPaymentCount(dueThisWeekCount))
            : null,
      ),
      V2KpiCard(
        title: l10n.installmentsKpiOverdue,
        value: formatMoney(overdueSum),
        compact: !isWide,
        icon: Icons.warning_amber_outlined,
        tone: V2Tone.danger,
        footer: Text(l10n.installmentsOverdueCount(overdueCount)),
      ),
    ];

    final filterRow = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final filter in InstallmentsFilter.values) ...[
            FilterPill(
              label: _filterLabel(l10n, filter),
              compact: true,
              selected: _filter == filter,
              onTap: () => setState(() => _filter = filter),
            ),
            const SizedBox(width: 6),
          ],
        ],
      ),
    );

    final toolbar = Padding(
      padding: EdgeInsets.fromLTRB(
        isWide ? 16 : 12,
        12,
        isWide ? 16 : 12,
        12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          V2SearchField(
            controller: _searchController,
            hint: l10n.installmentsSearchHint,
            dense: true,
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 8),
          filterRow,
        ],
      ),
    );

    final ledgerCard = V2Card(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          toolbar,
          Divider(height: 1, color: colors.outlineVariant),
          if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                all.isEmpty
                    ? l10n.installmentsEmpty
                    : l10n.installmentsNoMatches,
                textAlign: TextAlign.center,
                style: context.texts.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else if (isWide)
            V2TableScroll(
              minWidth: 900,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    color: colors.surfaceContainerLow,
                    child: Row(
                      children: [
                        V2Th(l10n.installmentsColCustomer),
                        V2Th(l10n.installmentsColItems, width: 190),
                        V2Th(l10n.installmentsColPlan, width: 160),
                        V2Th(l10n.installmentsColNextDue, width: 140),
                        V2Th(
                          l10n.installmentsColRemaining,
                          width: 110,
                          align: TextAlign.right,
                        ),
                        V2Th(
                          l10n.colAction,
                          width: 120,
                          align: TextAlign.right,
                        ),
                      ],
                    ),
                  ),
                  for (var i = 0; i < visible.length; i++) ...[
                    Divider(height: 1, color: colors.outlineVariant),
                    _InstallmentDesktopRow(
                      row: visible[i],
                      today: today,
                      onOpen: () =>
                          context.push('/installments/${visible[i].plan.id}'),
                      onOpenCustomer: () =>
                          context.push('/customers/${visible[i].customerId}'),
                      onCollect: () => _collect(visible[i]),
                    ),
                  ],
                ],
              ),
            )
          else
            for (var i = 0; i < visible.length; i++) ...[
              if (i > 0) Divider(height: 1, color: colors.outlineVariant),
              _InstallmentMobileRow(
                row: visible[i],
                today: today,
                onOpen: () =>
                    context.push('/installments/${visible[i].plan.id}'),
                onOpenCustomer: () =>
                    context.push('/customers/${visible[i].customerId}'),
                onCollect: () => _collect(visible[i]),
              ),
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
          ledgerCard,
        ],
      ),
    );
  }
}

String _customerMeta(InstallmentPlanRow row) {
  final parts = <String>[
    if ((row.customerCnic ?? '').trim().isNotEmpty) row.customerCnic!.trim(),
    if ((row.customerPhone ?? '').trim().isNotEmpty) row.customerPhone!.trim(),
  ];
  return parts.isEmpty ? '—' : parts.join(' · ');
}

String _itemsLine(InstallmentPlanRow row, {required bool firstOnly}) {
  if (row.lines.isEmpty) return '—';
  final first = row.lines.first.productName;
  if (firstOnly) return first;
  if (row.lines.length == 1) return first;
  return '$first +${row.lines.length - 1}';
}

int _totalUnits(InstallmentPlanRow row) =>
    row.lines.fold<int>(0, (sum, line) => sum + line.qty);

class _NextDueCell extends StatelessWidget {
  const _NextDueCell({required this.plan, required this.today});

  final EmiPlan plan;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    if (plan.isCancelled) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: V2Chip(
          label: l10n.installmentsPlanStatusCancelled,
          tone: V2Tone.danger,
          dense: true,
          outlined: false,
        ),
      );
    }
    if (plan.isFullyPaid) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: V2Chip(
          label: l10n.installmentsPlanStatusPaid,
          tone: V2Tone.success,
          dense: true,
          outlined: false,
        ),
      );
    }
    final next = plan.nextUnpaid;
    if (next == null) {
      return Text(
        '—',
        style: context.texts.labelSmall?.copyWith(
          color: colors.onSurfaceVariant,
        ),
      );
    }
    final days = daysBetweenDateOnly(next.dueDate, today);
    final date = formatDateOnly(next.dueDate);
    if (days < 0) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: V2Chip(
              label: l10n.emiOverdue,
              tone: V2Tone.danger,
              dense: true,
              outlined: false,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            date,
            style: context.texts.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      );
    }
    if (days <= 7) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: V2Chip(
              label: days == 0 ? l10n.emiDueToday : l10n.installmentsDueSoon,
              tone: V2Tone.warning,
              dense: true,
              outlined: false,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            date,
            style: context.texts.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      );
    }
    return Text(
      date,
      style: context.texts.labelLarge,
    );
  }
}

class _InstallmentDesktopRow extends StatelessWidget {
  const _InstallmentDesktopRow({
    required this.row,
    required this.today,
    required this.onOpen,
    required this.onOpenCustomer,
    required this.onCollect,
  });

  final InstallmentPlanRow row;
  final DateTime today;
  final VoidCallback onOpen;
  final VoidCallback onOpenCustomer;
  final VoidCallback onCollect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final plan = row.plan;
    final canCollect = plan.isActive && plan.remainingBalance > 0.005;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        hoverColor: colors.surfaceContainerLow,
        child: Row(
          children: [
            V2Td(
              Row(
                children: [
                  V2Avatar(
                    name: row.customerName.isEmpty
                        ? l10n.customerLabel
                        : row.customerName,
                    size: 30,
                    primary: false,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        V2Link(
                          label: row.customerName.isEmpty
                              ? l10n.customerUnknown
                              : row.customerName,
                          onTap: onOpenCustomer,
                        ),
                        Text(
                          _customerMeta(row),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            ),
            V2Td(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _itemsLine(row, firstOnly: false),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.labelLarge,
                  ),
                  Text(
                    l10n.itemsSoldUnits(_totalUnits(row)),
                    style: context.texts.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              width: 190,
            ),
            V2Td(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.emiPaymentCount(plan.months),
                    style: context.texts.labelLarge,
                  ),
                  Text(
                    formatShopDate(plan.createdAt),
                    style: context.texts.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              width: 160,
            ),
            V2Td(_NextDueCell(plan: plan, today: today), width: 140),
            V2Td(
              V2CellText(
                formatMoney(row.remaining),
                align: TextAlign.right,
                bold: true,
              ),
              width: 110,
            ),
            V2Td(
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 2,
                children: [
                  if (canCollect)
                    V2Link(label: l10n.installmentsCollect, onTap: onCollect),
                  V2Link(label: l10n.installmentsOpen, onTap: onOpen),
                ],
              ),
              ),
              width: 120,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            ),
          ],
        ),
      ),
    );
  }
}

class _InstallmentMobileRow extends StatelessWidget {
  const _InstallmentMobileRow({
    required this.row,
    required this.today,
    required this.onOpen,
    required this.onOpenCustomer,
    required this.onCollect,
  });

  final InstallmentPlanRow row;
  final DateTime today;
  final VoidCallback onOpen;
  final VoidCallback onOpenCustomer;
  final VoidCallback onCollect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final plan = row.plan;
    final canCollect = plan.isActive && plan.remainingBalance > 0.005;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  V2Avatar(
                    name: row.customerName.isEmpty
                        ? l10n.customerLabel
                        : row.customerName,
                    size: 34,
                    primary: false,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        V2Link(
                          label: row.customerName.isEmpty
                              ? l10n.customerUnknown
                              : row.customerName,
                          onTap: onOpenCustomer,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _customerMeta(row),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.labelSmall?.copyWith(
                            fontSize: 11,
                            color: colors.onSurfaceVariant,
                          ),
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
                        formatMoney(row.remaining),
                        style: context.texts.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      _NextDueCell(plan: plan, today: today),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${_itemsLine(row, firstOnly: false)} · '
                '${l10n.emiPaymentCount(plan.months)} · '
                '${formatShopDate(plan.createdAt)}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.texts.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  if (canCollect)
                    V2Link(label: l10n.installmentsCollect, onTap: onCollect),
                  const Spacer(),
                  V2Link(label: l10n.installmentsOpen, onTap: onOpen),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
