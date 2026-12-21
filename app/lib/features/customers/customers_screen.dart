import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/offline_actions.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/v2_ui.dart';
import '../sales/sale_rules.dart';
import 'customer_form_dialog.dart';
import 'customer_providers.dart';

/// Admin Customers list: search, balances and add/edit/delete.
class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (!requireOnline(context, ref)) return;
    final l10n = AppLocalizations.of(context);
    final saved = await showCustomerFormDialog(context);
    if (saved == null || !mounted) return;
    ref.invalidate(adminCustomersProvider);
    ref.invalidate(customerPickerProvider);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.customerSaved)));
  }

  Future<void> _delete(CustomerRecord customer) async {
    if (!requireOnline(context, ref)) return;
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
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.customerDeleted)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(setupError(e, l10n))));
    }
  }

  Future<void> _edit(CustomerRecord customer) async {
    if (!requireOnline(context, ref)) return;
    final l10n = AppLocalizations.of(context);
    final saved = await showCustomerFormDialog(context, existing: customer);
    if (saved == null || !mounted) return;
    ref.invalidate(adminCustomersProvider);
    ref.invalidate(customerPickerProvider);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.customerSaved)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isWide = context.isWide;
    final customersAsync = ref.watch(adminCustomersProvider);

    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/more');
      }
    }

    final header = V2PageHeader(
      leading: Align(
        alignment: Alignment.centerLeft,
        child: V2Link(label: l10n.backLabel, onTap: goBack),
      ),
      title: l10n.customersTitle,
      subtitle: l10n.customersSubtitle,
      actions: [
        V2Button(
          label: l10n.addCustomer,
          icon: Icons.person_add_alt_1,
          variant: V2ButtonVariant.primary,
          small: !isWide,
          onPressed: _add,
        ),
      ],
    );

    final search = V2SearchField(
      controller: _search,
      hint: l10n.customersSearchHint,
      onChanged: (v) => setState(() => _query = v),
    );

    Widget content;
    if (!customersAsync.hasValue) {
      if (customersAsync.hasError) {
        content = ErrorState(
          title: l10n.somethingWentWrong,
          message: friendlyError(customersAsync.error!, l10n),
          onRetry: () => ref.invalidate(adminCustomersProvider),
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
    } else {
      final all = customersAsync.requireValue;
      final visible = filterCustomers(all, _query);
      if (all.isEmpty) {
        content = EmptyState(
          title: l10n.customersTitle,
          message: l10n.customersEmpty,
          icon: Icons.people_outline,
          action: V2Button(
            label: l10n.addCustomer,
            icon: Icons.person_add_alt_1,
            variant: V2ButtonVariant.primary,
            onPressed: _add,
          ),
        );
      } else if (visible.isEmpty) {
        content = EmptyState(
          title: l10n.customersTitle,
          message: l10n.customersNoMatches,
          icon: Icons.search_off,
        );
      } else {
        content = RefreshIndicator(
          onRefresh: () => ref.read(adminCustomersProvider.notifier).refresh(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              isWide ? 16 : 12,
              4,
              isWide ? 16 : 12,
              24,
            ),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: V2Card(
                    padding: EdgeInsets.zero,
                    clip: true,
                    child: Column(
                      children: [
                        for (var i = 0; i < visible.length; i++) ...[
                          if (i > 0)
                            Divider(height: 1, color: colors.outlineVariant),
                          _CustomerRow(
                            customer: visible[i],
                            compact: !isWide,
                            onOpen: () =>
                                context.push('/customers/${visible[i].id}'),
                            onEdit: () => _edit(visible[i]),
                            onDelete: () => _delete(visible[i]),
                          ),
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
    }

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                isWide ? 16 : 12,
                isWide ? 16 : 12,
                isWide ? 16 : 12,
                0,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      header,
                      SizedBox(height: isWide ? 14 : 10),
                      search,
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(height: isWide ? 12 : 8),
            Expanded(child: content),
          ],
        ),
      ),
    );
  }
}

class _CustomerRow extends StatelessWidget {
  const _CustomerRow({
    required this.customer,
    required this.compact,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  final CustomerRecord customer;
  final bool compact;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final shop = context.shopColors;
    final balance = customer.balance;
    final owes = balance > 0.005;
    final advance = balance < -0.005;
    final details = <String>[
      if ((customer.phone ?? '').trim().isNotEmpty) customer.phone!.trim(),
      if ((customer.cnic ?? '').trim().isNotEmpty) customer.cnic!.trim(),
    ].join(' · ');

    final balanceWidget = owes
        ? Text(
            l10n.customerListBalanceOwes(formatMoney(balance)),
            style: context.texts.labelMedium?.copyWith(
              color: shop.warning,
              fontWeight: FontWeight.w600,
            ),
          )
        : advance
        ? Text(
            l10n.customerListBalanceAdvance(formatMoney(-balance)),
            style: context.texts.labelMedium?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w600,
            ),
          )
        : Text(
            l10n.customerPaidUp,
            style: context.texts.labelSmall?.copyWith(color: shop.success),
          );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        hoverColor: colors.surfaceContainerLow,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 16,
            vertical: compact ? 10 : 12,
          ),
          child: Row(
            children: [
              V2Avatar(name: customer.name, size: compact ? 34 : 38),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      customer.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleSmall,
                    ),
                    if (details.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        details,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    balanceWidget,
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: l10n.editButton,
                icon: Icon(Icons.more_vert, color: colors.onSurfaceVariant),
                onSelected: (value) {
                  if (value == 'edit') onEdit();
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Text(l10n.editCustomerTitle),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      l10n.deleteButton,
                      style: TextStyle(color: colors.error),
                    ),
                  ),
                ],
              ),
              if (!compact)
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
