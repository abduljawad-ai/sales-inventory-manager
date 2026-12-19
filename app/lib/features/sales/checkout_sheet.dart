import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/ids.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/filter_pill.dart';
import '../../shared/widgets/price_text.dart';
import '../auth/auth_providers.dart';
import '../customers/customer_picker_dialog.dart';
import '../customers/customer_providers.dart';
import '../dashboard/dashboard_providers.dart';
import '../inventory/inventory_providers.dart';
import '../udhaar/udhaar_providers.dart';
import 'admin_sales_providers.dart';
import 'offline_sale_queue.dart';
import 'sale_rules.dart';
import 'sales_providers.dart';

Future<void> showCheckoutSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (sheetContext) {
      final bottomInset = MediaQuery.viewInsetsOf(sheetContext).bottom;
      return Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.85,
          ),
          child: const CheckoutSheet(),
        ),
      );
    },
  );
}

/// Shared New Sale popup: product search + cart + customer + payment/EMI.
Future<void> showNewSaleDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    useSafeArea: true,
    builder: (dialogContext) {
      return Dialog(
        insetPadding: const EdgeInsets.all(12),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720, maxHeight: 860),
          child: SizedBox(
            height: MediaQuery.sizeOf(dialogContext).height * 0.9,
            child: const CheckoutSheet(showProductSearch: true),
          ),
        ),
      );
    },
  );
}

class CheckoutSheet extends ConsumerStatefulWidget {
  const CheckoutSheet({
    super.key,
    this.embedded = false,
    this.showProductSearch = false,
  });

  /// True when shown as the persistent cart side panel on wide screens.
  final bool embedded;

  /// True inside the shared New Sale popup (admin Home / employee).
  final bool showProductSearch;

  @override
  ConsumerState<CheckoutSheet> createState() => _CheckoutSheetState();
}

class _SavedSaleInfo {
  const _SavedSaleInfo({
    required this.reference,
    required this.total,
    required this.customerLabel,
    required this.paymentMethodName,
    required this.waiting,
  });

  final String reference;
  final double total;
  final String customerLabel;
  final String paymentMethodName;
  final bool waiting;
}

class _CheckoutSheetState extends ConsumerState<CheckoutSheet> {
  final _note = TextEditingController();
  final _reminderNote = TextEditingController();
  final _downPayment = TextEditingController();
  final _emiMonths = TextEditingController();
  final _productSearch = TextEditingController();
  final Map<String, TextEditingController> _priceControllers = {};

  CustomerChoice? _customer;
  String? _paymentId;
  String? _downPaymentMethodId;
  DateTime? _reminderDate;
  DateTime? _emiFirstDue;
  bool _emiEnabled = false;
  String _productQuery = '';
  String? _productError;
  String? _error;
  bool _busy = false;
  _SavedSaleInfo? _saved;

