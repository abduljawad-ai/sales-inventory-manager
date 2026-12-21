import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/offline_actions.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/filter_pill.dart';
import '../../shared/widgets/v2_ui.dart';
import '../customers/customer_picker_dialog.dart';
import '../phones/phone_providers.dart';

class BuybackResult {
  const BuybackResult({
    required this.cost,
    this.sellerCustomerId,
    required this.condition,
    this.notes,
  });

  final double cost;
  final String? sellerCustomerId;
  final String condition;
  final String? notes;
}

/// Buy-back mode for a previously sold phone found by IMEI. Shows the existing
/// phone history, asks who brought it back and the new buying price.
Future<BuybackResult?> showBuybackDialog(
  BuildContext context, {
  required Map<String, dynamic> existing,
  double? initialCost,
  required String initialCondition,
  String? initialNotes,
}) {
  return showDialog<BuybackResult>(
    context: context,
    builder: (_) => _BuybackDialog(
      existing: existing,
      initialCost: initialCost,
      initialCondition: initialCondition,
      initialNotes: initialNotes,
    ),
  );
}

class _BuybackDialog extends ConsumerStatefulWidget {
  const _BuybackDialog({
    required this.existing,
    this.initialCost,
    required this.initialCondition,
    this.initialNotes,
  });

  final Map<String, dynamic> existing;
  final double? initialCost;
  final String initialCondition;
  final String? initialNotes;

  @override
  ConsumerState<_BuybackDialog> createState() => _BuybackDialogState();
}

class _BuybackDialogState extends ConsumerState<_BuybackDialog> {
  late final TextEditingController _cost;
  late final TextEditingController _notes;
  String? _sellerCustomerId;
  String? _sellerName;
  late String _condition;
  String? _error;

  @override
  void initState() {
    super.initState();
    final c = widget.initialCost;
    _cost = TextEditingController(
      text: c == null
          ? ''
          : c == c.roundToDouble()
          ? c.toStringAsFixed(0)
          : c.toString(),
    );
    _notes = TextEditingController(text: widget.initialNotes ?? '');
    _condition = widget.initialCondition.isEmpty
        ? 'used'
        : widget.initialCondition;
  }

