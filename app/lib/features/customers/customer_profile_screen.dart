import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/detail_row.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/page_header.dart';
import '../../shared/widgets/price_text.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/theme_toggle_button.dart';
import '../udhaar/udhaar_providers.dart';
import 'customer_form_dialog.dart';
import 'customer_providers.dart';

/// Admin customer profile: balance, contact details, sales, payments,
/// phones and payment plans/reminders.
class CustomerProfileScreen extends ConsumerStatefulWidget {
  const CustomerProfileScreen({super.key, required this.customerId});

  final String customerId;

  @override
  ConsumerState<CustomerProfileScreen> createState() =>
      _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends ConsumerState<CustomerProfileScreen> {
  Future<void> _edit(CustomerRecord customer) async {
    final l10n = AppLocalizations.of(context);
    final saved = await showCustomerFormDialog(
      context,
      existing: customer,
    );
    if (saved == null || !mounted) return;
    ref.invalidate(adminCustomersProvider);
    ref.invalidate(customerPickerProvider);
    ref.invalidate(customerProfileProvider(widget.customerId));
    ref.invalidate(udhaarCustomersProvider);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.customerSaved)));
  }

  Future<void> _delete(CustomerRecord customer) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.customerDeleteTitle),
        content: Text(l10n.customerDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.colors.error,
              foregroundColor: context.colors.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.deleteButton),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref
          .read(customerRepositoryProvider)
          .adminDeleteCustomer(customer.id);
      ref.invalidate(adminCustomersProvider);
      ref.invalidate(customerPickerProvider);
      ref.invalidate(udhaarCustomersProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.customerDeleted)));
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/more/customers');
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(friendlyError(e, l10n))));
    }
  }

  Future<void> _call(String phone) async {
    final l10n = AppLocalizations.of(context);
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    var ok = false;
    if (cleaned.isNotEmpty) {
      try {
        ok = await launchUrl(Uri(scheme: 'tel', path: cleaned));
      } catch (_) {
        ok = false;
      }
    }
    if (!ok && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.udhaarCallFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profileAsync = ref.watch(customerProfileProvider(widget.customerId));

    return Scaffold(
      backgroundColor: context.colors.surface,
      body: Column(
        children: [
          ContextualHeader(
            title: l10n.customerProfileTitle,
            backLabel: l10n.backLabel,
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/more/customers');
              }
            },
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (profileAsync.hasValue)
                  IconButton(
                    tooltip: l10n.editButton,
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () =>
                        _edit(profileAsync.requireValue.customer),
                  ),
                if (profileAsync.hasValue)
                  IconButton(
                    tooltip: l10n.deleteButton,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () =>
                        _delete(profileAsync.requireValue.customer),
                  ),
                const ThemeToggleButton(compact: true),
              ],
            ),
          ),
          Expanded(
            child: profileAsync.when(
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
                      ? l10n.customerNotFound
                      : l10n.somethingWentWrong,
                  message: notFound ? null : friendlyError(error, l10n),
                  onRetry: notFound
                      ? null
                      : () => ref.invalidate(
                          customerProfileProvider(widget.customerId),
                        ),
                  retryLabel: l10n.tryAgain,
                );
              },
              data: (data) =>
                  _ProfileBody(data: data, onCall: _call, onEdit: _edit),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileBody extends ConsumerWidget {
  const _ProfileBody({
    required this.data,
    required this.onCall,
    required this.onEdit,
  });

  final CustomerProfileData data;
  final Future<void> Function(String phone) onCall;
  final Future<void> Function(CustomerRecord customer) onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final shop = context.shopColors;
    final c = data.customer;
    final balance = data.balance;
    final owes = balance > 0.005;
    final advance = balance < -0.005;
    final phone = (c.phone ?? '').trim();

    final contactRows = <(String, String)>[
      if ((c.phone ?? '').isNotEmpty) (l10n.udhaarPhoneLabel, c.phone!.trim()),
      if ((c.cnic ?? '').trim().isNotEmpty)
        (l10n.customerCnicLabel, c.cnic!.trim()),
      if ((c.address ?? '').trim().isNotEmpty)
        (l10n.customerAddressLabel, c.address!.trim()),
      if ((c.email ?? '').trim().isNotEmpty)
        (l10n.customerEmailLabel, c.email!.trim()),
      if ((c.notes ?? '').trim().isNotEmpty)
        (l10n.customerNotesLabel, c.notes!.trim()),
    ];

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
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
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
                              width: 46,
                              height: 46,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: colors.primaryContainer,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                _initial(c.name),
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
                                    c.name,
                                    style: context.texts.titleLarge,
                                  ),
                                  const SizedBox(height: 2),
                                  if (phone.isNotEmpty)
                                    Text(
                                      phone,
                                      style: context.texts.bodyMedium
                                          ?.copyWith(
                                            color: colors.onSurfaceVariant,
                                          ),
                                    )
                                  else
                                    Text(
                                      l10n.customerProfilePhoneMissing,
                                      style: context.texts.labelSmall?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (phone.isNotEmpty)
                              OutlinedButton.icon(
                                onPressed: () => onCall(phone),
                                icon: const Icon(
                                  Icons.call_outlined,
                                  size: 18,
                                ),
                                label: Text(l10n.callButton),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 44),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: ShopTokens.lg),
                        Text(
                          l10n.customerBalanceOwes,
                          style: context.texts.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        if (owes)
                          PriceText(
                            balance,
                            size: 28,
                            weight: FontWeight.w700,
                            color: shop.warning,
                          )
                        else if (advance)
                          Text(
                            '${l10n.customerBalanceAdvance}: ${formatMoney(-balance)}',
                            style: context.texts.titleLarge?.copyWith(
                              color: colors.primary,
                            ),
                          )
                        else
                          Text(
                            l10n.customerPaidUp,
                            style: context.texts.titleLarge?.copyWith(
                              color: shop.success,
                            ),
                          ),
                        if (c.nextReminderDate != null) ...[
                          const SizedBox(height: ShopTokens.sm),
                          Row(
                            children: [
                              Icon(
                                Icons.event_outlined,
                                size: 16,
                                color: shop.warning,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  '${l10n.udhaarNextDue}: ${formatDateOnly(c.nextReminderDate)}',
                                  style: context.texts.labelMedium?.copyWith(
                                    color: shop.warning,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: ShopTokens.md),
                        Wrap(
                          spacing: ShopTokens.sm,
                          runSpacing: ShopTokens.sm,
                          children: [
                            if (data.balance > 0.005 || data.sales.isNotEmpty)
                              OutlinedButton.icon(
                                onPressed: () =>
                                    context.push('/udhaar/${c.id}'),
                                icon: const Icon(
                                  Icons.account_balance_wallet_outlined,
                                  size: 18,
                                ),
                                label: Text(l10n.customerUdhaarLink),
                              ),
                            OutlinedButton.icon(
                              onPressed: () => onEdit(c),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: Text(l10n.editButton),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: ShopTokens.md),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(ShopTokens.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.customerContactTitle,
                          style: context.texts.titleMedium,
                        ),
                        const SizedBox(height: ShopTokens.sm),
                        DetailRow(
                          label: l10n.customerTotalBusiness,
                          child: Text(
                            formatMoney(data.totalBusiness),
                            style: context.texts.bodyMedium,
                          ),
                        ),
                        DetailRow(
                          label: l10n.customerOpeningBalance,
                          child: Text(
                            formatMoney(c.openingBalance),
                            style: context.texts.bodyMedium,
                          ),
                        ),
                        for (final row in contactRows)
                          DetailRow(
                            label: row.$1,
                            child: Text(
                              row.$2,
                              style: context.texts.bodyMedium,
                            ),
                          ),
                        if (contactRows.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: ShopTokens.xs),
                            child: Text(
                              l10n.customerContactEmpty,
                              style: context.texts.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: ShopTokens.lg),
                if (data.plans.isNotEmpty) ...[
                  Text(
                    l10n.customerPlansTitle,
                    style: context.texts.titleMedium,
                  ),
                  const SizedBox(height: ShopTokens.sm),
                  for (final plan in data.plans) ...[
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(ShopTokens.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${l10n.emiPlanTitle} · ${formatMoney(plan.totalPrice)}',
                                    style: context.texts.titleSmall,
                                  ),
                                ),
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
                                      : StatusTone.warning,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${l10n.emiRemainingLabel}: ${formatMoney(plan.remainingBalance)} · '
                              '${l10n.emiDownPaymentLine}: ${formatMoney(plan.downPayment)} · '
                              '${l10n.emiMonthsLabel}: ${plan.months}',
                              style: context.texts.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${l10n.emiPaidLabel}: ${plan.installments.where((i) => i.isPaid).length}/${plan.installments.length}',
                              style: context.texts.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: ShopTokens.sm),
                  ],
                  const SizedBox(height: ShopTokens.sm),
                ],
                _SectionTitle(l10n.customerSalesTitle),
                if (data.sales.isEmpty)
                  _EmptyCard(text: l10n.customerNoSales)
                else
                  Card(
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (var i = 0; i < data.sales.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          _SaleTile(sale: data.sales[i]),
                        ],
                      ],
                    ),
                  ),
                const SizedBox(height: ShopTokens.lg),
                _SectionTitle(l10n.customerPaymentsTitle),
                if (data.payments.isEmpty)
                  _EmptyCard(text: l10n.customerNoPayments)
                else
                  Card(
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (var i = 0; i < data.payments.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          _PaymentTile(payment: data.payments[i]),
                        ],
                      ],
                    ),
                  ),
                const SizedBox(height: ShopTokens.lg),
                _SectionTitle(l10n.customerPhonesTitle),
                if (data.phonesBought.isEmpty && data.phonesSold.isEmpty)
                  _EmptyCard(text: l10n.customerNoPhones)
                else
                  Card(
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        if (data.phonesBought.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              ShopTokens.md,
                              ShopTokens.md,
                              ShopTokens.md,
                              ShopTokens.xs,
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                l10n.customerPhonesBoughtTitle,
                                style: context.texts.labelLarge,
                              ),
                            ),
                          ),
                          for (final phone in data.phonesBought)
                            _PhoneTile(phone: phone),
                        ],
                        if (data.phonesBought.isNotEmpty &&
                            data.phonesSold.isNotEmpty)
                          const Divider(height: 1),
                        if (data.phonesSold.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              ShopTokens.md,
                              ShopTokens.md,
                              ShopTokens.md,
                              ShopTokens.xs,
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                l10n.customerPhonesSoldTitle,
                                style: context.texts.labelLarge,
                              ),
                            ),
                          ),
                          for (final phone in data.phonesSold)
                            _PhoneTile(phone: phone),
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: ShopTokens.sm),
      child: Text(text, style: context.texts.titleMedium),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(ShopTokens.lg),
        child: Text(
          text,
          style: context.texts.bodyMedium?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _SaleTile extends StatelessWidget {
  const _SaleTile({required this.sale});

  final CustomerSaleRecord sale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final items = sale.lines
        .map((l) => '${l.productName}${l.qty > 1 ? ' ×${l.qty}' : ''}')
        .join(', ');
    return InkWell(
      onTap: () => context.push('/sales/${sale.id}'),
      child: Padding(
        padding: const EdgeInsets.all(ShopTokens.md),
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
                        formatShopDateTime(sale.createdAt),
                        style: context.texts.titleSmall?.copyWith(
                          decoration: sale.voided
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      if (sale.onCredit)
                        StatusBadge(
                          label: l10n.onUdhaarBadge,
                          tone: StatusTone.warning,
                        ),
                      if (sale.voided)
                        StatusBadge(
                          label: l10n.moveSaleVoid,
                          tone: StatusTone.danger,
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (items.isNotEmpty) items,
                      if (sale.paymentMethodName.isNotEmpty)
                        sale.paymentMethodName,
                    ].join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  if (sale.downPayment > 0) ...[
                    const SizedBox(height: 2),
                    Text(
                      '${l10n.downPaymentAtSale}: ${formatMoney(sale.downPayment)}',
                      style: context.texts.labelSmall,
                    ),
                  ],
                  if (sale.nextReminderDate != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      '${l10n.reminderDateLabel}: ${formatDateOnly(sale.nextReminderDate)}',
                      style: context.texts.labelSmall,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: ShopTokens.sm),
            Text(
              formatMoney(sale.total),
              style: ShopTheme.mono(
                context,
                size: 14,
                weight: FontWeight.w600,
                color: sale.voided ? colors.onSurfaceVariant : null,
              ),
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

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({required this.payment});

  final CustomerPaymentRecord payment;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final shop = context.shopColors;
    return Padding(
      padding: const EdgeInsets.all(ShopTokens.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle_outline, size: 20, color: shop.success),
          const SizedBox(width: ShopTokens.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  payment.paymentMethodName.isEmpty
                      ? l10n.udhaarPaymentHistoryLabel
                      : payment.paymentMethodName,
                  style: context.texts.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    formatShopDateTime(payment.createdAt),
                    if (payment.paidDate != null)
                      '${l10n.emiPaidDateLabel}: ${formatDateOnly(payment.paidDate)}',
                    if ((payment.note ?? '').trim().isNotEmpty)
                      payment.note!.trim(),
                  ].join(' · '),
                  style: context.texts.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: ShopTokens.sm),
          Text(
            formatMoney(payment.amount),
            style: ShopTheme.mono(
              context,
              size: 14,
              weight: FontWeight.w600,
              color: shop.success,
            ),
          ),
        ],
      ),
    );
  }
}

class _PhoneTile extends StatelessWidget {
  const _PhoneTile({required this.phone});

  final CustomerPhoneEvent phone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final imei = (phone.imei ?? '').trim();
    return Padding(
      padding: const EdgeInsets.all(ShopTokens.md),
      child: Row(
        children: [
          Icon(Icons.phone_android, size: 20, color: colors.primary),
          const SizedBox(width: ShopTokens.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  phone.productName.isEmpty
                      ? l10n.oneUsedPhone
                      : phone.productName,
                  style: context.texts.titleSmall?.copyWith(
                    decoration: phone.voided ? TextDecoration.lineThrough : null,
                  ),
                ),
                if (imei.isNotEmpty)
                  Text(
                    imei,
                    style: ShopTheme.mono(
                      context,
                      size: 12,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                Text(
                  formatDateOnly(phone.date),
                  style: context.texts.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: ShopTokens.sm),
          Text(
            formatMoney(phone.amount),
            style: ShopTheme.mono(context, size: 13, weight: FontWeight.w500),
          ),
          if (phone.productId.isNotEmpty)
            IconButton(
              tooltip: l10n.phoneHistoryView,
              icon: const Icon(Icons.history, size: 18),
              onPressed: () =>
                  context.push('/more/phones/${phone.productId}'),
            ),
        ],
      ),
    );
  }
}

String _initial(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return '?';
  return trimmed.substring(0, 1).toUpperCase();
}
