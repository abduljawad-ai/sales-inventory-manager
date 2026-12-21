import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/filter_pill.dart';

/// Same normalization as SQL `normalize_phone_id`: uppercase, no spaces/dashes.
String normalizePhoneId(String? input) =>
    (input ?? '').replaceAll(RegExp(r'[\s-]+'), '').toUpperCase();

/// Client mirror of the server identity rule: at least one IMEI, and when both
/// are filled they must differ.
String? validatePhoneImeis(
  String? imei1,
  String? imei2,
  AppLocalizations l10n,
) {
  final a = normalizePhoneId(imei1);
  final b = normalizePhoneId(imei2);
  if (a.isEmpty && b.isEmpty) return l10n.phoneImeiRequired;
  if (a.isNotEmpty && b.isNotEmpty && a == b) return l10n.phoneImeiDifferent;
  return null;
}

/// Shared IMEI 1 / IMEI 2 fields used by Phones → Add/Edit/Buy and by the
/// Inventory "one used phone" option.
class PhoneImeiFields extends StatelessWidget {
  const PhoneImeiFields({
    super.key,
    required this.imei1,
    required this.imei2,
    this.enabled = true,
    this.lockImei1 = false,
    this.lockImei2 = false,
    this.onChanged,
    this.focusNode1,
    this.focusNode2,
  });

  final TextEditingController imei1;
  final TextEditingController imei2;
  final bool enabled;
  final bool lockImei1;
  final bool lockImei2;
  final VoidCallback? onChanged;
  final FocusNode? focusNode1;
  final FocusNode? focusNode2;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    Widget field({
      required TextEditingController controller,
      required String label,
      required bool locked,
      String? helper,
      FocusNode? focusNode,
    }) {
      return TextFormField(
        controller: controller,
        focusNode: focusNode,
        enabled: enabled,
        readOnly: locked,
        textCapitalization: TextCapitalization.characters,
        textInputAction: TextInputAction.next,
        onChanged: (_) => onChanged?.call(),
        decoration: InputDecoration(labelText: label, helperText: helper),
        validator: (v) {
          if (controller == imei1) {
            return validatePhoneImeis(imei1.text, imei2.text, l10n);
          }
          return null;
        },
      );
    }

    final first = field(
      controller: imei1,
      label: l10n.phoneImei1Label,
      locked: lockImei1,
      focusNode: focusNode1,
    );
    final second = field(
      controller: imei2,
      label: l10n.phoneImei2Label,
      locked: lockImei2,
      focusNode: focusNode2,
      helper: l10n.phoneImeiHelper,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 420) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first),
              const SizedBox(width: 10),
              Expanded(child: second),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [first, const SizedBox(height: 10), second],
        );
      },
    );
  }
}

/// Condition pills shared by phone forms (Used / New / Refurbished).
class PhoneConditionPills extends StatelessWidget {
  const PhoneConditionPills({
    super.key,
    required this.condition,
    required this.onChanged,
    this.enabled = true,
  });

  final String condition;
  final ValueChanged<String> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget pill(String value, String label) => FilterPill(
      label: label,
      selected: condition == value,
      compact: true,
      onTap: enabled ? () => onChanged(value) : null,
    );
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        pill('used', l10n.conditionUsed),
        pill('new', l10n.conditionNew),
        pill('refurbished', l10n.conditionRefurbished),
      ],
    );
  }
}

String conditionLabel(AppLocalizations l10n, String condition) =>
    switch (condition) {
      'new' => l10n.conditionNew,
      'refurbished' => l10n.conditionRefurbished,
      _ => l10n.conditionUsed,
    };

/// "IMEI1 · IMEI2" or the first available identifier.
String phoneImeiLine(Product p) {
  final parts = <String>[
    if ((p.imei ?? '').trim().isNotEmpty) p.imei!.trim(),
    if ((p.imei2 ?? '').trim().isNotEmpty) p.imei2!.trim(),
  ];
  return parts.join(' · ');
}