  @override
  void dispose() {
    _cost.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickSeller() async {
    final l10n = AppLocalizations.of(context);
    final choice = await showCustomerPickerDialog(
      context,
      title: l10n.buybackSellerLabel,
      searchHint: l10n.customerPickerSearchHint,
      unknownLabel: l10n.customerPickerOldStock,
      unknownHelp: l10n.sellerNotRecorded,
      allowFreeText: false,
      allowUnknown: true,
      allowAdd: true,
      requireSaved: false,
    );
    if (choice == null || !mounted) return;
    setState(() {
      _sellerCustomerId = choice.isSaved ? choice.customerId : null;
      _sellerName = choice.isSaved ? choice.customerName : null;
      _error = null;
    });
  }

  void _submit() {
    if (!requireOnline(context, ref)) return;
    final l10n = AppLocalizations.of(context);
    final raw = _cost.text.trim().replaceAll(',', '');
    if (raw.isEmpty) {
      setState(() => _error = l10n.errPriceRequired);
      return;
    }
    final parsed = double.tryParse(raw);
    if (parsed == null) {
      setState(() => _error = l10n.errPriceInvalid);
      return;
    }
    if (parsed < 0) {
      setState(() => _error = l10n.errNumberNegative);
      return;
    }
    final note = _notes.text.trim();
    Navigator.of(context).pop(
      BuybackResult(
        cost: parsed,
        sellerCustomerId: _sellerCustomerId,
        condition: _condition,
        notes: note.isEmpty ? null : note,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final existing = widget.existing;
    final productId = existing['id'] as String;
    final historyAsync = ref.watch(phoneHistoryProvider(productId));
    final name = (existing['name'] as String?) ?? '';
    final imei = (existing['imei'] as String?) ?? '';

    return AlertDialog(
      title: Text(l10n.buybackTitle),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.buybackHelp,
                style: context.texts.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: ShopTokens.md),
              Container(
                padding: const EdgeInsets.all(ShopTokens.md),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: context.texts.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      imei.isEmpty ? l10n.phoneIdLabel : imei,
                      style: ShopTheme.mono(context, size: 13),
                    ),
                    const SizedBox(height: ShopTokens.xs),
                    Text(
                      l10n.phoneHistoryTitle,
                      style: context.texts.labelMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: ShopTokens.xs),
                    historyAsync.when(
                      loading: () =>
                          Text(l10n.loading, style: context.texts.labelSmall),
                      error: (_, _) => Text(
                        l10n.phoneHistoryNoEvents,
                        style: context.texts.labelSmall,
                      ),
                      data: (history) {
                        if (history.events.isEmpty) {
                          return Text(
                            l10n.phoneHistoryNoEvents,
                            style: context.texts.labelSmall,
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final e in history.events.take(6))
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        _eventLabel(l10n, e),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: context.texts.labelSmall,
                                      ),
                                    ),
                                    const SizedBox(width: ShopTokens.sm),
                                    Text(
                                      formatMoney(e.amount),
                                      style: ShopTheme.mono(context, size: 12),
                                    ),
                                    const SizedBox(width: ShopTokens.sm),
                                    Text(
                                      formatDateOnly(e.date),
                                      style: context.texts.labelSmall?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: ShopTokens.md),
              Text(
                l10n.buybackSellerLabel,
                style: context.texts.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: ShopTokens.xs),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _sellerName ?? l10n.customerPickerOldStock,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.bodyMedium,
                    ),
                  ),
                  V2Link(
                    label: _sellerCustomerId == null
                        ? l10n.customerPickButton
                        : l10n.saleCustomerPickerChange,
                    onTap: _pickSeller,
                  ),
                ],
              ),
              const SizedBox(height: ShopTokens.sm),
              TextField(
                controller: _cost,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.buyingPriceLabel,
                  prefixText: 'Rs ',
                ),
              ),
              const SizedBox(height: ShopTokens.md),
              Text(
                l10n.conditionLabel,
                style: context.texts.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: ShopTokens.xs),
              Wrap(
                spacing: ShopTokens.sm,
                runSpacing: ShopTokens.sm,
                children: [
                  for (final (value, label) in [
                    ('new', l10n.conditionNew),
                    ('used', l10n.conditionUsed),
                    ('refurbished', l10n.conditionRefurbished),
                  ])
                    FilterPill(
                      label: label,
                      compact: true,
                      selected: _condition == value,
                      onTap: () => setState(() => _condition = value),
                    ),
                ],
              ),
              const SizedBox(height: ShopTokens.md),
              TextField(
                controller: _notes,
                maxLines: 2,
                decoration: InputDecoration(labelText: l10n.notesLabel),
              ),
              if (_error != null) ...[
                const SizedBox(height: ShopTokens.sm),
                Text(
                  _error!,
                  style: context.texts.bodyMedium?.copyWith(
                    color: colors.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      actions: [
        V2Button(
          label: l10n.cancelButton,
          variant: V2ButtonVariant.ghost,
          small: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
        V2Button(
          label: l10n.buybackButton,
          variant: V2ButtonVariant.primary,
          small: true,
          onPressed: _submit,
        ),
      ],
    );
  }
}

String _eventLabel(AppLocalizations l10n, PhoneHistoryEvent e) {
  if (e.isSale) {
    final buyer = (e.buyerName ?? '').trim();
    final label = l10n.phoneHistorySold(
      buyer.isEmpty ? l10n.phoneHistoryUnknownBuyer : buyer,
    );
    return e.voided ? '$label · ${l10n.phoneHistoryCancelledSale}' : label;
  }
  final seller = (e.sellerName ?? '').trim();
  final who = seller.isEmpty ? l10n.sellerNotRecorded : seller;
  if (e.purchaseKind == 'buyback') return l10n.phoneHistoryBoughtBack(who);
  if (e.purchaseKind == 'old_stock') return l10n.phoneHistoryOldStock;
  return l10n.phoneHistoryBought(who);
}
