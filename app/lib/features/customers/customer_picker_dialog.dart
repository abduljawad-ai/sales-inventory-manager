import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/offline_actions.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/v2_ui.dart';
import '../sales/sale_rules.dart';
import 'customer_form_dialog.dart';
import 'customer_providers.dart';

enum CustomerChoiceKind { saved, freeText, unknown }

/// Result of the shared customer/seller picker.
class CustomerChoice {
  CustomerChoice._({
    required this.kind,
    this.customerId,
    this.customerName,
    this.customerPhone,
    this.customerCnic,
  });

  CustomerChoice.saved(CustomerPickerItem item)
    : this._(
        kind: CustomerChoiceKind.saved,
        customerId: item.id,
        customerName: item.name,
        customerPhone: item.phone,
        customerCnic: item.cnic,
      );

  CustomerChoice.freeText(String name)
    : this._(kind: CustomerChoiceKind.freeText, customerName: name);

  CustomerChoice.unknown() : this._(kind: CustomerChoiceKind.unknown);

  final CustomerChoiceKind kind;
  final String? customerId;
  final String? customerName;
  final String? customerPhone;
  final String? customerCnic;

  bool get isSaved => kind == CustomerChoiceKind.saved;
  bool get isUnknown => kind == CustomerChoiceKind.unknown;
}

/// Shared customer picker used at sale time, seller selection and the sale
/// customer editor. Employees only ever receive id, name and phone from
/// `customer_picker()`; they can never add or edit saved customers.
Future<CustomerChoice?> showCustomerPickerDialog(
  BuildContext context, {
  String? title,
  String? searchHint,
  String? unknownLabel,
  String? unknownHelp,
  bool allowFreeText = true,
  bool allowUnknown = true,
  bool allowAdd = false,
  bool requireSaved = false,
}) {
  return showDialog<CustomerChoice>(
    context: context,
    builder: (_) => _CustomerPickerDialog(
      title: title,
      searchHint: searchHint,
      unknownLabel: unknownLabel,
      unknownHelp: unknownHelp,
      allowFreeText: allowFreeText,
      allowUnknown: allowUnknown,
      allowAdd: allowAdd,
      requireSaved: requireSaved,
    ),
  );
}

class _CustomerPickerDialog extends ConsumerStatefulWidget {
  const _CustomerPickerDialog({
    this.title,
    this.searchHint,
    this.unknownLabel,
    this.unknownHelp,
    required this.allowFreeText,
    required this.allowUnknown,
    required this.allowAdd,
    required this.requireSaved,
  });

  final String? title;
  final String? searchHint;
  final String? unknownLabel;
  final String? unknownHelp;
  final bool allowFreeText;
  final bool allowUnknown;
  final bool allowAdd;
  final bool requireSaved;

  @override
  ConsumerState<_CustomerPickerDialog> createState() =>
      _CustomerPickerDialogState();
}

