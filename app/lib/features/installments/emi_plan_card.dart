import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/offline_actions.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/v2_ui.dart';
import '../customers/customer_providers.dart';
import '../dashboard/dashboard_providers.dart';
import '../sales/installment_math.dart';
import '../udhaar/udhaar_providers.dart';
import 'installment_providers.dart';

/// Shared payment-plan card used on the customer profile, Udhaar customer
/// screen and Installments → plan detail. Unpaid months can be edited (amount
/// rebalances other unpaid months via the shared math helper) or all unpaid
/// dates can be moved together.
class EmiPlanCard extends ConsumerWidget {
  const EmiPlanCard({
    super.key,
    required this.plan,
    required this.today,
    this.showHeader = true,
  });

  final EmiPlan plan;
  final DateTime today;

  /// When false only the schedule rows and actions are shown (used by the
  /// plan detail page which already renders its own summary header).
  final bool showHeader;

  Future<void> _refreshAfterAction(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    String message,
  ) async {
    ref.invalidate(customerLedgerProvider(plan.customerId));
    ref.invalidate(customerProfileProvider(plan.customerId));
    ref.invalidate(installmentsListProvider);
    ref.invalidate(installmentPlanDetailProvider);
    try {
      await ref.read(udhaarCustomersProvider.notifier).refresh();
      await ref.read(dashboardControllerProvider.notifier).refresh();
    } catch (_) {
      // Change is saved; a list refresh failure must not look like an error.
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _editInstallment(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    Installment inst,
  ) async {
    if (!requireOnline(context, ref)) return;
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => EditInstallmentDialog(plan: plan, installment: inst),
    );
    if (saved != true || !context.mounted) return;
    await _refreshAfterAction(context, ref, l10n, l10n.emiEditSaved);
  }

  Future<void> _shiftDates(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    if (!requireOnline(context, ref)) return;
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => ShiftDatesDialog(planId: plan.id),
    );
    if (saved != true || !context.mounted) return;
    await _refreshAfterAction(context, ref, l10n, l10n.emiPushDatesSaved);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final active = plan.isActive;
    final hasUnpaid = plan.installments.any((i) => !i.isPaid);

    final summary = [
      '${l10n.emiRemainingLabel}: ${formatMoney(plan.remainingBalance)}',
      '${l10n.emiPaidLabel}: ${formatMoney(plan.paidTowardPlan)}',
      if (plan.downPayment > 0)
        '${l10n.emiDownPaymentLine}: ${formatMoney(plan.downPayment)}'
            '${(plan.downPaymentMethodName ?? '').trim().isEmpty ? '' : ' (${plan.downPaymentMethodName!.trim()})'}',
      l10n.emiPaymentCount(plan.months),
    ].join(' · ');

    return V2Card(
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showHeader) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    '${l10n.emiPlanTitle} · ${formatMoney(plan.totalPrice)}',
                    style: context.texts.titleSmall,
                  ),
                ),
                const SizedBox(width: ShopTokens.sm),
                V2Chip(
                  label: plan.isCancelled
                      ? l10n.emiCancelledPlan
                      : plan.isFullyPaid
                      ? l10n.emiPlanPaidOff
                      : l10n.emiActivePlan,
                  tone: plan.isCancelled
                      ? V2Tone.danger
                      : plan.isFullyPaid
                      ? V2Tone.success
                      : V2Tone.primary,
                  dense: true,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${l10n.emiFinancedLabel}: ${formatMoney(plan.financedAmount)}',
              style: context.texts.labelSmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              summary,
              style: context.texts.labelSmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            if (plan.isCancelled) ...[
              const SizedBox(height: ShopTokens.xs),
              Text(
                l10n.emiCancelledHelp,
                style: context.texts.labelSmall?.copyWith(color: colors.error),
              ),
            ],
            if (active && hasUnpaid) ...[
              const SizedBox(height: ShopTokens.xs),
              Text(
                l10n.emiPaymentAllocHint,
                style: context.texts.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ],
          if (showHeader) ...[
            const SizedBox(height: ShopTokens.sm),
            const Divider(height: 1),
          ],
          if (plan.installments.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: ShopTokens.md),
              child: Text(
                l10n.emiEmptySchedule,
                style: context.texts.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else
            for (final inst in plan.installments)
              _InstallmentRow(
                plan: plan,
                inst: inst,
                today: today,
                active: active,
                onEdit: active && !inst.isPaid
                    ? () => _editInstallment(context, ref, l10n, inst)
                    : null,
              ),
          if (active && hasUnpaid) ...[
            const SizedBox(height: ShopTokens.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: V2Button(
                label: l10n.emiPushDatesButton,
                icon: Icons.date_range_outlined,
                small: true,
                onPressed: () => _shiftDates(context, ref, l10n),
              ),
            ),
          ],
          if (plan.isCancelled)
            Padding(
              padding: const EdgeInsets.only(top: ShopTokens.xs),
              child: Text(
                l10n.emiPlanCancelledNote,
                style: context.texts.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InstallmentRow extends StatelessWidget {
  const _InstallmentRow({
    required this.plan,
    required this.inst,
    required this.today,
    required this.active,
    this.onEdit,
  });

  final EmiPlan plan;
  final Installment inst;
  final DateTime today;
  final bool active;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;

    final badges = <Widget>[];
    if (inst.isPaid) {
      badges.add(
        V2Chip(label: l10n.emiPaid, tone: V2Tone.success, dense: true),
      );
      final timing = inst.paidTiming;
      final diff = inst.paidDayDifference;
      if (timing == InstallmentPaidTiming.early && diff != null) {
        badges.add(
          V2Chip(
            label: l10n.emiPaidEarlyDays(-diff),
            tone: V2Tone.primary,
            dense: true,
          ),
        );
      } else if (timing == InstallmentPaidTiming.late && diff != null) {
        badges.add(
          V2Chip(
            label: l10n.emiPaidLateDays(diff),
            tone: V2Tone.danger,
            dense: true,
          ),
        );
      } else if (timing == InstallmentPaidTiming.onTime) {
        badges.add(
          V2Chip(label: l10n.emiPaidOnTime, tone: V2Tone.success, dense: true),
        );
      }
    } else {
      badges.add(
        V2Chip(
          label: inst.isPartlyPaid ? l10n.emiPartlyPaid : l10n.emiUnpaid,
          tone: inst.isPartlyPaid ? V2Tone.warning : V2Tone.neutral,
          dense: true,
          outlined: !inst.isPartlyPaid,
        ),
      );
      if (active) {
        final timing = inst.timingOn(today);
        badges.add(
          V2Chip(
            label: timing == InstallmentTiming.overdue
                ? l10n.emiOverdue
                : timing == InstallmentTiming.dueToday
                ? l10n.emiDueToday
                : l10n.emiUpcoming,
            tone: timing == InstallmentTiming.overdue
                ? V2Tone.danger
                : timing == InstallmentTiming.dueToday
                ? V2Tone.warning
                : V2Tone.neutral,
            dense: true,
            outlined: timing == InstallmentTiming.upcoming,
          ),
        );
      }
    }

    final paidDetail = inst.isPaid
        ? [
            if (inst.paidDate != null)
              l10n.emiPaidOnLabel(formatDateOnly(inst.paidDate)),
            formatMoney(inst.paidAmount),
          ].join(' · ')
        : _partlyDetailLabel(l10n, inst);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ShopTokens.xs),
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
                      l10n.emiInstallmentNumber(inst.seq),
                      style: context.texts.titleSmall,
                    ),
                    ...badges,
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${l10n.emiEditDueDateLabel}: ${formatDateOnly(inst.dueDate)}'
                  '${paidDetail.isEmpty ? '' : ' · $paidDetail'}',
                  style: context.texts.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: ShopTokens.sm),
          Text(
            formatMoney(inst.amount),
            style: ShopTheme.mono(context, size: 13, weight: FontWeight.w600),
          ),
          if (onEdit != null)
            IconButton(
              tooltip: l10n.emiEditTitle,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.edit_outlined, size: 18),
              onPressed: onEdit,
            )
          else
            const SizedBox(width: 40),
        ],
      ),
    );
  }
}

