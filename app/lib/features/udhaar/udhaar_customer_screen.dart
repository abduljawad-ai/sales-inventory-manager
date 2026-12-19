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
    final cleaned = (phone ?? '').trim();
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
                              if ((customer.phone ?? '').trim().isNotEmpty) ...[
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
                        if ((customer.phone ?? '').trim().isNotEmpty)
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
                  ],
                ),
              ),
            ),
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
                      _LedgerRow(entry: ledger.entries[i]),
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
  const _LedgerRow({required this.entry});

  final CustomerLedgerEntry entry;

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
      if (!entry.isPayment && itemCount > 0) l10n.itemsSoldUnits(itemCount),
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
