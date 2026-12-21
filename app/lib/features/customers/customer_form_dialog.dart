import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/offline_actions.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/v2_ui.dart';
import 'customer_providers.dart';

/// Opens the admin customer create/edit dialog. Returns the saved customer
/// (id, name, phone) or null when cancelled.
Future<CustomerPickerItem?> showCustomerFormDialog(
  BuildContext context, {
  CustomerRecord? existing,
}) {
  return showDialog<CustomerPickerItem>(
    context: context,
    builder: (_) => _CustomerFormDialog(existing: existing),
  );
}

class _CustomerFormDialog extends ConsumerStatefulWidget {
  const _CustomerFormDialog({this.existing});

  final CustomerRecord? existing;

  @override
  ConsumerState<_CustomerFormDialog> createState() =>
      _CustomerFormDialogState();
}

class _CustomerFormDialogState extends ConsumerState<_CustomerFormDialog> {
  late final TextEditingController _name;
  late final TextEditingController _cnic;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _email;
  late final TextEditingController _notes;
  late final TextEditingController _opening;

  String? _error;
  bool _busy = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final c = widget.existing;
    _name = TextEditingController(text: c?.name ?? '');
    _cnic = TextEditingController(text: c?.cnic ?? '');
    _phone = TextEditingController(text: c?.phone ?? '');
    _address = TextEditingController(text: c?.address ?? '');
    _email = TextEditingController(text: c?.email ?? '');
    _notes = TextEditingController(text: c?.notes ?? '');
    _opening = TextEditingController(
      text: c != null && c.openingBalance != 0
          ? _numText(c.openingBalance)
          : '',
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _cnic.dispose();
    _phone.dispose();
    _address.dispose();
    _email.dispose();
    _notes.dispose();
    _opening.dispose();
    super.dispose();
  }

  String _numText(double value) {
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    return value.toStringAsFixed(2);
  }

  Future<void> _save() async {
    if (_busy) return;
    if (!requireOnline(context, ref)) return;
    final l10n = AppLocalizations.of(context);
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = l10n.customerNameRequiredMessage);
      return;
    }
    final openingRaw = _opening.text.trim().replaceAll(',', '');
    double opening = 0;
    if (openingRaw.isNotEmpty) {
      final parsed = double.tryParse(openingRaw);
      if (parsed == null) {
        setState(() => _error = l10n.emiDownPaymentInvalid);
        return;
      }
      if (parsed < 0) {
        setState(() => _error = l10n.errNumberNegative);
        return;
      }
      opening = parsed;
    }

    final cnic = normalizeCnic(_cnic.text);
    final fields = <String, dynamic>{
      'name': name,
      'cnic': cnic,
      'phone': _phone.text.trim(),
      'address': _address.text.trim(),
      'email': _email.text.trim(),
      'notes': _notes.text.trim(),
      'opening_balance': opening,
    };

    setState(() {
      _busy = true;
      _error = null;
    });

    final repo = ref.read(customerRepositoryProvider);
    try {
      String id;
      if (_isEdit) {
        id = widget.existing!.id;
        await repo.adminUpdateCustomer(id, fields);
        ref.invalidate(customerProfileProvider(id));
      } else {
        id = await repo.adminCreateCustomer(fields);
      }
      ref.invalidate(adminCustomersProvider);
      ref.invalidate(customerPickerProvider);
      if (!mounted) return;
      final item = CustomerPickerItem(
        id: id,
        name: name,
        phone: fields['phone'] as String?,
        cnic: cnic.isEmpty ? null : cnic,
      );
      Navigator.of(context).pop(item);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = setupError(e, l10n);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return AlertDialog(
      title: Text(_isEdit ? l10n.editCustomerTitle : l10n.newCustomerTitle),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.customerFormHelp,
                style: context.texts.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: ShopTokens.md),
              TextField(
                controller: _name,
                enabled: !_busy,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: '${l10n.nameLabel} *'),
              ),
              const SizedBox(height: ShopTokens.md),
              TextField(
                controller: _cnic,
                enabled: !_busy,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l10n.customerCnicLabel),
              ),
              const SizedBox(height: ShopTokens.md),
              TextField(
                controller: _phone,
                enabled: !_busy,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.customerMobileLabel,
                ),
              ),
              const SizedBox(height: ShopTokens.md),
              TextField(
                controller: _address,
                enabled: !_busy,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.customerAddressLabel,
                ),
              ),
              const SizedBox(height: ShopTokens.md),
              TextField(
                controller: _email,
                enabled: !_busy,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l10n.customerEmailLabel),
              ),
              const SizedBox(height: ShopTokens.md),
              TextField(
                controller: _notes,
                enabled: !_busy,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 2,
                decoration: InputDecoration(labelText: l10n.customerNotesLabel),
              ),
              const SizedBox(height: ShopTokens.md),
              TextField(
                controller: _opening,
                enabled: !_busy,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.customerOpeningBalanceLabel,
                  prefixText: 'Rs ',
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
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
        V2Button(
          label: _busy ? l10n.savingLabel : l10n.saveButton,
          variant: V2ButtonVariant.primary,
          small: true,
          onPressed: _busy ? null : _save,
        ),
      ],
    );
  }
}
