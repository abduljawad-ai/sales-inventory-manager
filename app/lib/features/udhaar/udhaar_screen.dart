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
import '../../shared/widgets/price_text.dart';
import '../sales/sale_rules.dart';
import 'udhaar_customer_screen.dart';
import 'udhaar_providers.dart';

/// Admin Udhaar tab: total owed, customers who owe (biggest first), search
/// by name or phone, and a split detail view on wide screens.
class UdhaarScreen extends ConsumerStatefulWidget {
  const UdhaarScreen({super.key});

  @override
  ConsumerState<UdhaarScreen> createState() => _UdhaarScreenState();
}

class _UdhaarScreenState extends ConsumerState<UdhaarScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  UdhaarDueFilter _dueFilter = UdhaarDueFilter.all;
  String? _selectedId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<UdhaarCustomer> _filter(List<UdhaarCustomer> all) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all
        .where(
          (c) =>
              c.name.toLowerCase().contains(q) ||
              (c.phone ?? '').toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final customersAsync = ref.watch(udhaarCustomersProvider);

    return Scaffold(
      backgroundColor: colors.surface,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final compact = width < 600;
          final split = width >= 1000;
          final pad = compact ? 12.0 : ShopTokens.page;

          final header = Padding(
            padding: EdgeInsets.fromLTRB(
              pad,
              compact ? 12 : ShopTokens.page,
              pad,
              compact ? 10 : ShopTokens.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.navUdhaar,
                  style: compact
                      ? context.texts.headlineMedium
                      : context.texts.headlineLarge,
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.udhaarSubtitle,
                  style: compact
                      ? context.texts.labelSmall
                      : context.texts.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                ),
              ],
            ),
          );

          if (!customersAsync.hasValue) {
            if (customersAsync.hasError) {
              return ErrorState(
                title: l10n.somethingWentWrong,
                message: friendlyError(customersAsync.error!, l10n),
                onRetry: () =>
                    ref.read(udhaarCustomersProvider.notifier).refresh(),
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

          final today = shopToday();
          final all = customersAsync.requireValue;
          var visible = _filter(all)
              .where((c) => matchesUdhaarDueFilter(c, _dueFilter, today))
              .toList();
          if (_dueFilter != UdhaarDueFilter.all) {
            visible = sortUdhaarByDue(visible);
          }
          final totalOwed = all.fold<double>(0, (sum, c) => sum + c.balance);

          final totalCard = Padding(
            padding: EdgeInsets.symmetric(horizontal: pad),
            child: Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: EdgeInsets.all(
                  compact ? ShopTokens.md : ShopTokens.lg,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.udhaarTotalOwed,
                            style: context.texts.labelSmall,
                          ),
                          const SizedBox(height: 2),
                          PriceText(
                            totalOwed,
                            size: compact ? 22 : 28,
                            weight: FontWeight.w700,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.udhaarOwedSubtitle(all.length),
                            style: context.texts.labelSmall,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(
                          ShopTokens.radiusControl,
                        ),
                      ),
                      child: Icon(
                        Icons.account_balance_wallet_outlined,
                        color: colors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );

          Widget buildSearchField({required bool embedded}) => Padding(
            padding: EdgeInsets.fromLTRB(
              embedded ? 0 : pad,
              embedded ? 0 : ShopTokens.md,
              embedded ? 0 : pad,
              ShopTokens.sm,
            ),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.udhaarSearchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).deleteButtonTooltip,
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          );

          Widget buildFilterRow({required bool embedded}) => SizedBox(
            height: 44,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: embedded ? 0 : pad),
              child: Row(
                children: [
                  for (final (value, label) in [
                    (UdhaarDueFilter.all, l10n.udhaarFilterAll),
                    (UdhaarDueFilter.overdue, l10n.udhaarFilterOverdue),
                    (UdhaarDueFilter.dueToday, l10n.udhaarFilterDueToday),
                    (UdhaarDueFilter.upcoming, l10n.udhaarFilterUpcoming),
                    (UdhaarDueFilter.noDate, l10n.udhaarFilterNoDate),
                  ]) ...[
                    if (value != UdhaarDueFilter.all)
                      const SizedBox(width: 6),
                    FilterPill(
                      label: label,
                      compact: compact,
                      selected: _dueFilter == value,
                      onTap: () => setState(() => _dueFilter = value),
                    ),
                  ],
                ],
              ),
            ),
          );

          if (all.isEmpty) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                totalCard,
                Expanded(
                  child: EmptyState(
                    title: l10n.navUdhaar,
                    message: l10n.udhaarEmpty,
                    icon: Icons.account_balance_wallet_outlined,
                  ),
                ),
              ],
            );
          }

          final selectedId =
              (_selectedId != null && all.any((c) => c.id == _selectedId))
              ? _selectedId!
              : (visible.isNotEmpty ? visible.first.id : all.first.id);

          final listCard = Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: visible.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(ShopTokens.xl),
                    child: Text(
                      _query.trim().isEmpty
                          ? l10n.udhaarNoFilterMatches
                          : l10n.udhaarNoMatches,
                      textAlign: TextAlign.center,
                      style: context.texts.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < visible.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        _CustomerRow(
                          customer: visible[i],
                          compact: compact,
                          today: today,
                          selected: split && visible[i].id == selectedId,
                          onTap: split
                              ? () =>
                                    setState(() => _selectedId = visible[i].id)
                              : () => context.push('/udhaar/${visible[i].id}'),
                        ),
                      ],
                    ],
                  ),
          );

          Future<void> refreshUdhaar() =>
              ref.read(udhaarCustomersProvider.notifier).refresh();

          if (split) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                totalCard,
                const SizedBox(height: ShopTokens.md),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      pad,
                      0,
                      pad,
                      ShopTokens.page,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              buildSearchField(embedded: true),
                              buildFilterRow(embedded: true),
                              const SizedBox(height: ShopTokens.sm),
                              Expanded(
                                child: RefreshIndicator(
                                  onRefresh: refreshUdhaar,
                                  child: ListView(
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.only(
                                      bottom: ShopTokens.section,
                                    ),
                                    children: [listCard],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: ShopTokens.lg),
                        Expanded(
                          flex: 6,
                          child: Card(
                            margin: EdgeInsets.zero,
                            clipBehavior: Clip.antiAlias,
                            child: visible.isEmpty
                                ? EmptyState(
                                    title: l10n.udhaarNoFilterMatches,
                                    icon: Icons.filter_alt_off_outlined,
                                  )
                                : UdhaarCustomerBody(
                                    customerId: selectedId,
                                    embedded: true,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              totalCard,
              Expanded(
                child: RefreshIndicator(
                  onRefresh: refreshUdhaar,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: ShopTokens.section),
                    children: [
                      buildSearchField(embedded: false),
                      buildFilterRow(embedded: false),
                      const SizedBox(height: ShopTokens.sm),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: pad),
                        child: listCard,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CustomerRow extends StatelessWidget {
  const _CustomerRow({
    required this.customer,
    required this.compact,
    required this.today,
    required this.selected,
    required this.onTap,
  });

  final UdhaarCustomer customer;
  final bool compact;
  final DateTime today;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    return Material(
      color: selected ? colors.surfaceContainerLow : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? ShopTokens.md : ShopTokens.lg,
            vertical: compact ? 10 : ShopTokens.md,
          ),
          child: Row(
            children: [
              Container(
                width: compact ? 38 : 42,
                height: compact ? 38 : 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  _initials(customer.name),
                  style: context.texts.labelMedium?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: ShopTokens.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customer.name.isEmpty ? l10n.customerLabel : customer.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleMedium,
                    ),
                    if ((customer.phone ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        customer.phone!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (customer.effectiveDueDate != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        _dueLine(
                          l10n,
                          customer.effectiveDueDate!,
                          today,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.labelSmall?.copyWith(
                          color: _dueColor(context, customer.effectiveDueDate!, today),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: ShopTokens.sm),
              PriceText(
                customer.balance,
                size: compact ? 14 : 15,
                weight: FontWeight.w600,
                color: context.shopColors.warning,
              ),
              if (!compact)
                Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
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