String _partlyDetailLabel(AppLocalizations l10n, Installment inst) {
  if (!inst.isPartlyPaid) return '';
  return '${l10n.emiPaidLabel}: '
      '${formatMoney(inst.paidAmount)} / ${formatMoney(inst.amount)}';
}

/// Change one unpaid month's due date or amount. Amount edits use the shared
/// rebalancing helper so the preview matches the server result exactly.
class EditInstallmentDialog extends ConsumerStatefulWidget {
  const EditInstallmentDialog({
    super.key,
    required this.plan,
    required this.installment,
  });

  final EmiPlan plan;
  final Installment installment;

  @override
  ConsumerState<EditInstallmentDialog> createState() =>
      _EditInstallmentDialogState();
}

class _EditInstallmentDialogState
    extends ConsumerState<EditInstallmentDialog> {
  late DateTime _dueDate;
  late final TextEditingController _amount;
  String? _error;
  bool _busy = false;

  List<Installment> get _sorted {
    final list = [...widget.plan.installments];
    list.sort((a, b) {
      final bySeq = a.seq.compareTo(b.seq);
      return bySeq != 0 ? bySeq : a.dueDate.compareTo(b.dueDate);
    });
    return list;
  }

  bool get _isOnlyUnpaid {
    final unpaid = widget.plan.installments.where((i) => !i.isPaid).toList();
    return unpaid.length == 1 && unpaid.first.id == widget.installment.id;
  }

  @override
  void initState() {
    super.initState();
    _dueDate = widget.installment.dueDate;
    final a = widget.installment.amount;
    _amount = TextEditingController(
      text: a == a.roundToDouble()
          ? a.toStringAsFixed(0)
          : a.toStringAsFixed(2),
    );
    _amount.addListener(() {
      if (mounted) {
        setState(() => _error = null);
      }
    });
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = shopToday();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.utc(today.year - 2, 1, 1),
      lastDate: DateTime.utc(today.year + 10, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dueDate = DateTime.utc(picked.year, picked.month, picked.day);
      _error = null;
    });
  }

  /// Returns the previewed amounts when the entered amount is a valid change,
  /// or a plain error when it would break the plan rules.
  ({List<int>? preview, String? error}) _computePreview(
    AppLocalizations l10n,
  ) {
    if (_isOnlyUnpaid) return (preview: null, error: null);
    final raw = _amount.text.trim().replaceAll(',', '');
    if (raw.isEmpty) return (preview: null, error: null);
    final parsed = double.tryParse(raw);
    if (parsed == null || !parsed.isFinite) {
      return (preview: null, error: null);
    }
    if (parsed <= widget.installment.paidAmount + 0.005) {
      return (preview: null, error: null);
    }
    if ((parsed - widget.installment.amount).abs() <= 0.005) {
      return (preview: null, error: null);
    }
    final sorted = _sorted;
    final index = sorted.indexWhere(
      (i) => i.id == widget.installment.id,
    );
    if (index < 0) {
      return (preview: null, error: l10n.emiEditAmountInvalid);
    }
    try {
      return (
        preview: rebalanceCents(
          amountsCents: [for (final i in sorted) amountToCents(i.amount)],
          paidCents: [for (final i in sorted) amountToCents(i.paidAmount)],
          editedIndex: index,
          newAmountCents: amountToCents(parsed),
        ),
        error: null,
      );
    } on InstallmentMathException catch (e) {
      return (preview: null, error: installmentErrorMessage(e.code, l10n));
    }
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!requireOnline(context, ref)) return;
    final l10n = AppLocalizations.of(context);
    final inst = widget.installment;
    final dateChanged = daysBetweenDateOnly(_dueDate, inst.dueDate) != 0;
    double? newAmount;
    if (!_isOnlyUnpaid) {
      final raw = _amount.text.trim().replaceAll(',', '');
      if (raw.isEmpty) {
        setState(() => _error = l10n.emiEditAmountInvalid);
        return;
      }
      final parsed = double.tryParse(raw);
      if (parsed == null || !parsed.isFinite) {
        setState(() => _error = l10n.emiEditAmountInvalid);
        return;
      }
      if (parsed <= inst.paidAmount + 0.005) {
        setState(() => _error = l10n.emiEditAmountTooSmall);
        return;
      }
      if ((parsed - inst.amount).abs() > 0.005) {
        final result = _computePreview(l10n);
        if (result.error != null) {
          setState(() => _error = result.error);
          return;
        }
        if (result.preview == null) {
          setState(() => _error = l10n.emiEditAmountInvalid);
          return;
        }
        newAmount = parsed;
      }
    }
    if (!dateChanged && newAmount == null) {
      Navigator.of(context).pop(false);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(udhaarRepositoryProvider)
          .editInstallment(
            installmentId: inst.id,
            dueDate: dateChanged ? isoDateOnly(_dueDate) : null,
            amount: newAmount,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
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
    final inst = widget.installment;
    // Recompute live preview on every rebuild.
    final computed = _computePreview(l10n);
    final preview = computed.preview;
    final sorted = _sorted;
    final previewError = computed.error ?? _error;
    return AlertDialog(
      title: Text(l10n.emiEditTitle),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.emiInstallmentNumber(inst.seq),
                style: context.texts.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: ShopTokens.sm),
              Text(l10n.emiEditDueDateLabel, style: context.texts.labelLarge),
              const SizedBox(height: ShopTokens.xs),
              OutlinedButton.icon(
                onPressed: _busy ? null : _pickDate,
                icon: const Icon(Icons.event_outlined, size: 18),
                label: Text(formatDateOnly(_dueDate)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  alignment: Alignment.centerLeft,
                ),
              ),
              const SizedBox(height: ShopTokens.md),
              TextField(
                controller: _amount,
                enabled: !_busy && !_isOnlyUnpaid,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.emiEditAmountLabel,
                  prefixText: 'Rs ',
                  helperText: _isOnlyUnpaid
                      ? l10n.emiEditLastHint
                      : l10n.installmentEditHint,
                  helperMaxLines: 3,
                ),
              ),
              if (preview != null) ...[
                const SizedBox(height: ShopTokens.md),
                Container(
                  padding: const EdgeInsets.all(ShopTokens.sm),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(
                      ShopTokens.radiusControl,
                    ),
                    border: Border.all(color: colors.outlineVariant),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.installmentScheduleTitle,
                        style: context.texts.labelLarge,
                      ),
                      const SizedBox(height: ShopTokens.xs),
                      for (var i = 0; i < sorted.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            '${l10n.emiInstallmentNumber(sorted[i].seq)} · '
                            '${formatMoney(centsToAmount(preview[i]))}',
                            style: context.texts.labelMedium?.copyWith(
                              fontWeight: sorted[i].id == inst.id
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (previewError != null) ...[
                const SizedBox(height: ShopTokens.sm),
                Text(
                  previewError,
                  style: context.texts.bodyMedium?.copyWith(
                    color: colors.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? l10n.savingLabel : l10n.emiEditSave),
        ),
      ],
    );
  }
}

class ShiftDatesDialog extends ConsumerStatefulWidget {
  const ShiftDatesDialog({super.key, required this.planId});

  final String planId;

  @override
  ConsumerState<ShiftDatesDialog> createState() => _ShiftDatesDialogState();
}

class _ShiftDatesDialogState extends ConsumerState<ShiftDatesDialog> {
  final _days = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _days.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!requireOnline(context, ref)) return;
    final l10n = AppLocalizations.of(context);
    final raw = _days.text.trim();
    if (raw.isEmpty) {
      setState(() => _error = l10n.emiPushDaysRequired);
      return;
    }
    final days = int.tryParse(raw);
    if (days == null) {
      setState(() => _error = l10n.emiPushDaysRequired);
      return;
    }
    if (days == 0) {
      setState(() => _error = l10n.emiPushDaysZero);
      return;
    }
    if (days < -3650 || days > 3650) {
      setState(() => _error = l10n.emiPushDaysRange);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(udhaarRepositoryProvider)
          .shiftInstallmentDates(planId: widget.planId, days: days);
      if (!mounted) return;
      Navigator.of(context).pop(true);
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
    return AlertDialog(
      title: Text(l10n.emiPushDatesTitle),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _days,
              enabled: !_busy,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              decoration: InputDecoration(
                labelText: l10n.emiPushDatesDaysLabel,
                helperText: l10n.emiPushDaysHelp,
                helperMaxLines: 2,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: ShopTokens.sm),
              Text(
                _error!,
                style: context.texts.bodyMedium?.copyWith(
                  color: context.colors.error,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? l10n.savingLabel : l10n.emiPushDatesSave),
        ),
      ],
    );
  }
}
