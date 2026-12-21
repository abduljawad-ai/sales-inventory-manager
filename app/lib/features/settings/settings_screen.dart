import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors.dart';
import '../../core/models.dart';
import '../../core/shop_providers.dart';
import '../../core/supabase_provider.dart';
import '../../core/theme.dart';
import '../../core/offline_actions.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/v2_ui.dart';
import '../auth/auth_providers.dart';
import '../inventory/inventory_providers.dart';
import '../sales/admin_sales_providers.dart';
import '../sales/sales_providers.dart';
import 'settings_providers.dart';

/// Settings (admin): shop name, default low stock, categories, payment methods.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _shopName = TextEditingController();
  final _defaultLowStock = TextEditingController();
  bool _initialized = false;
  bool _saving = false;
  String? _shopNameError;
  String? _lowStockError;

  @override
  void dispose() {
    _shopName.dispose();
    _defaultLowStock.dispose();
    super.dispose();
  }

  Future<void> _saveShop() async {
    if (_saving) return;
    if (!requireOnline(context, ref)) return;
    final l10n = AppLocalizations.of(context);
    final name = _shopName.text.trim();
    final rawLow = _defaultLowStock.text.trim();
    String? nameErr;
    String? lowErr;
    int? low;
    if (name.isEmpty) nameErr = l10n.errShopNameRequired;
    if (rawLow.isEmpty) {
      lowErr = l10n.errNumberIntegerRequired;
    } else {
      low = int.tryParse(rawLow);
      if (low == null) {
        lowErr = l10n.errNumberIntegerRequired;
      } else if (low < 0) {
        lowErr = l10n.errNumberNegative;
      }
    }
    if (nameErr != null || lowErr != null) {
      setState(() {
        _shopNameError = nameErr;
        _lowStockError = lowErr;
      });
      return;
    }
    setState(() {
      _saving = true;
      _shopNameError = null;
      _lowStockError = null;
    });
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await ref
          .read(supabaseProvider)
          .from('shop_settings')
          .update({'shop_name': name, 'default_low_stock': low})
          .eq('id', 1);
      ref.invalidate(shopSettingsProvider);
      ref.invalidate(shopNameProvider);
      if (!mounted) return;
      setState(() => _saving = false);
      messenger?.showSnackBar(SnackBar(content: Text(l10n.settingsSaved)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger?.showSnackBar(SnackBar(content: Text(setupError(e, l10n))));
    }
  }

  Future<void> _addCategory() async {
    final l10n = AppLocalizations.of(context);
    final name = await _askName(
      title: l10n.addCategory,
      label: l10n.categoryNameLabel,
    );
    if (name == null || !mounted) return;
    await _runItemAction(
      () async {
        final existing = await ref.read(settingsCategoriesProvider.future);
        final nextSort = existing.isEmpty
            ? 0
            : existing.map((c) => c.sortOrder).reduce((a, b) => a > b ? a : b) +
                  1;
        await ref.read(supabaseProvider).from('categories').insert({
          'name': name,
          'sort_order': nextSort,
        });
      },
      success: l10n.itemSaved,
      invalidate: () {
        ref.invalidate(settingsCategoriesProvider);
        ref.invalidate(categoriesProvider);
      },
    );
  }

  Future<void> _renameCategory(Category c) async {
    final l10n = AppLocalizations.of(context);
    final name = await _askName(
      title: l10n.renameTitle,
      label: l10n.categoryNameLabel,
      initial: c.name,
    );
    if (name == null || name == c.name || !mounted) return;
    await _runItemAction(
      () => ref
          .read(supabaseProvider)
          .from('categories')
          .update({'name': name})
          .eq('id', c.id),
      success: l10n.itemSaved,
      invalidate: () {
        ref.invalidate(settingsCategoriesProvider);
        ref.invalidate(categoriesProvider);
        ref.invalidate(stockControllerProvider);
      },
    );
  }

  Future<void> _toggleCategory(Category c) async {
    final l10n = AppLocalizations.of(context);
    await _runItemAction(
      () => ref
          .read(supabaseProvider)
          .from('categories')
          .update({'active': !c.active})
          .eq('id', c.id),
      success: l10n.itemSaved,
      invalidate: () {
        ref.invalidate(settingsCategoriesProvider);
        ref.invalidate(categoriesProvider);
      },
    );
  }

  Future<void> _deleteCategory(Category c) async {
    final l10n = AppLocalizations.of(context);
    if (!await _confirmDelete()) return;
    await _runItemAction(
      () =>
          ref.read(supabaseProvider).from('categories').delete().eq('id', c.id),
      success: l10n.itemSaved,
      invalidate: () {
        ref.invalidate(settingsCategoriesProvider);
        ref.invalidate(categoriesProvider);
      },
    );
  }

  Future<void> _addPaymentMethod() async {
    final l10n = AppLocalizations.of(context);
    final name = await _askName(
      title: l10n.addPaymentMethod,
      label: l10n.paymentMethodNameLabel,
    );
    if (name == null || !mounted) return;
    await _runItemAction(
      () async {
        final existing = await ref.read(allPaymentMethodsProvider.future);
        final nextSort = existing.isEmpty
            ? 0
            : existing.map((m) => m.sortOrder).reduce((a, b) => a > b ? a : b) +
                  1;
        await ref.read(supabaseProvider).from('payment_methods').insert({
          'name': name,
          'sort_order': nextSort,
        });
      },
      success: l10n.itemSaved,
      invalidate: () {
        ref.invalidate(allPaymentMethodsProvider);
        ref.invalidate(paymentMethodsProvider);
      },
    );
  }

  Future<void> _renamePaymentMethod(PaymentMethod m) async {
    final l10n = AppLocalizations.of(context);
    final name = await _askName(
      title: l10n.renameTitle,
      label: l10n.paymentMethodNameLabel,
      initial: m.name,
    );
    if (name == null || name == m.name || !mounted) return;
    await _runItemAction(
      () => ref
          .read(supabaseProvider)
          .from('payment_methods')
          .update({'name': name})
          .eq('id', m.id),
      success: l10n.itemSaved,
      invalidate: () {
        ref.invalidate(allPaymentMethodsProvider);
        ref.invalidate(paymentMethodsProvider);
        ref.invalidate(stockControllerProvider);
      },
    );
  }

  Future<void> _togglePaymentMethod(PaymentMethod m) async {
    final l10n = AppLocalizations.of(context);
    if (m.isCredit) return;
    await _runItemAction(
      () => ref
          .read(supabaseProvider)
          .from('payment_methods')
          .update({'active': !m.active})
          .eq('id', m.id),
      success: l10n.itemSaved,
      invalidate: () {
        ref.invalidate(allPaymentMethodsProvider);
        ref.invalidate(paymentMethodsProvider);
      },
    );
  }

  Future<void> _deletePaymentMethod(PaymentMethod m) async {
    final l10n = AppLocalizations.of(context);
    if (m.isCredit) return;
    if (!await _confirmDelete()) return;
    await _runItemAction(
      () => ref
          .read(supabaseProvider)
          .from('payment_methods')
          .delete()
          .eq('id', m.id),
      success: l10n.itemSaved,
      invalidate: () {
        ref.invalidate(allPaymentMethodsProvider);
        ref.invalidate(paymentMethodsProvider);
      },
    );
  }

  Future<void> _runItemAction(
    Future<void> Function() action, {
    required String success,
    required VoidCallback invalidate,
  }) async {
    if (!mounted) return;
    if (!requireOnline(context, ref)) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await action();
      invalidate();
      messenger?.showSnackBar(SnackBar(content: Text(success)));
    } catch (e) {
      if (!mounted) return;
      String message;
      if (e is PostgrestException && e.code == '23505') {
        message = l10n.nameAlreadyUsed;
      } else if (e is PostgrestException && e.code == '23503') {
        message = l10n.errInUse;
      } else {
        message = setupError(e, l10n);
      }
      messenger?.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<bool> _confirmDelete() async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteTitle),
        content: Text(l10n.deleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: dialogContext.colors.error,
              foregroundColor: dialogContext.colors.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.deleteButton),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<String?> _askName({
    required String title,
    required String label,
    String? initial,
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(title: title, label: label, initial: initial),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isWide = context.isWide;
    final settingsAsync = ref.watch(shopSettingsProvider);
    final categoriesAsync = ref.watch(settingsCategoriesProvider);
    final methodsAsync = ref.watch(allPaymentMethodsProvider);
    final profile = ref.watch(authProfileProvider);

    if (!settingsAsync.hasValue) {
      if (settingsAsync.hasError) {
        return ErrorState(
          title: l10n.settingsLoadFailed,
          message: friendlyError(settingsAsync.error!, l10n),
          onRetry: () {
            ref.invalidate(shopSettingsProvider);
            ref.invalidate(settingsCategoriesProvider);
            ref.invalidate(allPaymentMethodsProvider);
          },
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

    if (!_initialized) {
      final settings = settingsAsync.requireValue;
      _shopName.text = settings.shopName;
      _defaultLowStock.text = '${settings.defaultLowStock}';
      _initialized = true;
    }

    Widget fieldPair(Widget a, Widget b) {
      if (!isWide) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [a, const SizedBox(height: 12), b],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: a),
          const SizedBox(width: 12),
          Expanded(child: b),
        ],
      );
    }

    Widget comingSoonField(String label) => TextField(
      enabled: false,
      decoration: InputDecoration(labelText: label, hintText: l10n.comingSoon),
    );

    final shopProfileCard = V2Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.shopProfile, style: context.texts.titleMedium),
          const SizedBox(height: 4),
          Text(
            l10n.settingsSubtitle,
            style: context.texts.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          fieldPair(
            TextField(
              controller: _shopName,
              enabled: !_saving,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: l10n.shopNameLabel,
                errorText: _shopNameError,
              ),
            ),
            TextField(
              controller: _defaultLowStock,
              enabled: !_saving,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.defaultLowStockLabel,
                helperText: l10n.defaultLowStockHelp,
                helperMaxLines: 2,
                errorText: _lowStockError,
              ),
            ),
          ),
          const SizedBox(height: 12),
          fieldPair(
            comingSoonField(l10n.contactPhoneLabel),
            comingSoonField(l10n.storeAddressLabel),
          ),
          const SizedBox(height: 12),
          fieldPair(
            comingSoonField(l10n.currencyLabel),
            comingSoonField(l10n.invoicePrefixLabel),
          ),
        ],
      ),
    );

    Widget alertSwitch(String title, bool value) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(title, style: context.texts.labelLarge)),
          Switch(
            value: value,
            onChanged: (_) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(l10n.comingSoonMessage)));
            },
          ),
        ],
      ),
    );

    final alertsCard = V2Card(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text(
              l10n.alertsAutomation,
              style: context.texts.titleMedium,
            ),
          ),
          alertSwitch(l10n.lowStockAlerts, true),
          Divider(height: 1, color: colors.outlineVariant),
          alertSwitch(l10n.udharDueReminders, true),
          Divider(height: 1, color: colors.outlineVariant),
          alertSwitch(l10n.dailyClosingSummary, false),
        ],
      ),
    );

    Widget listSection({
      required String title,
      required String addLabel,
      required VoidCallback onAdd,
      required Widget child,
    }) {
      return V2Card(
        padding: EdgeInsets.zero,
        clip: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(title, style: context.texts.titleMedium),
                  ),
                  V2Button(
                    label: addLabel,
                    icon: Icons.add,
                    variant: V2ButtonVariant.ghost,
                    small: true,
                    onPressed: onAdd,
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: colors.outlineVariant),
            child,
          ],
        ),
      );
    }

    final categoriesCard = listSection(
      title: l10n.categoriesTitle,
      addLabel: l10n.addCategory,
      onAdd: _addCategory,
      child: categoriesAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(ShopTokens.md),
          child: LinearProgressIndicator(),
        ),
        error: (e, _) => Padding(
          padding: const EdgeInsets.all(ShopTokens.md),
          child: Text(
            friendlyError(e, l10n),
            style: context.texts.bodyMedium?.copyWith(color: colors.error),
          ),
        ),
        data: (list) => Column(
          children: [
            for (var i = 0; i < list.length; i++) ...[
              if (i > 0) Divider(height: 1, color: colors.outlineVariant),
              _ItemRow(
                name: list[i].name,
                active: list[i].active,
                onRename: () => _renameCategory(list[i]),
                onToggle: () => _toggleCategory(list[i]),
                onDelete: () => _deleteCategory(list[i]),
              ),
            ],
          ],
        ),
      ),
    );

    final methodsCard = listSection(
      title: l10n.paymentMethodsTitle,
      addLabel: l10n.addPaymentMethod,
      onAdd: _addPaymentMethod,
      child: methodsAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(ShopTokens.md),
          child: LinearProgressIndicator(),
        ),
        error: (e, _) => Padding(
          padding: const EdgeInsets.all(ShopTokens.md),
          child: Text(
            friendlyError(e, l10n),
            style: context.texts.bodyMedium?.copyWith(color: colors.error),
          ),
        ),
        data: (list) => Column(
          children: [
            for (var i = 0; i < list.length; i++) ...[
              if (i > 0) Divider(height: 1, color: colors.outlineVariant),
              _ItemRow(
                name: list[i].name,
                active: list[i].active,
                fixedOn: list[i].isCredit,
                fixedHelp: list[i].isCredit ? l10n.udhaarMethodFixed : null,
                onRename: () => _renamePaymentMethod(list[i]),
                onToggle: () => _togglePaymentMethod(list[i]),
                onDelete: () => _deletePaymentMethod(list[i]),
              ),
            ],
          ],
        ),
      ),
    );

    final ownerName = profile?.fullName.trim().isNotEmpty == true
        ? profile!.fullName.trim()
        : l10n.ownerLabel;

    final terminalsCard = V2Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.connectedTerminals, style: context.texts.titleMedium),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.point_of_sale_outlined,
                    size: 18,
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.terminalMainCounter,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.labelLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.terminalAssignedTo(ownerName),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.labelMedium?.copyWith(
                          fontSize: 11,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                V2Chip(
                  label: l10n.onlineLabel,
                  tone: V2Tone.success,
                  outlined: false,
                  dense: true,
                  leading: const V2LiveDot(size: 6),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(shopSettingsProvider);
        ref.invalidate(settingsCategoriesProvider);
        ref.invalidate(allPaymentMethodsProvider);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          isWide ? 16 : 12,
          isWide ? 16 : 12,
          isWide ? 16 : 12,
          isWide ? 16 : 24,
        ),
        children: [
          V2PageHeader(
            title: l10n.settingsTitle,
            subtitle: l10n.settingsSubtitle,
            actions: [
              V2Button(
                label: _saving ? l10n.savingLabel : l10n.saveChanges,
                icon: Icons.check,
                variant: V2ButtonVariant.primary,
                small: !isWide,
                onPressed: _saving ? null : _saveShop,
              ),
            ],
          ),
          SizedBox(height: isWide ? 16 : 10),
          if (isWide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 8,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      shopProfileCard,
                      const SizedBox(height: 16),
                      alertsCard,
                      const SizedBox(height: 16),
                      categoriesCard,
                      const SizedBox(height: 16),
                      methodsCard,
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [terminalsCard],
                  ),
                ),
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                shopProfileCard,
                const SizedBox(height: 10),
                alertsCard,
                const SizedBox(height: 10),
                terminalsCard,
                const SizedBox(height: 10),
                categoriesCard,
                const SizedBox(height: 10),
                methodsCard,
              ],
            ),
        ],
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({
    required this.name,
    required this.active,
    required this.onRename,
    required this.onToggle,
    required this.onDelete,
    this.fixedOn = false,
    this.fixedHelp,
  });

  final String name;
  final bool active;
  final VoidCallback onRename;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final bool fixedOn;
  final String? fixedHelp;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ShopTokens.md,
        vertical: ShopTokens.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        style: context.texts.bodyLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (!active) ...[
                      const SizedBox(width: 6),
                      V2Chip(
                        label: l10n.offLabel,
                        tone: V2Tone.neutral,
                        dense: true,
                      ),
                    ],
                  ],
                ),
                if (fixedHelp != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    fixedHelp!,
                    style: context.texts.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (!fixedOn)
            IconButton(
              tooltip: active ? l10n.itemTurnOff : l10n.itemTurnOn,
              onPressed: onToggle,
              icon: Icon(
                active ? Icons.toggle_on_outlined : Icons.toggle_off_outlined,
                size: 26,
                color: active ? colors.primary : colors.onSurfaceVariant,
              ),
            ),
          IconButton(
            tooltip: l10n.renameTitle,
            onPressed: onRename,
            icon: const Icon(Icons.edit_outlined, size: 20),
          ),
          if (!fixedOn)
            IconButton(
              tooltip: l10n.deleteButton,
              onPressed: onDelete,
              icon: Icon(Icons.delete_outline, size: 20, color: colors.error),
            ),
        ],
      ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, required this.label, this.initial});

  final String title;
  final String label;
  final String? initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = AppLocalizations.of(context);
    final value = _controller.text.trim();
    if (value.isEmpty) {
      setState(() => _error = l10n.nameRequired);
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(labelText: widget.label, errorText: _error),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.saveButton)),
      ],
    );
  }
}