class _CustomerPickerDialogState extends ConsumerState<_CustomerPickerDialog> {
  final _search = TextEditingController();
  String _query = '';
  bool _adding = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _addCustomer() async {
    if (_adding) return;
    if (!requireOnline(context, ref)) return;
    setState(() => _adding = true);
    final saved = await showCustomerFormDialog(context);
    if (!mounted) return;
    setState(() => _adding = false);
    if (saved != null) {
      Navigator.of(context).pop(CustomerChoice.saved(saved));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final pickerAsync = ref.watch(customerPickerProvider);
    final typed = _search.text.trim();
    final allowTyped = widget.allowFreeText && !widget.requireSaved;
    final allowUnknown = widget.allowUnknown && !widget.requireSaved;

    Widget listBody;
    if (!pickerAsync.hasValue) {
      if (pickerAsync.hasError) {
        listBody = Padding(
          padding: const EdgeInsets.all(ShopTokens.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                friendlyError(pickerAsync.error!, l10n),
                textAlign: TextAlign.center,
                style: context.texts.bodyMedium?.copyWith(color: colors.error),
              ),
              const SizedBox(height: ShopTokens.sm),
              V2Button(
                label: l10n.tryAgain,
                small: true,
                onPressed: () => ref.invalidate(customerPickerProvider),
              ),
            ],
          ),
        );
      } else {
        listBody = const Padding(
          padding: EdgeInsets.all(ShopTokens.xl),
          child: Center(child: CircularProgressIndicator()),
        );
      }
    } else {
      final all = pickerAsync.requireValue;
      final matches = filterCustomerPicker(all, _query);
      listBody = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (allowTyped && typed.isNotEmpty) ...[
            Material(
              color: Colors.transparent,
              child: ListTile(
                dense: true,
                leading: Icon(
                  Icons.edit_outlined,
                  size: 20,
                  color: colors.primary,
                ),
                title: Text(
                  l10n.customerUseTypedName,
                  style: context.texts.labelLarge,
                ),
                subtitle: Text(
                  typed,
                  style: context.texts.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                onTap: () =>
                    Navigator.of(context).pop(CustomerChoice.freeText(typed)),
              ),
            ),
            const Divider(height: 1),
          ],
          if (allowUnknown) ...[
            Material(
              color: Colors.transparent,
              child: ListTile(
                dense: true,
                leading: Icon(
                  Icons.person_off_outlined,
                  size: 20,
                  color: colors.primary,
                ),
                title: Text(
                  widget.unknownLabel ?? l10n.unknownCustomerLabel,
                  style: context.texts.labelLarge,
                ),
                subtitle: Text(
                  widget.unknownHelp ?? l10n.customerUnknownHelp,
                  style: context.texts.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                onTap: () =>
                    Navigator.of(context).pop(CustomerChoice.unknown()),
              ),
            ),
            const Divider(height: 1),
          ],
          if (matches.isEmpty)
            Padding(
              padding: const EdgeInsets.all(ShopTokens.lg),
              child: Text(
                all.isEmpty
                    ? l10n.customerPickerNoCustomers
                    : l10n.customerPickerNoMatches,
                style: context.texts.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else
            for (final item in matches) ...[
              Material(
                color: Colors.transparent,
                child: ListTile(
                  dense: true,
                  leading: V2Avatar(name: item.name, size: 32),
                  title: Text(item.name, style: context.texts.labelLarge),
                  subtitle: (item.phone ?? '').trim().isEmpty
                      ? null
                      : Text(
                          item.phone!.trim(),
                          style: context.texts.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                  trailing: Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),
                  onTap: () =>
                      Navigator.of(context).pop(CustomerChoice.saved(item)),
                ),
              ),
              if (item != matches.last) const Divider(height: 1),
            ],
        ],
      );
    }

    return AlertDialog(
      title: Text(widget.title ?? l10n.customerPickerTitle),
      content: SizedBox(
        width: 440,
        height: MediaQuery.sizeOf(context).height * 0.55,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            V2SearchField(
              controller: _search,
              autofocus: true,
              hint: widget.searchHint ?? l10n.customerSearchOrTypeHint,
              onChanged: (v) => setState(() => _query = v),
              onSubmitted: (v) {
                final name = v.trim();
                if (name.isNotEmpty && allowTyped) {
                  Navigator.of(context).pop(CustomerChoice.freeText(name));
                }
              },
            ),
            if (widget.allowAdd) ...[
              const SizedBox(height: ShopTokens.sm),
              Align(
                alignment: Alignment.centerLeft,
                child: V2Button(
                  label: l10n.customerInlineAdd,
                  icon: _adding ? null : Icons.person_add_alt_1_outlined,
                  variant: V2ButtonVariant.ghost,
                  small: true,
                  onPressed: _adding ? null : _addCustomer,
                ),
              ),
              if (_adding)
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: LinearProgressIndicator(minHeight: 2),
                ),
            ],
            const SizedBox(height: ShopTokens.sm),
            const Divider(height: 1),
            Expanded(child: SingleChildScrollView(child: listBody)),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      actions: [
        V2Button(
          label: l10n.closeButton,
          variant: V2ButtonVariant.ghost,
          small: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
