import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/page_header.dart';
import '../../shared/widgets/theme_toggle_button.dart';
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
      ).showSnackBar(SnackBar(content: Text(friendlyError(e, l10n))));
    }
  }

  Future<void> _edit(CustomerRecord customer) async {
    final l10n = AppLocalizations.of(context);
    final saved = await showCustomerFormDialog(
      context,
      existing: customer,
    );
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
    final customersAsync = ref.watch(adminCustomersProvider);

    return Scaffold(
      backgroundColor: colors.surface,
      body: Column(
        children: [
          ContextualHeader(
            title: l10n.customersTitle,
            backLabel: l10n.backLabel,
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/more');
              }
            },
            trailing: const ThemeToggleButton(compact: true),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 700;
                final pad = compact ? 12.0 : ShopTokens.page;

                final heading = PageHeader(
                  title: l10n.customersTitle,
                  subtitle: l10n.customersSubtitle,
                  trailing: FilledButton.icon(
                    onPressed: _add,
                    icon: const Icon(Icons.person_add_alt_1, size: 18),
                    label: Text(l10n.addCustomer),
                  ),
                );

                final search = TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: l10n.customersSearchHint,
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).deleteButtonTooltip,
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                );

                Widget content;
                if (!customersAsync.hasValue) {
                  if (customersAsync.hasError) {
                    content = ErrorState(
                      title: l10n.somethingWentWrong,
                      message: friendlyError(customersAsync.error!, l10n),
                      onRetry: () =>
                          ref.invalidate(adminCustomersProvider),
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
                      action: FilledButton.icon(
                        onPressed: _add,
                        icon: const Icon(Icons.person_add_alt_1, size: 18),
                        label: Text(l10n.addCustomer),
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
                      onRefresh: () => ref
                          .read(adminCustomersProvider.notifier)
                          .refresh(),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          pad,
                          ShopTokens.sm,
                          pad,
                          ShopTokens.section,
                        ),
                        children: [
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 900),
                              child: Card(
                                margin: EdgeInsets.zero,
                                clipBehavior: Clip.antiAlias,
                                child: Column(
                                  children: [
                                    for (var i = 0; i < visible.length; i++) ...[
                                      if (i > 0) const Divider(height: 1),
                                      _CustomerRow(
                                        customer: visible[i],
                                        compact: compact,
                                        onOpen: () => context.push(
                                          '/more/customers/${visible[i].id}',
                                        ),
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

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        pad,
                        compact ? 10 : ShopTokens.md,
                        pad,
                        0,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 900),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              heading,
                              const SizedBox(height: ShopTokens.md),
                              search,
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: ShopTokens.sm),
                    Expanded(child: content),
                  ],
                );
              },
            ),
          ),
        ],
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

    return InkWell(
      onTap: onOpen,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? ShopTokens.md : ShopTokens.lg,
          vertical: ShopTokens.md,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Text(
                _initial(customer.name),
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
                    customer.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.titleMedium,
                  ),
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      details,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelSmall?.copyWith(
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

String _initial(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return '?';
  return trimmed.substring(0, 1).toUpperCase();
}
