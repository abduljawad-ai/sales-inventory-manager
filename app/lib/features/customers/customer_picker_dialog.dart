import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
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
  });

  CustomerChoice.saved(CustomerPickerItem item)
    : this._(
        kind: CustomerChoiceKind.saved,
        customerId: item.id,
        customerName: item.name,
        customerPhone: item.phone,
      );

  CustomerChoice.freeText(String name)
    : this._(kind: CustomerChoiceKind.freeText, customerName: name);

  CustomerChoice.unknown()
    : this._(kind: CustomerChoiceKind.unknown);

  final CustomerChoiceKind kind;
  final String? customerId;
  final String? customerName;
  final String? customerPhone;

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
              TextButton(
                onPressed: () => ref.invalidate(customerPickerProvider),
                child: Text(l10n.tryAgain),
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
            ListTile(
              leading: Icon(Icons.edit_outlined, color: colors.primary),
              title: Text(l10n.customerUseTypedName),
              subtitle: Text(typed),
              onTap: () => Navigator.of(
                context,
              ).pop(CustomerChoice.freeText(typed)),
            ),
            const Divider(height: 1),
          ],
          if (allowUnknown) ...[
            ListTile(
              leading: Icon(Icons.person_off_outlined, color: colors.primary),
              title: Text(widget.unknownLabel ?? l10n.unknownCustomerLabel),
              subtitle: Text(widget.unknownHelp ?? l10n.customerUnknownHelp),
              onTap: () => Navigator.of(context).pop(CustomerChoice.unknown()),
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
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                  child: Text(_initial(item.name)),
                ),
                title: Text(item.name),
                subtitle: (item.phone ?? '').trim().isEmpty
                    ? null
                    : Text(item.phone!.trim()),
                trailing: Icon(
                  Icons.chevron_right,
                  color: colors.onSurfaceVariant,
                ),
                onTap: () =>
                    Navigator.of(context).pop(CustomerChoice.saved(item)),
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
            TextField(
              controller: _search,
              autofocus: true,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                hintText: widget.searchHint ?? l10n.customerSearchOrTypeHint,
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
                child: TextButton.icon(
                  onPressed: _adding ? null : _addCustomer,
                  icon: _adding
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.person_add_alt_1_outlined, size: 18),
                  label: Text(l10n.customerInlineAdd),
                ),
              ),
            ],
            const SizedBox(height: ShopTokens.sm),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(child: listBody),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.closeButton),
        ),
      ],
    );
  }
}

String _initial(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return '?';
  return trimmed.substring(0, 1).toUpperCase();
}
