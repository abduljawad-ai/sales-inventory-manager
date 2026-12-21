import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/v2_ui.dart';
import '../customers/customer_providers.dart';
import '../dashboard/dashboard_providers.dart';
import '../udhaar/udhaar_customer_screen.dart';
import '../udhaar/udhaar_providers.dart';
import 'emi_plan_card.dart';
import 'installment_providers.dart';
import '../../shared/widgets/offline_sync_widgets.dart';
import '../sales/offline_sale_queue.dart';

/// Installments → one payment plan: customer/sale links, totals, items,
/// editable monthly schedule (shared plan card) and payment history.
class PlanDetailScreen extends ConsumerWidget {
  const PlanDetailScreen({super.key, required this.planId});

  final String planId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final detailAsync = ref.watch(installmentPlanDetailProvider(planId));

    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/installments');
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
                title: l10n.installmentsPlanDetailTitle,
              ),
            ),
            Expanded(
              child: detailAsync.when(
                loading: () => Center(
                  child: Semantics(
                    label: l10n.loading,
                    child: const CircularProgressIndicator(),
                  ),
                ),
                error: (error, _) {
                  final notFound =
                      error is StateError && error.message == 'plan_not_found';
                  return ErrorState(
                    title: notFound
                        ? l10n.installmentsPlanNotFound
                        : l10n.somethingWentWrong,
                    message: notFound ? null : friendlyError(error, l10n),
                    onRetry: notFound
                        ? null
                        : () => ref.invalidate(
                            installmentPlanDetailProvider(planId),
                          ),
                    retryLabel: l10n.tryAgain,
                  );
                },
                data: (detail) => _PlanDetailBody(detail: detail),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanDetailBody extends ConsumerWidget {
  const _PlanDetailBody({required this.detail});

  final InstallmentPlanDetail detail;

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(installmentPlanDetailProvider(detail.plan.id));
    ref.invalidate(installmentsListProvider);
    try {
      await ref.read(installmentsListProvider.notifier).refresh();
    } catch (_) {}
  }

  Future<void> _collect(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final plan = detail.plan;
    final combined = UdhaarCustomer(
      id: plan.customerId,
      name: detail.customerName,
      phone: detail.customerPhone,
      balance: detail.customerBalance > 0.005
          ? detail.customerBalance
          : plan.remainingBalance,
      installmentUnpaid: detail.customerInstallmentUnpaid,
    );
    final saved = await showCustomerPaidSheet(
      context,
      combined,
      note: detail.hasPlainUdhaar ? l10n.installmentsMixNote : null,
    );
    if (saved == null || !context.mounted) return;
    ref.invalidate(installmentPlanDetailProvider(plan.id));
    ref.invalidate(installmentsListProvider);
    ref.invalidate(customerProfileProvider(plan.customerId));
    ref.invalidate(customerLedgerProvider(plan.customerId));
    try {
      await ref.read(udhaarCustomersProvider.notifier).refresh();
      await ref.read(dashboardControllerProvider.notifier).refresh();
    } catch (_) {}
    if (!context.mounted) return;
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isWide = context.isWide;
    final plan = detail.plan;
    final today = shopToday();
    final canCollect = plan.isActive && plan.remainingBalance > 0.005;
    final pendingPayments = [
      ...(ref.watch(offlineOutboxProvider).value?.payments ??
              const <QueuedPayment>[])
          .where((p) => p.customerId == plan.customerId),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final statusLabel = plan.isCancelled
        ? l10n.installmentsPlanStatusCancelled
        : plan.isFullyPaid
        ? l10n.installmentsPlanStatusPaid
        : l10n.installmentsPlanStatusActive;
    final statusTone = plan.isCancelled
        ? V2Tone.danger
        : plan.isFullyPaid
        ? V2Tone.success
        : V2Tone.primary;

    final customerMeta = [
      if ((detail.customerCnic ?? '').trim().isNotEmpty)
        detail.customerCnic!.trim(),
      if ((detail.customerPhone ?? '').trim().isNotEmpty)
        detail.customerPhone!.trim(),
    ].join(' · ');

    final summaryCard = V2Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              V2Avatar(
                name: detail.customerName.isEmpty
                    ? l10n.customerLabel
                    : detail.customerName,
                size: 38,
                primary: false,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      detail.customerName.isEmpty
                          ? l10n.customerUnknown
                          : detail.customerName,
                      style: context.texts.titleMedium,
                    ),
                    if (customerMeta.isNotEmpty)
                      Text(
                        customerMeta,
                        style: context.texts.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 10,
                      runSpacing: 2,
                      children: [
                        V2Link(
                          label: l10n.installmentsCustomerLink,
                          onTap: () => context.push(
                            '/customers/${plan.customerId}',
                          ),
                        ),
                        V2Link(
                          label: l10n.installmentsPlanSaleLink,
                          onTap: () => context.push('/sales/${plan.saleId}'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              V2Chip(label: statusLabel, tone: statusTone, dense: true),
            ],
          ),
          const SizedBox(height: ShopTokens.md),
          Wrap(
            spacing: 24,
            runSpacing: 10,
            children: [
              _Fact(
                label: l10n.installmentsPlanAdvanceLine(
                  formatMoney(plan.downPayment),
                ),
                value: (plan.downPaymentMethodName ?? '').trim().isEmpty
                    ? '—'
                    : plan.downPaymentMethodName!.trim(),
              ),
              _Fact(
                label: l10n.emiFinancedLabel,
                value: formatMoney(plan.financedAmount),
              ),
              _Fact(
                label: l10n.emiMonthsLabel,
                value: l10n.emiPaymentCount(plan.months),
              ),
              _Fact(
                label: l10n.emiFirstDueLabel,
                value: formatDateOnly(plan.firstDueDate),
              ),
            ],
          ),
          const SizedBox(height: ShopTokens.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.installmentsPlanProgress(
                    formatMoney(plan.paidTowardPlan),
                    formatMoney(plan.financedAmount),
                  ),
                  style: context.texts.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              Text(
                '${l10n.installmentsPlanRemaining}: '
                '${formatMoney(plan.remainingBalance)}',
                style: context.texts.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          V2ProgressBar(
            value: plan.financedAmount > 0
                ? plan.paidTowardPlan / plan.financedAmount
                : 0,
            color: plan.isCancelled ? colors.error : null,
          ),
          if (canCollect) ...[
            const SizedBox(height: ShopTokens.md),
            Align(
              alignment: Alignment.centerLeft,
              child: V2Button(
                label: l10n.installmentsRecordPaymentTitle,
                icon: Icons.payments_outlined,
                variant: V2ButtonVariant.primary,
                onPressed: () => _collect(context, ref),
              ),
            ),
          ],
        ],
      ),
    );

    final itemsCard = V2Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.installmentsPlanItemsTitle, style: context.texts.titleSmall),
          const SizedBox(height: ShopTokens.sm),
          if (detail.saleLines.isEmpty)
            Text(
              '—',
              style: context.texts.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            )
          else
            for (var i = 0; i < detail.saleLines.length; i++) ...[
              if (i > 0) const Divider(height: 16),
              _SaleLineTile(line: detail.saleLines[i]),
            ],
        ],
      ),
    );

    final schedule = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.installmentsPlanScheduleTitle,
          style: context.texts.titleSmall,
        ),
        const SizedBox(height: ShopTokens.sm),
        EmiPlanCard(plan: plan, today: today, showHeader: false),
      ],
    );

    final paymentsCard = V2Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.installmentsPlanPaymentsTitle,
            style: context.texts.titleSmall,
          ),
          const SizedBox(height: ShopTokens.sm),
          if (detail.payments.isEmpty && pendingPayments.isEmpty)
            Text(
              l10n.installmentsPlanNoPayments,
              style: context.texts.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            )
          else ...[
            for (final p in pendingPayments) ...[
              PendingPaymentRow(payment: p),
              const Divider(height: 16),
            ],
            for (var i = 0; i < detail.payments.length; i++) ...[
              if (i > 0) const Divider(height: 16),
              _PaymentTile(payment: detail.payments[i]),
            ],
          ],
        ],
      ),
    );

    return RefreshIndicator(
      onRefresh: () => _refresh(ref),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          isWide ? 16 : 12,
          isWide ? 12 : 8,
          isWide ? 16 : 12,
          24,
        ),
        children: [
          summaryCard,
          const SizedBox(height: 12),
          if (isWide) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      itemsCard,
                      const SizedBox(height: 12),
                      paymentsCard,
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(flex: 4, child: schedule),
              ],
            ),
          ] else ...[
            itemsCard,
            const SizedBox(height: 12),
            schedule,
            const SizedBox(height: 12),
            paymentsCard,
          ],
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: context.texts.labelSmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          value,
          style: context.texts.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _SaleLineTile extends StatelessWidget {
  const _SaleLineTile({required this.line});

  final SaleLine line;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final imeis = [
      if ((line.imei ?? '').trim().isNotEmpty) line.imei!.trim(),
      if ((line.imei2 ?? '').trim().isNotEmpty) line.imei2!.trim(),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(line.productName, style: context.texts.labelLarge),
              if (imeis.isNotEmpty)
                Text(
                  imeis.join(' · '),
                  style: ShopTheme.mono(
                    context,
                    size: 11,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              Text(
                '${line.qty} × ${formatMoney(line.unitPrice)}',
                style: context.texts.labelSmall?.copyWith(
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
              formatMoney(line.unitPrice * line.qty),
              style: context.texts.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (line.productId != null)
              V2Link(
                label: l10n.installmentsPlanPhoneLink,
                onTap: () => context.push('/phones/${line.productId}'),
              ),
          ],
        ),
      ],
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({required this.payment});

  final InstallmentPaymentHistoryRow payment;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final date = payment.paidDate;
    final dateLabel = date != null
        ? formatDateOnly(date)
        : formatShopDate(payment.createdAt);
    final meta = [
      if (payment.methodName.trim().isNotEmpty) payment.methodName.trim(),
      l10n.emiInstallmentNumber(payment.installmentSeq),
    ].join(' · ');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(dateLabel, style: context.texts.labelLarge),
              Text(
                meta,
                style: context.texts.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              if ((payment.note ?? '').trim().isNotEmpty)
                Text(
                  payment.note!.trim(),
                  style: context.texts.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          formatMoney(payment.amount),
          style: context.texts.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