  @override
  void dispose() {
    _note.dispose();
    _reminderNote.dispose();
    _downPayment.dispose();
    _emiMonths.dispose();
    _productSearch.dispose();
    for (final c in _priceControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _priceText(double value) {
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    return value.toStringAsFixed(2);
  }

  TextEditingController _priceController(CartLine line) {
    return _priceControllers.putIfAbsent(
      line.product.id,
      () => TextEditingController(text: _priceText(line.unitPrice)),
    );
  }

  PaymentMethod? _selectedPayment(List<PaymentMethod> methods) {
    if (methods.isEmpty) return null;
    if (_paymentId != null) {
      for (final m in methods) {
        if (m.id == _paymentId) return m;
      }
    }
    for (final m in methods) {
      if (m.name.toLowerCase() == 'cash') return m;
    }
    return methods.first;
  }

  PaymentMethod? _selectedDownMethod(
    List<PaymentMethod> methods,
    PaymentMethod? saleMethod,
  ) {
    final usable = methods.where((m) => !m.isCredit).toList();
    if (usable.isEmpty) return null;
    if (_downPaymentMethodId != null) {
      for (final m in usable) {
        if (m.id == _downPaymentMethodId) return m;
      }
    }
    for (final m in usable) {
      if (m.id == saleMethod?.id) return m;
    }
    for (final m in usable) {
      if (m.name.toLowerCase() == 'cash') return m;
    }
    return usable.first;
  }

  Future<void> _safeRefresh(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      // The sale is already saved; a list refresh failure must not show an error.
    }
  }

  void _disposePriceControllers() {
    for (final c in _priceControllers.values) {
      c.dispose();
    }
    _priceControllers.clear();
  }

  void _clearCart() {
    ref.read(cartProvider.notifier).clear();
    _disposePriceControllers();
  }

  void _resetInputs() {
    _customer = null;
    _note.clear();
    _reminderNote.clear();
    _reminderDate = null;
    _downPayment.clear();
    _emiMonths.clear();
    _emiFirstDue = null;
    _emiEnabled = false;
    _downPaymentMethodId = null;
    _productSearch.clear();
    _productQuery = '';
    _productError = null;
    _error = null;
    _disposePriceControllers();
  }

  void _addProduct(Product product) {
    final l10n = AppLocalizations.of(context);
    if (product.isOutOfStock) {
      setState(() => _productError = l10n.outOfStock);
      return;
    }
    final inCart = ref.read(cartProvider.notifier).qtyInCart(product.id);
    if (inCart + 1 > product.qty) {
      setState(
        () => _productError = l10n.notEnoughStock(product.name, product.qty),
      );
      return;
    }
    if (inCart == 0) {
      _priceControllers.remove(product.id)?.dispose();
    }
    ref.read(cartProvider.notifier).add(product);
    setState(() {
      _productError = null;
      _error = null;
    });
  }

  Future<void> _pickCustomer({required bool isAdmin}) async {
    final l10n = AppLocalizations.of(context);
    final payment = _selectedPayment(
      ref.read(paymentMethodsProvider).value ?? const [],
    );
    final needSaved = payment?.isCredit == true;
    final choice = await showCustomerPickerDialog(
      context,
      allowAdd: isAdmin,
      requireSaved: needSaved,
      allowFreeText: !needSaved,
      allowUnknown: !needSaved,
      unknownLabel: l10n.unknownCustomerLabel,
    );
    if (choice == null || !mounted) return;
    setState(() {
      _customer = choice;
      _error = null;
    });
  }

  Future<void> _pickReminderDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _reminderDate ?? addMonthsClamped(shopToday(), 0).add(const Duration(days: 7)),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _reminderDate = parseDateOnly(picked));
    }
  }

  Future<void> _pickEmiFirstDue() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _emiFirstDue ?? addMonthsClamped(shopToday(), 1),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _emiFirstDue = parseDateOnly(picked));
    }
  }

  String _customerDisplay(AppLocalizations l10n) {
    final c = _customer;
    if (c == null || c.isUnknown) return l10n.unknownCustomerLabel;
    if (c.isSaved) return c.customerName ?? l10n.unknownCustomerLabel;
    return c.customerName ?? l10n.unknownCustomerLabel;
  }

  Future<void> _confirm() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final isAdmin = ref.read(authProfileProvider)?.isAdmin ?? false;
    final cart = ref.read(cartProvider);
    final methods = ref.read(paymentMethodsProvider).value ?? const [];

    if (cart.isEmpty) {
      setState(() => _error = l10n.cartEmpty);
      return;
    }
    final payment = _selectedPayment(methods);
    if (payment == null) {
      setState(() => _error = l10n.paymentMethodsFailed);
      return;
    }

    final isCredit = payment.isCredit;
    final savedCustomer = _customer?.isSaved == true ? _customer : null;
    final customerName = savedCustomer?.customerName ??
        (!isCredit && _customer != null && !_customer!.isUnknown
            ? _customer!.customerName
            : null);
    if (isCredit && savedCustomer == null) {
      setState(() => _error = l10n.udhaarNeedsCustomer);
      return;
    }

    // EMI validation (admin only, credit sales).
    var downPayment = 0.0;
    String? downMethodId;
    int? emiMonths;
    String? emiFirstDue;
    if (isCredit && isAdmin && _emiEnabled) {
      final downRaw = _downPayment.text.trim().replaceAll(',', '');
      if (downRaw.isNotEmpty) {
        final parsed = double.tryParse(downRaw);
        if (parsed == null || !parsed.isFinite || parsed < 0) {
          setState(() => _error = l10n.emiDownPaymentInvalid);
          return;
        }
        downPayment = parsed;
      }
      if (downPayment >= cart.total) {
        setState(() => _error = l10n.emiDownPaymentTooBig);
        return;
      }
      if (downPayment > 0) {
        final downMethod = _selectedDownMethod(methods, payment);
        if (downMethod == null) {
          setState(() => _error = l10n.emiDownPaymentMethodRequired);
          return;
        }
        downMethodId = downMethod.id;
      }
      final monthsRaw = _emiMonths.text.trim();
      final months = int.tryParse(monthsRaw);
      if (months == null || months <= 0) {
        setState(() => _error = l10n.emiMonthsRequired);
        return;
      }
      if (months > 120) {
        setState(() => _error = l10n.emiMonthsMax);
        return;
      }
      if (_emiFirstDue == null) {
        setState(() => _error = l10n.emiFirstDueRequired);
        return;
      }
      emiMonths = months;
      emiFirstDue = isoDateOnly(_emiFirstDue!);
    }

    final items = <Map<String, dynamic>>[];
    final queuedItems = <QueuedSaleItem>[];
    for (final line in cart.lines) {
      final raw = _priceController(line).text.trim().replaceAll(',', '');
      if (raw.isEmpty) {
        setState(() => _error = l10n.errPriceRequired);
        return;
      }
      final price = double.tryParse(raw);
      if (price == null || !price.isFinite) {
        setState(() => _error = l10n.errPriceInvalid);
        return;
      }
      if (price < 0) {
        setState(() => _error = l10n.errNumberNegative);
        return;
      }
      items.add({
        'product_id': line.product.id,
        'qty': line.qty,
        'unit_price': price,
      });
      queuedItems.add(
        QueuedSaleItem(
          productId: line.product.id,
          productName: line.product.name,
          qty: line.qty,
          unitPrice: price,
        ),
      );
    }

    final note = _note.text.trim();
    final reminderDate = isCredit && isAdmin && _reminderDate != null
        ? isoDateOnly(_reminderDate!)
        : null;
    final reminderNote = isCredit && isAdmin && _reminderNote.text.trim().isNotEmpty
        ? _reminderNote.text.trim()
        : null;
    final customerId = savedCustomer?.customerId;
    final customerPhone = savedCustomer?.customerPhone;

    final clientRef = generateClientRef();
    setState(() {
      _busy = true;
      _error = null;
    });

    final summary = _SavedSaleInfo(
      reference: clientRef,
      total: cart.total,
      customerLabel: _customerDisplay(l10n),
      paymentMethodName: payment.name,
      waiting: false,
    );

    try {
      final saleId = await ref
          .read(salesRepositoryProvider)
          .recordSale(
            clientRef: clientRef,
            paymentMethodId: payment.id,
            items: items,
            customerId: customerId,
            customerName: customerName,
            customerPhone: customerPhone,
            note: note.isEmpty ? null : note,
            nextReminderDate: reminderDate,
            reminderNote: reminderNote,
            downPayment: downPayment,
            downPaymentMethodId: downMethodId,
            emiMonths: emiMonths,
            emiFirstDue: emiFirstDue,
          );

      _clearCart();
      await Future.wait([
        _safeRefresh(
          () => ref.read(stockControllerProvider.notifier).refresh(),
        ),
        _safeRefresh(
          () => ref.read(mySalesControllerProvider.notifier).refresh(),
        ),
        if (isAdmin) ...[
          _safeRefresh(
            () => ref.read(dashboardControllerProvider.notifier).refresh(),
          ),
          _safeRefresh(
            () => ref.read(adminSalesControllerProvider.notifier).refresh(),
          ),
          _safeRefresh(
            () => ref.read(udhaarCustomersProvider.notifier).refresh(),
          ),
          _safeRefresh(
            () => ref.read(adminCustomersProvider.notifier).refresh(),
          ),
        ],
      ]);

      if (!mounted) return;
      _resetInputs();
      setState(() {
        _busy = false;
        _saved = _SavedSaleInfo(
          reference: saleId,
          total: summary.total,
          customerLabel: summary.customerLabel,
          paymentMethodName: summary.paymentMethodName,
          waiting: false,
        );
      });
    } catch (e) {
      if (!mounted) return;
      if (isNetworkFailure(e)) {
        try {
          await ref
              .read(offlineQueueProvider.notifier)
              .enqueue(
                QueuedSale(
                  clientRef: clientRef,
                  paymentMethodId: payment.id,
                  paymentMethodName: payment.name,
                  items: queuedItems,
                  createdAt: DateTime.now().toUtc(),
                  onCredit: isCredit,
                  customerId: customerId,
                  customerName: customerName,
                  customerPhone: customerPhone,
                  note: note.isEmpty ? null : note,
                  nextReminderDate: reminderDate,
                  reminderNote: reminderNote,
                  downPayment: downPayment,
                  downPaymentMethodId: downMethodId,
                  emiMonths: emiMonths,
                  emiFirstDue: emiFirstDue,
                ),
              );
        } catch (_) {
          if (!mounted) return;
          setState(() {
            _busy = false;
            _error = l10n.noInternetTryAgain;
          });
          return;
        }
        _clearCart();
        await _safeRefresh(
          () => ref.read(mySalesControllerProvider.notifier).refresh(),
        );
        if (!mounted) return;
        _resetInputs();
        setState(() {
          _busy = false;
          _saved = _SavedSaleInfo(
            reference: clientRef,
            total: summary.total,
            customerLabel: summary.customerLabel,
            paymentMethodName: summary.paymentMethodName,
            waiting: true,
          );
        });
        return;
      }
      setState(() {
        _busy = false;
        _error = saleErrorMessage(e, l10n);
      });
    }
  }

  void _ackSaved() {
    if (widget.embedded) {
      setState(() => _saved = null);
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final saved = _saved;

    if (saved != null) {
      return _SavedSaleView(info: saved, onOk: _ackSaved);
    }

    final cart = ref.watch(cartProvider);
    final paymentsAsync = ref.watch(paymentMethodsProvider);
    final payments = paymentsAsync.value ?? const <PaymentMethod>[];
    final selectedPayment = _selectedPayment(payments);
    final isAdmin = ref.watch(authProfileProvider)?.isAdmin ?? false;
    final isCredit = selectedPayment?.isCredit == true;
    final selectedDown = _selectedDownMethod(payments, selectedPayment);
    final customerChoice = _customer;

    final cartTitle = cart.isEmpty
        ? l10n.cartTitle
        : '${l10n.cartTitle} (${cart.itemCount})';

    return Column(
      mainAxisSize: widget.embedded ? MainAxisSize.max : MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            widget.embedded
                ? ShopTokens.md
                : widget.showProductSearch
                ? ShopTokens.lg
                : ShopTokens.page,
            0,
            widget.embedded ? ShopTokens.sm : ShopTokens.md,
            ShopTokens.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.showProductSearch ? l10n.newSaleTitle : cartTitle,
                  style: context.texts.titleLarge,
                ),
              ),
              if (!widget.showProductSearch)
                PriceText(cart.total, size: 17, weight: FontWeight.w700),
              if (widget.showProductSearch)
                PriceText(cart.total, size: 17, weight: FontWeight.w700),
              if (widget.embedded && !cart.isEmpty)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () {
                          _clearCart();
                          setState(() {
                            _error = null;
                            _productError = null;
                          });
                        },
                  child: Text(l10n.clearCart),
                )
              else if (!widget.embedded)
                IconButton(
                  tooltip: MaterialLocalizations.of(
                    context,
                  ).closeButtonTooltip,
                  icon: const Icon(Icons.close),
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                ),
            ],
          ),
        ),
        const Divider(),
        Flexible(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              shopTokensPay(widget),
              ShopTokens.md,
              shopTokensPay(widget),
              ShopTokens.page,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.showProductSearch) ...[
                  _ProductSearchSection(
                    controller: _productSearch,
                    query: _productQuery,
                    errorText: _productError,
                    onQueryChanged: (v) => setState(() {
                      _productQuery = v;
                      _productError = null;
                    }),
                    onAdd: _addProduct,
                    enabled: !_busy,
                  ),
                  const Divider(height: ShopTokens.section),
                ],
                if (cart.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: ShopTokens.xl,
                    ),
                    child: Text(
                      l10n.cartEmpty,
                      textAlign: TextAlign.center,
                      style: context.texts.bodyMedium,
                    ),
                  )
                else
                  for (final line in cart.lines)
                    _CartLineEditor(
                      line: line,
                      priceController: _priceController(line),
                      priceLabel: l10n.priceLabel,
                      lessTooltip: l10n.less,
                      moreTooltip: l10n.more,
                      removeTooltip: l10n.removeItem,
                      priceError: null,
                      enabled: !_busy,
                      onDecrease: () {
                        if (line.qty <= 1) {
                          ref
                              .read(cartProvider.notifier)
                              .remove(line.product.id);
                          _priceControllers
                              .remove(line.product.id)
                              ?.dispose();
                        } else {
                          ref
                              .read(cartProvider.notifier)
                              .setQty(line.product.id, line.qty - 1);
                        }
                      },
                      onIncrease: () {
                        if (line.qty + 1 > line.product.qty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                l10n.notEnoughStock(
                                  line.product.name,
                                  line.product.qty,
                                ),
                              ),
                            ),
                          );
                          return;
                        }
                        ref
                            .read(cartProvider.notifier)
                            .setQty(line.product.id, line.qty + 1);
                      },
                      onPriceChanged: (raw) {
                        final cleaned = raw.trim().replaceAll(',', '');
                        final n = double.tryParse(cleaned);
                        if (n != null && n.isFinite && n >= 0) {
                          ref
                              .read(cartProvider.notifier)
                              .setUnitPrice(line.product.id, n);
                        }
                      },
                    ),
                const Divider(height: ShopTokens.section),
                _CustomerSection(
                  choice: customerChoice,
                  enabled: !_busy,
                  isCredit: isCredit,
                  onPick: () => _pickCustomer(isAdmin: isAdmin),
                  onClear: () => setState(() => _customer = null),
                ),
                const SizedBox(height: ShopTokens.lg),
                Text(l10n.paymentMethodLabel, style: context.texts.labelLarge),
                const SizedBox(height: ShopTokens.sm),
                if (paymentsAsync.isLoading && payments.isEmpty)
                  const LinearProgressIndicator()
                else if (paymentsAsync.hasError && payments.isEmpty)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.paymentMethodsFailed,
                          style: context.texts.bodyMedium?.copyWith(
                            color: context.colors.error,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => ref.invalidate(paymentMethodsProvider),
                        child: Text(l10n.tryAgain),
                      ),
                    ],
                  )
                else
                  Wrap(
                    spacing: ShopTokens.sm,
                    runSpacing: ShopTokens.sm,
                    children: [
                      for (final m in payments)
                        FilterPill(
                          label: m.name,
                          compact: true,
                          selected: selectedPayment?.id == m.id,
                          onTap: _busy
                              ? null
                              : () => setState(() {
                                  _paymentId = m.id;
                                  if (m.isCredit &&
                                      _customer != null &&
                                      !_customer!.isSaved) {
                                    _customer = null;
                                  }
                                  if (!m.isCredit) {
                                    _emiEnabled = false;
                                  }
                                  _error = null;
                                }),
                        ),
                    ],
                  ),
                if (isCredit) ...[
                  const SizedBox(height: ShopTokens.sm),
                  Container(
                    padding: const EdgeInsets.all(ShopTokens.sm),
                    decoration: BoxDecoration(
                      color: context.shopColors.warningContainer,
                      borderRadius: BorderRadius.circular(
                        ShopTokens.radiusControl,
                      ),
                    ),
                    child: Text(
                      l10n.udhaarNeedsCustomer,
                      style: context.texts.labelMedium?.copyWith(
                        color: context.shopColors.onWarningContainer,
                      ),
                    ),
                  ),
                ],
                if (isCredit && isAdmin) ...[
                  const SizedBox(height: ShopTokens.lg),
                  Text(
                    l10n.reminderDateLabel,
                    style: context.texts.labelLarge,
                  ),
                  const SizedBox(height: ShopTokens.xs),
                  Wrap(
                    spacing: ShopTokens.sm,
                    runSpacing: ShopTokens.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _pickReminderDate,
                        icon: const Icon(Icons.event_outlined, size: 18),
                        label: Text(
                          _reminderDate == null
                              ? l10n.pickDateButton
                              : formatDateOnly(_reminderDate),
                        ),
                      ),
                      if (_reminderDate != null)
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() => _reminderDate = null),
                          child: Text(l10n.clearDateButton),
                        ),
                    ],
                  ),
                  const SizedBox(height: ShopTokens.sm),
                  TextField(
                    controller: _reminderNote,
                    enabled: !_busy,
                    decoration: InputDecoration(
                      labelText: l10n.reminderNoteLabel,
                    ),
                  ),
                  const SizedBox(height: ShopTokens.lg),
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(ShopTokens.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _emiEnabled,
                            onChanged: _busy
                                ? null
                                : (v) => setState(() {
                                    _emiEnabled = v;
                                    _error = null;
                                  }),
                            title: Text(l10n.emiSetupToggle),
                            subtitle: Text(l10n.emiSetupHelp),
                          ),
                          if (_emiEnabled) ...[
                            const Divider(height: ShopTokens.lg),
                            _EmiSetupFields(
                              total: cart.total,
                              enabled: !_busy,
                              payments: payments,
                              saleMethod: selectedPayment,
                              downPayment: _downPayment,
                              months: _emiMonths,
                              firstDue: _emiFirstDue,
                              downMethodId: selectedDown?.id,
                              onDownChanged: (_) => setState(() {}),
                              onMonthsChanged: (_) => setState(() {}),
                              onPickFirstDue: _pickEmiFirstDue,
                              onClearFirstDue: () =>
                                  setState(() => _emiFirstDue = null),
                              onSelectDownMethod: (id) =>
                                  setState(() => _downPaymentMethodId = id),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: ShopTokens.md),
                TextField(
                  controller: _note,
                  enabled: !_busy,
                  decoration: InputDecoration(labelText: l10n.noteOptional),
                ),
                if (_error != null) ...[
                  const SizedBox(height: ShopTokens.md),
                  Container(
                    padding: const EdgeInsets.all(ShopTokens.md),
                    decoration: BoxDecoration(
                      color: context.colors.errorContainer,
                      borderRadius: BorderRadius.circular(
                        ShopTokens.radiusControl,
                      ),
                    ),
                    child: Text(
                      _error!,
                      style: context.texts.bodyMedium?.copyWith(
                        color: context.colors.onErrorContainer,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: ShopTokens.lg),
                SizedBox(
                  height: ShopTokens.tapTarget,
                  child: FilledButton.icon(
                    onPressed: _busy || cart.isEmpty ? null : _confirm,
                    icon: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check_circle_outline, size: 20),
                    label: Text(
                      _busy
                          ? l10n.saleSaving
                          : l10n.confirmSaleWithTotal(formatMoney(cart.total)),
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
}

double shopTokensPay(CheckoutSheet widget) =>
    widget.embedded ? ShopTokens.md : ShopTokens.page;

class _SavedSaleView extends StatelessWidget {
  const _SavedSaleView({required this.info, required this.onOk});

  final _SavedSaleInfo info;
  final VoidCallback onOk;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(ShopTokens.section),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            Icons.check_circle_rounded,
            size: 64,
            color: context.shopColors.success,
          ),
          const SizedBox(height: ShopTokens.md),
          Text(
            l10n.saleSaved,
            textAlign: TextAlign.center,
            style: context.texts.headlineMedium,
          ),
          if (info.waiting) ...[
            const SizedBox(height: ShopTokens.sm),
            Text(
              l10n.saleWaitingInternet,
              textAlign: TextAlign.center,
              style: context.texts.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: ShopTokens.lg),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(ShopTokens.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SummaryRow(
                    label: l10n.saleRefLabel,
                    value: info.reference,
                    mono: true,
                  ),
                  const SizedBox(height: ShopTokens.sm),
                  _SummaryRow(
                    label: l10n.saleCustomerLabel,
                    value: info.customerLabel,
                  ),
                  const SizedBox(height: ShopTokens.sm),
                  _SummaryRow(
                    label: l10n.paymentMethodLabel,
                    value: info.paymentMethodName,
                  ),
                  const SizedBox(height: ShopTokens.sm),
                  _SummaryRow(
                    label: l10n.totalLabel,
                    value: formatMoney(info.total),
                    mono: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: ShopTokens.lg),
          SizedBox(
            height: ShopTokens.tapTarget,
            child: FilledButton(
              onPressed: onOk,
              child: Text(l10n.okButton),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.mono = false,
  });

  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: context.texts.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: mono
                ? ShopTheme.mono(context, size: 13)
                : context.texts.bodyMedium,
          ),
        ),
      ],
    );
  }
}

class _ProductSearchSection extends ConsumerWidget {
  const _ProductSearchSection({
    required this.controller,
    required this.query,
    required this.errorText,
    required this.onQueryChanged,
    required this.onAdd,
    required this.enabled,
  });

  final TextEditingController controller;
  final String query;
  final String? errorText;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<Product> onAdd;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final products = ref.watch(stockControllerProvider).value ?? const <Product>[];
    final q = query.trim().toLowerCase();
    final matches = products
        .where((p) => p.active)
        .where((p) {
          if (q.isEmpty) return true;
          return p.name.toLowerCase().contains(q) ||
              (p.brand ?? '').toLowerCase().contains(q) ||
              (p.compatibleModels ?? '').toLowerCase().contains(q) ||
              (p.imei ?? '').toLowerCase().contains(q);
        })
        .toList();
    final shown = matches.take(8).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller,
          enabled: enabled,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: l10n.newSaleSearchHint,
            prefixIcon: const Icon(Icons.search),
            errorText: errorText,
            errorMaxLines: 2,
          ),
          onChanged: onQueryChanged,
        ),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: ShopTokens.md),
            child: Text(
              q.isEmpty ? l10n.stockEmpty : l10n.newSaleNoMatches,
              style: context.texts.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          )
        else
          for (final p in shown)
            Padding(
              padding: const EdgeInsets.only(top: ShopTokens.sm),
              child: Material(
                color: colors.surfaceContainerLowest,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
                  side: BorderSide(color: colors.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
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
                            Text(p.name, style: context.texts.titleSmall),
                            const SizedBox(height: 2),
                            Text(
                              [
                                if (p.isUnit && (p.imei ?? '').isNotEmpty)
                                  'IMEI ${p.imei}',
                                if ((p.brand ?? '').isNotEmpty) p.brand!,
                                formatMoney(p.salePrice),
                                p.isOutOfStock ? l10n.outOfStock : l10n.leftCount(p.qty),
                              ].join(' · '),
                              style: context.texts.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: enabled && !p.isOutOfStock
                            ? () => onAdd(p)
                            : null,
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(l10n.newSaleAddProduct),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

class _CustomerSection extends StatelessWidget {
  const _CustomerSection({
    required this.choice,
    required this.enabled,
    required this.isCredit,
    required this.onPick,
    required this.onClear,
  });

  final CustomerChoice? choice;
  final bool enabled;
  final bool isCredit;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final c = choice;
    final String title;
    final String subtitle;
    if (c == null || c.isUnknown) {
      title = l10n.unknownCustomerLabel;
      subtitle = l10n.customerUnknownHelp;
    } else if (c.isSaved) {
      title = c.customerName ?? l10n.unknownCustomerLabel;
      subtitle = (c.customerPhone ?? '').trim().isEmpty
          ? l10n.savedCustomerLabel
          : '${c.customerPhone} · ${l10n.savedCustomerLabel}';
    } else {
      title = c.customerName ?? l10n.unknownCustomerLabel;
      subtitle = l10n.customerTypedNameHelp;
    }

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(ShopTokens.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.saleCustomerLabel, style: context.texts.labelLarge),
            const SizedBox(height: ShopTokens.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  c?.isSaved == true
                      ? Icons.person_outline
                      : c?.kind == CustomerChoiceKind.freeText
                      ? Icons.edit_outlined
                      : Icons.person_off_outlined,
                  size: 20,
                  color: colors.primary,
                ),
                const SizedBox(width: ShopTokens.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: context.texts.titleSmall),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: context.texts.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: ShopTokens.xs),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: ShopTokens.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (c != null && !c.isUnknown)
                    TextButton(
                      onPressed: enabled ? onClear : null,
                      child: Text(l10n.clearCustomerButton),
                    ),
                  TextButton(
                    onPressed: enabled ? onPick : null,
                    child: Text(
                      c == null || c.isUnknown
                          ? l10n.customerPickButton
                          : l10n.saleCustomerPickerChange,
                    ),
                  ),
                ],
              ),
            ),
            if (isCredit && (c == null || !c.isSaved))
              Padding(
                padding: const EdgeInsets.only(top: ShopTokens.xs),
                child: Text(
                  l10n.udhaarNeedsCustomer,
                  style: context.texts.labelSmall?.copyWith(
                    color: colors.error,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EmiSetupFields extends StatelessWidget {
  const _EmiSetupFields({
    required this.total,
    required this.enabled,
    required this.payments,
    required this.saleMethod,
    required this.downPayment,
    required this.months,
    required this.firstDue,
    required this.downMethodId,
    required this.onDownChanged,
    required this.onMonthsChanged,
    required this.onPickFirstDue,
    required this.onClearFirstDue,
    required this.onSelectDownMethod,
  });

  final double total;
  final bool enabled;
  final List<PaymentMethod> payments;
  final PaymentMethod? saleMethod;
  final TextEditingController downPayment;
  final TextEditingController months;
  final DateTime? firstDue;
  final String? downMethodId;
  final ValueChanged<String> onDownChanged;
  final ValueChanged<String> onMonthsChanged;
  final VoidCallback onPickFirstDue;
  final VoidCallback onClearFirstDue;
  final ValueChanged<String> onSelectDownMethod;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final parsedDown = double.tryParse(
      downPayment.text.trim().replaceAll(',', ''),
    );
    final down = parsedDown != null && parsedDown.isFinite && parsedDown >= 0
        ? parsedDown
        : 0.0;
    final monthCount = int.tryParse(months.text.trim()) ?? 0;
    final EmiPreview? preview = monthCount > 0 && monthCount <= 120 &&
            firstDue != null &&
            down >= 0 &&
            down < total
        ? buildEmiPreview(
            total: total,
            downPayment: down,
            months: monthCount,
            firstDueDate: firstDue!,
          )
        : null;
    final nonCredit = payments.where((m) => !m.isCredit).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: downPayment,
                enabled: enabled,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.downPaymentLabel,
                  prefixText: 'Rs ',
                ),
                onChanged: onDownChanged,
              ),
            ),
            const SizedBox(width: ShopTokens.md),
            Expanded(
              child: TextField(
                controller: months,
                enabled: enabled,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.emiMonthsLabel,
                ),
                onChanged: onMonthsChanged,
              ),
            ),
          ],
        ),
        if (down > 0) ...[
          const SizedBox(height: ShopTokens.md),
          Text(
            l10n.downPaymentMethodLabel,
            style: context.texts.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: ShopTokens.sm),
          Wrap(
            spacing: ShopTokens.sm,
            runSpacing: ShopTokens.sm,
            children: [
              for (final m in nonCredit)
                FilterPill(
                  label: m.name,
                  compact: true,
                  selected: m.id == downMethodId,
                  onTap: enabled ? () => onSelectDownMethod(m.id) : null,
                ),
            ],
          ),
        ],
        const SizedBox(height: ShopTokens.md),
        Text(
          l10n.emiFirstDueLabel,
          style: context.texts.labelMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: ShopTokens.xs),
        Wrap(
          spacing: ShopTokens.sm,
          runSpacing: ShopTokens.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: enabled ? onPickFirstDue : null,
              icon: const Icon(Icons.event_outlined, size: 18),
              label: Text(
                firstDue == null
                    ? l10n.pickDateButton
                    : formatDateOnly(firstDue),
              ),
            ),
            if (firstDue != null)
              TextButton(
                onPressed: enabled ? onClearFirstDue : null,
                child: Text(l10n.clearDateButton),
              ),
          ],
        ),
        if (preview != null) ...[
          const SizedBox(height: ShopTokens.md),
          Container(
            padding: const EdgeInsets.all(ShopTokens.md),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.emiSchedulePreviewTitle,
                  style: context.texts.titleSmall,
                ),
                const SizedBox(height: ShopTokens.sm),
                _PreviewRow(
                  label: l10n.emiTotalPriceLabel,
                  value: formatMoney(preview.total),
                ),
                _PreviewRow(
                  label: l10n.emiDownPaymentLine,
                  value: formatMoney(preview.downPayment),
                ),
                _PreviewRow(
                  label: l10n.emiFinancedLabel,
                  value: formatMoney(preview.financed),
                ),
                _PreviewRow(
                  label: l10n.emiMonthlyLabel,
                  value: formatMoney(preview.monthly),
                ),
                _PreviewRow(
                  label: l10n.emiLastPaymentLabel,
                  value: formatMoney(preview.lastAmount),
                ),
                const Divider(height: ShopTokens.lg),
                for (final item in preview.items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${item.seq}. ${formatDateOnly(item.dueDate)}',
                            style: context.texts.labelSmall,
                          ),
                        ),
                        Text(
                          formatMoney(item.amount),
                          style: ShopTheme.mono(context, size: 12),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: context.texts.labelSmall)),
          Text(
            value,
            style: ShopTheme.mono(context, size: 13, weight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

class _CartLineEditor extends StatelessWidget {
  const _CartLineEditor({
    required this.line,
    required this.priceController,
    required this.priceLabel,
    required this.lessTooltip,
    required this.moreTooltip,
    required this.removeTooltip,
    required this.priceError,
    required this.enabled,
    required this.onDecrease,
    required this.onIncrease,
    required this.onPriceChanged,
  });

  final CartLine line;
  final TextEditingController priceController;
  final String priceLabel;
  final String lessTooltip;
  final String moreTooltip;
  final String removeTooltip;
  final String? priceError;
  final bool enabled;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final ValueChanged<String> onPriceChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: ShopTokens.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            line.product.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.texts.titleMedium,
          ),
          const SizedBox(height: 2),
          Text(
            AppLocalizations.of(
              context,
            ).listPricePrefix(formatMoney(line.product.salePrice)),
            style: context.texts.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: ShopTokens.sm),
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLowest,
                  border: Border.all(color: colors.outlineVariant),
                  borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                      tooltip: line.qty <= 1 ? removeTooltip : lessTooltip,
                      onPressed: enabled ? onDecrease : null,
                      icon: Icon(
                        line.qty <= 1 ? Icons.delete_outline : Icons.remove,
                        size: 18,
                      ),
                    ),
                    Text(
                      '${line.qty}',
                      style: ShopTheme.mono(context, size: 15),
                    ),
                    IconButton(
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                      tooltip: moreTooltip,
                      onPressed: enabled ? onIncrease : null,
                      icon: const Icon(Icons.add, size: 18),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              SizedBox(
                width: 124,
                child: TextField(
                  controller: priceController,
                  enabled: enabled,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: priceLabel,
                    prefixText: 'Rs ',
                    errorText: priceError,
                  ),
                  onChanged: onPriceChanged,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
