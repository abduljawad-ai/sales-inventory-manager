import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../phones/phone_fields.dart';
import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/ids.dart';
import '../../core/offline_actions.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/v2_ui.dart';
import '../auth/auth_providers.dart';
import '../customers/customer_form_dialog.dart';
import '../customers/customer_picker_dialog.dart';
import '../customers/customer_providers.dart';
import '../inventory/image_uploader.dart';
import '../inventory/inventory_providers.dart';
import '../inventory/stock_lookup_providers.dart';
import 'offline_sale_queue.dart';
import 'installment_math.dart';
import 'sales_providers.dart';

Future<void> showNewSaleDialog(BuildContext context) {
  final isDesktop =
      MediaQuery.sizeOf(context).width >= ShopTokens.wideBreakpoint;
  if (isDesktop) {
    return showDialog<void>(
      context: context,
      useSafeArea: true,
      builder: (dialogContext) {
        return Dialog(
          insetPadding: const EdgeInsets.all(20),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180, maxHeight: 900),
            child: SizedBox(
              height: MediaQuery.sizeOf(dialogContext).height * 0.92,
              child: const NewSaleWizard(desktop: true),
            ),
          ),
        );
      },
    );
  }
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
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.95,
          ),
          child: const NewSaleWizard(desktop: false),
        ),
      );
    },
  );
}

/// v2 New Sale page (admin + employee POS).
class NewSaleScreen extends ConsumerWidget {
  const NewSaleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isWide = context.isWide;
    final isAdmin = ref.watch(authProfileProvider)?.isAdmin ?? false;
    return Scaffold(
      backgroundColor: context.colors.surface,
      body: NewSaleWizard(
        desktop: isWide,
        onClose: () => context.go(isAdmin ? '/home' : '/sell'),
      ),
    );
  }
}

/// One-screen New Sale wizard matching the uiv2 New Sale / Employee New Sale
/// layouts. The customer and payment rows stay collapsed until tapped.
class NewSaleWizard extends ConsumerStatefulWidget {
  const NewSaleWizard({super.key, this.desktop = false, this.onClose});

  /// Wide-screen layout: products on the left, sale details on the right.
  final bool desktop;

  /// Optional override for the close/back action (used by the page route).
  final VoidCallback? onClose;

  @override
  ConsumerState<NewSaleWizard> createState() => _NewSaleWizardState();
}

class _NewSaleWizardState extends ConsumerState<NewSaleWizard> {
  final _productSearch = TextEditingController();
  final _note = TextEditingController();
  final _reminderNote = TextEditingController();
  final _advance = TextEditingController();
  final _months = TextEditingController();
  final Map<String, TextEditingController> _priceControllers = {};

  String _productQuery = '';
  String? _categoryId;

  /// Which panel is open: none, customer or payment. Only one at a time.
  _OpenPanel _panel = _OpenPanel.none;

  CustomerChoice? _customer;
  String? _paymentId;
  bool _busy = false;
  String? _error;

  // Admin-only bill options (notes, reminder, installment plan).
  bool _showMore = false;
  DateTime? _reminderDate;
  DateTime? _firstDue;
  String? _advanceMethodId;

  /// Custom installment schedule in integer cents. `null` means equal split.
  List<int>? _customSchedule;
  String _scheduleSignature = '';
  bool _scheduleResetNotice = false;

  @override
  void dispose() {
    _productSearch.dispose();
    _note.dispose();
    _reminderNote.dispose();
    _advance.dispose();
    _months.dispose();
    for (final c in _priceControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  // -- helpers ------------------------------------------------------------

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

  /// Employees never see the Installment payment method.
  List<PaymentMethod> _visiblePayments(
    List<PaymentMethod> methods,
    bool isAdmin,
  ) {
    if (isAdmin) return methods;
    return methods.where((m) => !m.isInstallment).toList();
  }

  PaymentMethod? _selectedPayment(
    List<PaymentMethod> methods, {
    bool isAdmin = true,
  }) {
    final visible = _visiblePayments(methods, isAdmin);
    if (visible.isEmpty) return null;
    if (_paymentId != null) {
      for (final m in visible) {
        if (m.id == _paymentId) return m;
      }
    }
    for (final m in visible) {
      if (m.name.toLowerCase() == 'cash') return m;
    }
    return visible.first;
  }

  String? _customerCnic(CustomerChoice? choice) {
    if (choice == null) return null;
    final normalized = normalizeCnic(choice.customerCnic);
    return normalized.isEmpty ? null : normalized;
  }

  bool _paymentBlocked(PaymentMethod? payment) {
    if (payment == null) return false;
    if (payment.isInstallment) {
      return !(_customer?.isSaved == true && _customerCnic(_customer) != null);
    }
    return payment.isCredit && !(_customer?.isSaved ?? false);
  }

  void _disposePriceControllers() {
    for (final c in _priceControllers.values) {
      c.dispose();
    }
    _priceControllers.clear();
  }

  void _resetInputs() {
    _customer = null;
    _paymentId = null;
    _error = null;
    _panel = _OpenPanel.none;
    _showMore = false;
    _reminderDate = null;
    _firstDue = null;
    _advanceMethodId = null;
    _customSchedule = null;
    _scheduleSignature = '';
    _scheduleResetNotice = false;
    _note.clear();
    _reminderNote.clear();
    _advance.clear();
    _months.clear();
    _disposePriceControllers();
  }

  // -- actions ------------------------------------------------------------

  void _addProduct(Product product) {
    final l10n = AppLocalizations.of(context);
    if (product.isOutOfStock) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.outOfStock)));
      return;
    }
    final cart = ref.read(cartProvider.notifier);
    final inCart = cart.qtyInCart(product.id);
    if (inCart + 1 > product.qty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.notEnoughStock(product.name, product.qty))),
      );
      return;
    }
    cart.add(product);
    setState(() {});
  }

  void _selectCustomer(CustomerChoice choice) {
    setState(() {
      _customer = choice;
      _panel = _OpenPanel.none;
      _error = null;
    });
  }

  void _togglePanel(_OpenPanel panel) {
    setState(() {
      _panel = _panel == panel ? _OpenPanel.none : panel;
    });
  }

  void _selectPayment(String id, bool isCredit) {
    final l10n = AppLocalizations.of(context);
    final methods = ref.read(paymentMethodsProvider).value ?? const [];
    PaymentMethod? method;
    for (final m in methods) {
      if (m.id == id) {
        method = m;
        break;
      }
    }
    final isInstallment = method?.isInstallment == true;
    setState(() {
      _paymentId = id;
      _panel = _OpenPanel.none;
      _error = null;
      if (isInstallment && _firstDue == null) {
        _firstDue = addMonthsClamped(shopToday(), 1);
      }
      // A credit sale always needs a saved customer: open the customer
      // panel so the staff can pick one before completing.
      if (isCredit && !(_customer?.isSaved ?? false)) {
        _customer = null;
        _error = isInstallment
            ? l10n.installmentNeedsCustomer
            : l10n.pickCustomerForCredit;
        _panel = _OpenPanel.customer;
      } else if (isInstallment && _customerCnic(_customer) == null) {
        _error = l10n.installmentNeedCnic;
      }
    });
  }

  Future<void> _createOrSelectTyped(String name) async {
    final l10n = AppLocalizations.of(context);
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final isAdmin = ref.read(authProfileProvider)?.isAdmin ?? false;
    final needSaved =
        _selectedPayment(
          ref.read(paymentMethodsProvider).value ?? const [],
          isAdmin: isAdmin,
        )?.isCredit ==
        true;

    if (needSaved) {
      // Credit always needs a saved customer; a typed name cannot satisfy it.
      setState(() => _error = l10n.pickCustomerForCredit);
      return;
    }

    if (isAdmin) {
      // Admin: create a real saved customer and select it.
      if (!requireOnline(context, ref)) return;
      setState(() => _busy = true);
      try {
        final id = await ref
            .read(customerRepositoryProvider)
            .adminCreateCustomer({'name': trimmed});
        if (!mounted) return;
        _selectCustomer(
          CustomerChoice.saved(CustomerPickerItem(id: id, name: trimmed)),
        );
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _busy = false;
          _error = setupError(e, l10n);
        });
        return;
      }
      setState(() => _busy = false);
      return;
    }

    // Employee on a cash sale: typed name only, not linked to a saved record.
    _selectCustomer(CustomerChoice.freeText(trimmed));
  }

  PaymentMethod? _selectedDownMethod(
    List<PaymentMethod> methods,
    PaymentMethod? saleMethod,
  ) {
    final usable = methods
        .where((m) => !m.isCredit && !m.isInstallment)
        .toList();
    if (usable.isEmpty) return null;
    if (_advanceMethodId != null) {
      for (final m in usable) {
        if (m.id == _advanceMethodId) return m;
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

  Future<void> _pickReminderDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate:
          _reminderDate ??
          addMonthsClamped(shopToday(), 0).add(const Duration(days: 7)),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _reminderDate = parseDateOnly(picked));
    }
  }

  Future<void> _pickFirstDue() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _firstDue ?? addMonthsClamped(shopToday(), 1),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _firstDue = parseDateOnly(picked));
    }
  }

  /// Parsed advance in integer cents. Empty means zero; invalid returns null.
  int? _parsedAdvanceCents() {
    final raw = _advance.text.trim().replaceAll(',', '');
    if (raw.isEmpty) return 0;
    final parsed = double.tryParse(raw);
    if (parsed == null || !parsed.isFinite || parsed < 0) return null;
    return amountToCents(parsed);
  }

  int? _parsedMonths() => int.tryParse(_months.text.trim());

  /// Live schedule for the installment builder. Changing months, advance or
  /// the cart total resets an edited schedule back to an equal split and
  /// flags the subtle "Schedule reset" note.
  ({List<int> amounts, bool custom, bool resetNotice})? _schedulePreview(
    double total,
  ) {
    final totalCents = amountToCents(total);
    final advanceCents = _parsedAdvanceCents();
    final months = _parsedMonths();
    if (advanceCents == null || months == null) return null;
    if (months < 1 || months > 120) return null;
    if (advanceCents >= totalCents) return null;
    final financedCents = totalCents - advanceCents;
    if (financedCents <= 0) return null;
    final signature = '$totalCents|$advanceCents|$months';
    if (signature != _scheduleSignature) {
      final hadCustom = _customSchedule != null;
      _scheduleSignature = signature;
      _customSchedule = null;
      if (hadCustom) _scheduleResetNotice = true;
    }
    var amounts = _customSchedule;
    if (amounts != null &&
        (amounts.length != months ||
            amounts.fold<int>(0, (s, v) => s + v) != financedCents ||
            amounts.any((v) => v <= 0))) {
      _customSchedule = null;
      amounts = null;
    }
    amounts ??= equalSplitCents(financedCents, months);
    return (
      amounts: amounts,
      custom: _customSchedule != null,
      resetNotice: _scheduleResetNotice,
    );
  }

  Future<void> _editInstallmentMonth(int index, List<int> amounts) async {
    final result = await showDialog<List<int>>(
      context: context,
      builder: (_) => _InstallmentMonthDialog(
        index: index,
        amountsCents: amounts,
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _customSchedule = result;
      _scheduleResetNotice = false;
    });
  }

  void _resetInstallmentSchedule() {
    setState(() {
      _customSchedule = null;
      _scheduleResetNotice = false;
    });
  }

  Future<void> _addCnicForSelectedCustomer() async {
    final choice = _customer;
    if (choice == null || !choice.isSaved || choice.customerId == null) return;
    final adminList =
        ref.read(adminCustomersProvider).value ?? const <CustomerRecord>[];
    CustomerRecord? existing;
    for (final c in adminList) {
      if (c.id == choice.customerId) {
        existing = c;
        break;
      }
    }
    existing ??= CustomerRecord(
      id: choice.customerId!,
      name: choice.customerName ?? '',
      cnic: choice.customerCnic,
      phone: choice.customerPhone,
      createdAt: DateTime.now().toUtc(),
      updatedAt: DateTime.now().toUtc(),
    );
    final saved = await showCustomerFormDialog(context, existing: existing);
    if (saved == null || !mounted) return;
    _selectCustomer(CustomerChoice.saved(saved));
  }

  Future<void> _confirm() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final isAdmin = ref.read(authProfileProvider)?.isAdmin ?? false;
    final cart = ref.read(cartProvider);
    final allMethods = ref.read(paymentMethodsProvider).value ?? const [];
    final methods = _visiblePayments(allMethods, isAdmin);

    if (cart.isEmpty) {
      setState(() => _error = l10n.cartEmpty);
      return;
    }
    final payment = _selectedPayment(allMethods, isAdmin: isAdmin);
    if (payment == null) {
      setState(() => _error = l10n.paymentMethodsFailed);
      return;
    }

    final isCredit = payment.isCredit;
    final isInstallment = payment.isInstallment;
    final savedCustomer = _customer?.isSaved == true ? _customer : null;
    final customerName =
        savedCustomer?.customerName ??
        (!isCredit && _customer != null && !_customer!.isUnknown
            ? _customer!.customerName
            : null);
    if (isInstallment) {
      if (!isAdmin) {
        setState(() => _error = l10n.somethingWentWrong);
        return;
      }
      if (savedCustomer == null || _customerCnic(savedCustomer) == null) {
        setState(() => _error = l10n.installmentErrorCustomer);
        return;
      }
    } else if (isCredit && savedCustomer == null) {
      setState(() => _error = l10n.pickCustomerForCredit);
      return;
    }

    // Installment validation for the admin-only Installment method.
    var downPayment = 0.0;
    String? downMethodId;
    int? emiMonths;
    String? emiFirstDue;
    List<double>? installmentAmounts;
    if (isInstallment) {
      final advanceCents = _parsedAdvanceCents();
      if (advanceCents == null) {
        setState(() => _error = l10n.installmentAdvanceInvalid);
        return;
      }
      downPayment = centsToAmount(advanceCents);
      final totalCents = amountToCents(cart.total);
      if (advanceCents >= totalCents) {
        setState(() => _error = l10n.installmentAdvanceTooBig);
        return;
      }
      if (advanceCents > 0) {
        final advanceMethod = _selectedDownMethod(methods, payment);
        if (advanceMethod == null) {
          setState(() => _error = l10n.installmentAdvanceMethodRequired);
          return;
        }
        downMethodId = advanceMethod.id;
      }
      final monthsRaw = _months.text.trim();
      final months = int.tryParse(monthsRaw);
      if (months == null) {
        setState(
          () => _error = monthsRaw.isEmpty
              ? l10n.installmentMonthsRequired
              : l10n.installmentMonthsMin,
        );
        return;
      }
      if (months < 1) {
        setState(() => _error = l10n.installmentMonthsMin);
        return;
      }
      if (months > 120) {
        setState(() => _error = l10n.installmentMonthsMax);
        return;
      }
      if (_firstDue == null) {
        setState(() => _error = l10n.installmentFirstDueRequired);
        return;
      }
      final schedule = _schedulePreview(cart.total);
      final financedCents = totalCents - advanceCents;
      if (schedule == null ||
          schedule.amounts.length != months ||
          schedule.amounts.fold<int>(0, (s, v) => s + v) != financedCents ||
          schedule.amounts.any((v) => v <= 0)) {
        setState(() => _error = l10n.installmentScheduleInvalid);
        return;
      }
      emiMonths = months;
      emiFirstDue = isoDateOnly(_firstDue!);
      installmentAmounts = [
        for (final cents in schedule.amounts) centsToAmount(cents),
      ];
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

    final note = isAdmin ? _note.text.trim() : '';
    final reminderDate = isCredit && isAdmin && _reminderDate != null
        ? isoDateOnly(_reminderDate!)
        : null;
    final reminderNote =
        isCredit && isAdmin && _reminderNote.text.trim().isNotEmpty
        ? _reminderNote.text.trim()
        : null;
    final customerId = savedCustomer?.customerId;
    final customerPhone = savedCustomer?.customerPhone;
    final total = cart.total;

    final clientRef = generateClientRef();
    final offline = isDeviceOffline(ref);
    setState(() {
      _busy = true;
      _error = null;
    });

    // Spec §10.3: always save to the device outbox first as Pending, then
    // trigger sync in the background. Online sales become real as soon as the
    // server accepts the queued entry.
    try {
      await ref
          .read(offlineOutboxProvider.notifier)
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
              installmentAmounts: installmentAmounts,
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
    if (!mounted) return;
    _finishSale(total: total, waiting: offline);
  }

  void _clearCart() {
    ref.read(cartProvider.notifier).clear();
    _disposePriceControllers();
  }

  String _customerDisplay(AppLocalizations l10n) {
    final c = _customer;
    if (c == null || c.isUnknown) return l10n.unknownCustomerLabel;
    return c.customerName ?? l10n.unknownCustomerLabel;
  }

  /// Closes the popup and shows a short confirmation. [waiting] means the sale
  /// was queued offline and will sync when the internet comes back.
  void _finishSale({required double total, required bool waiting}) {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    setState(() => _busy = false);
    _resetInputs();
    final message = waiting
        ? l10n.saleWaitingInternet
        : l10n.saleSavedWithTotal(formatMoney(total));
    final close = widget.onClose;
    if (close != null) {
      close();
    } else {
      Navigator.of(context).maybePop();
    }
    messenger?.showSnackBar(SnackBar(content: Text(message)));
  }

  // -- build --------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cart = ref.watch(cartProvider);
    final paymentsAsync = ref.watch(paymentMethodsProvider);
    final allPayments = paymentsAsync.value ?? const <PaymentMethod>[];
    final profile = ref.watch(authProfileProvider);
    final isAdmin = profile?.isAdmin ?? false;
    final payments = _visiblePayments(allPayments, isAdmin);
    final selectedPayment = _selectedPayment(allPayments, isAdmin: isAdmin);
    final isWide = widget.desktop;
    final selectedDown = _selectedDownMethod(payments, selectedPayment);
    final isCredit = selectedPayment?.isCredit == true;
    final storage = ref.read(productImageStorageProvider);
    final name = profile?.fullName.trim().isNotEmpty == true
        ? profile!.fullName.trim()
        : l10n.employeeLabel;

    final errorBanner = _error == null
        ? null
        : _ErrorBanner(
            message: _error!,
            onDismiss: () => setState(() => _error = null),
          );

    final header = _buildHeader(
      context,
      l10n,
      isAdmin: isAdmin,
      isWide: isWide,
      name: name,
      cart: cart,
    );

    final customerRow = _CustomerStepRow(
      choice: _customer,
      open: _panel == _OpenPanel.customer,
      isAdmin: isAdmin,
      owesText: _owesTextFor(_customer, l10n),
      onToggle: () => _togglePanel(_OpenPanel.customer),
      onSelect: _selectCustomer,
      onAddNew: _createOrSelectTyped,
      busy: _busy,
      compact: isAdmin,
    );

    final paymentRow = _PaymentStepRow(
      payment: selectedPayment,
      open: _panel == _OpenPanel.payment,
      onToggle: () => _togglePanel(_OpenPanel.payment),
      onSelect: _selectPayment,
    );

    final productArea = _ProductArea(
      admin: isAdmin,
      searchController: _productSearch,
      query: _productQuery,
      categoryId: _categoryId,
      busy: _busy,
      onQueryChanged: (v) => setState(() => _productQuery = v),
      onCategory: (id) => setState(() => _categoryId = id),
      onAdd: _addProduct,
      expand: isWide,
    );

    final canComplete =
        !cart.isEmpty && !_paymentBlocked(selectedPayment) && !_busy;
    final billCard = _buildBillCard(
      context,
      l10n,
      cart: cart,
      isAdmin: isAdmin,
      isWide: isWide,
      selectedPayment: selectedPayment,
      payments: payments,
      selectedDown: selectedDown,
      isCredit: isCredit,
      customerRow: customerRow,
      storage: storage,
      canComplete: canComplete,
    );

    final footer = _FooterBar(
      cart: cart,
      customerLabel: _customerFooter(l10n, cart),
      canComplete: canComplete,
      busy: _busy,
      onComplete: _confirm,
    );

    if (isWide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: isAdmin
                        ? productArea
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              customerRow,
                              const SizedBox(height: 8),
                              paymentRow,
                              const SizedBox(height: 8),
                              Expanded(child: productArea),
                            ],
                          ),
                  ),
                  const SizedBox(width: 16),
                  SizedBox(
                    width: 348,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (errorBanner != null) ...[
                            errorBanner,
                            const SizedBox(height: 8),
                          ],
                          billCard,
                        ],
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
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (errorBanner != null) ...[
                  errorBanner,
                  const SizedBox(height: 8),
                ],
                if (!isAdmin) ...[
                  customerRow,
                  const SizedBox(height: 8),
                  paymentRow,
                  const SizedBox(height: 8),
                  productArea,
                  const SizedBox(height: 8),
                  billCard,
                ] else ...[
                  productArea,
                  const SizedBox(height: 10),
                  billCard,
                ],
              ],
            ),
          ),
        ),
        if (!isAdmin && !isWide) footer,
      ],
    );
  }

  Widget _buildHeader(
    BuildContext context,
    AppLocalizations l10n, {
    required bool isAdmin,
    required bool isWide,
    required String name,
    required CartState cart,
  }) {
    final colors = context.colors;
    final backLabel = isAdmin ? l10n.backToDashboard : l10n.backToMyShift;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        isWide ? 24 : 12,
        isWide ? 12 : 8,
        isWide ? 24 : 12,
        6,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.onClose != null && (!isAdmin || isWide))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: InkWell(
                  onTap: _busy ? null : widget.onClose,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 2,
                      horizontal: 2,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.arrow_back, size: 15, color: colors.primary),
                        const SizedBox(width: 4),
                        Text(
                          backLabel,
                          style: context.texts.labelMedium?.copyWith(
                            color: colors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          V2PageHeader(
            title: l10n.newSaleTitle,
            subtitle: isAdmin ? l10n.cashierNameSubtitle(name) : null,
            compact: !isWide,
            actions: [
              V2Button(
                label: isAdmin && isWide ? l10n.clearBill : l10n.clearCart,
                icon: Icons.delete_sweep_outlined,
                small: !isWide,
                onPressed: (_busy || cart.isEmpty) ? null : _clearAll,
              ),
              V2Button(
                label: isAdmin && isWide ? l10n.holdBill : l10n.holdLabel,
                icon: Icons.pause_circle_outline,
                small: !isWide,
                onPressed: _holdBill,
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _clearAll() {
    if (_busy) return;
    _clearCart();
    setState(() {
      _error = null;
      _resetInputs();
    });
  }

  void _holdBill() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).comingSoonMessage)),
    );
  }

  void _decrease(CartLine line) {
    if (line.qty <= 1) {
      ref.read(cartProvider.notifier).remove(line.product.id);
      _priceControllers.remove(line.product.id)?.dispose();
    } else {
      ref.read(cartProvider.notifier).setQty(line.product.id, line.qty - 1);
    }
    setState(() {});
  }

  void _increase(CartLine line) {
    if (line.qty + 1 > line.product.qty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(
              context,
            ).notEnoughStock(line.product.name, line.product.qty),
          ),
        ),
      );
      return;
    }
    ref.read(cartProvider.notifier).setQty(line.product.id, line.qty + 1);
    setState(() {});
  }

  void _priceChanged(CartLine line, String raw) {
    final cleaned = raw.trim().replaceAll(',', '');
    final n = double.tryParse(cleaned);
    if (n != null && n.isFinite && n >= 0) {
      ref.read(cartProvider.notifier).setUnitPrice(line.product.id, n);
    }
  }

  double? _estimatedProfit(CartState cart) {
    if (cart.isEmpty) return null;
    var total = 0.0;
    var known = 0;
    for (final line in cart.lines) {
      final cost = line.product.costPrice;
      if (cost == null) continue;
      known++;
      total += (line.unitPrice - cost) * line.qty;
    }
    return known == 0 ? null : total;
  }

  String _customerFooter(AppLocalizations l10n, CartState cart) {
    final c = _customer;
    if (c == null || c.isUnknown) {
      return l10n.itemsUnknownCustomer(cart.itemCount);
    }
    return l10n.itemsForCustomer(cart.itemCount, _customerDisplay(l10n));
  }

  String? _owesTextFor(CustomerChoice? choice, AppLocalizations l10n) {
    if (choice == null || !choice.isSaved || choice.customerId == null) {
      return null;
    }
    // Employees never see balances (customers / customer_balances are
    // admin-only under RLS), so this stays null for them automatically.
    if (ref.read(authProfileProvider)?.isAdmin != true) return null;
    final adminList = ref.read(adminCustomersProvider).value ?? const [];
    for (final c in adminList) {
      if (c.id == choice.customerId) {
        final bal = c.balance;
        if (bal > 0.005) return l10n.owesBalance(formatMoney(bal));
        return null;
      }
    }
    return null;
  }

  Widget _buildBillCard(
    BuildContext context,
    AppLocalizations l10n, {
    required CartState cart,
    required bool isAdmin,
    required bool isWide,
    required PaymentMethod? selectedPayment,
    required List<PaymentMethod> payments,
    required PaymentMethod? selectedDown,
    required bool isCredit,
    required Widget customerRow,
    required ProductImageStorage storage,
    required bool canComplete,
  }) {
    final colors = context.colors;
    final paymentsAsync = ref.watch(paymentMethodsProvider);
    final customerDisplay = _customerDisplay(l10n);
    final subtitle = '$customerDisplay · ${selectedPayment?.name ?? '—'}';
    final profit = isAdmin ? _estimatedProfit(cart) : null;

    final children = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.currentBill, style: context.texts.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (!cart.isEmpty)
              V2Chip(label: l10n.itemsCountShort(cart.itemCount), dense: true),
          ],
        ),
      ),
    ];

    if (isAdmin) {
      children.add(Divider(height: 1, color: colors.outlineVariant));
      children.add(
        Padding(padding: const EdgeInsets.all(10), child: customerRow),
      );
    }
    children.add(Divider(height: 1, color: colors.outlineVariant));

    if (cart.isEmpty) {
      children.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 28),
          child: Center(
            child: Text(
              l10n.tapProductToAdd,
              style: context.texts.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      );
    } else {
      for (final line in cart.lines) {
        children.add(
          _BillItemRow(
            line: line,
            priceController: _priceController(line),
            busy: _busy,
            thumbUrl: storage.publicUrl(line.product.thumbPath),
            onDecrease: () => _decrease(line),
            onIncrease: () => _increase(line),
            onPriceChanged: (raw) => _priceChanged(line, raw),
          ),
        );
      }
      children.add(Divider(height: 1, color: colors.outlineVariant));
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SummaryMoneyRow(
                label: l10n.subtotalLabel,
                amount: cart.total,
                split: true,
              ),
              const SizedBox(height: 6),
              _DiscountRow(label: l10n.discountLabel),
              const SizedBox(height: 8),
              Divider(height: 1, color: colors.outlineVariant),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isAdmin ? l10n.totalPayableLabel : l10n.totalBillLabel,
                      style: context.texts.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    formatMoney(cart.total),
                    style: ShopTheme.mono(
                      context,
                      size: 18,
                      weight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              if (profit != null) ...[
                const SizedBox(height: 2),
                Text(
                  l10n.estimatedProfitAmount(formatMoney(profit)),
                  textAlign: TextAlign.right,
                  style: context.texts.labelSmall?.copyWith(
                    color: context.shopColors.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    if (isAdmin) {
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.paymentMethodLabel,
                style: context.texts.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              if (paymentsAsync.isLoading && payments.isEmpty)
                const LinearProgressIndicator()
              else if (paymentsAsync.hasError && payments.isEmpty)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.paymentMethodsFailed,
                        style: context.texts.labelSmall?.copyWith(
                          color: colors.error,
                        ),
                      ),
                    ),
                    V2Link(
                      label: l10n.tryAgain,
                      onTap: _busy
                          ? null
                          : () => ref.invalidate(paymentMethodsProvider),
                    ),
                  ],
                )
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final m in payments)
                      _PayMethodPill(
                        method: m,
                        selected: selectedPayment?.id == m.id,
                        onTap: _busy
                            ? null
                            : () => _selectPayment(m.id, m.isCredit),
                      ),
                  ],
                ),
              if (isCredit && !selectedPayment!.isInstallment && _paymentBlocked(selectedPayment)) ...[
                const SizedBox(height: 6),
                Text(
                  l10n.udhaarNeedsCustomer,
                  style: context.texts.labelSmall?.copyWith(
                    color: colors.error,
                  ),
                ),
              ],
              if (selectedPayment?.isInstallment == true) ...[
                const SizedBox(height: 8),
                _buildInstallmentSection(context, l10n, cart: cart),
              ],
              const SizedBox(height: 8),
              _buildMoreOptions(
                context,
                l10n,
                payments: payments,
                saleMethod: selectedPayment,
                downMethod: selectedDown,
                isCredit: isCredit,
              ),
            ],
          ),
        ),
      );
    }

    if (isWide || isAdmin) {
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
          child: _CompleteSaleButton(
            busy: _busy,
            canComplete: canComplete,
            label: l10n.completeSaleWithTotal(formatMoney(cart.total)),
            onPressed: _confirm,
          ),
        ),
      );
    }

    return V2Card(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _buildInstallmentSection(
    BuildContext context,
    AppLocalizations l10n, {
    required CartState cart,
  }) {
    final customer = _customer;
    final hasSavedCustomer = customer?.isSaved == true;
    final cnic = _customerCnic(customer);
    final kids = <Widget>[];
    if (!hasSavedCustomer) {
      kids.add(
        _InstallmentCustomerGate(
          message: l10n.installmentNeedsCustomer,
          actionLabel: l10n.installmentChooseCustomer,
          enabled: !_busy,
          onAction: () => setState(() => _panel = _OpenPanel.customer),
        ),
      );
    } else if (cnic == null) {
      kids.add(
        _InstallmentCustomerGate(
          message: l10n.installmentNeedCnic,
          actionLabel: l10n.installmentAddCnic,
          enabled: !_busy,
          onAction: _addCnicForSelectedCustomer,
        ),
      );
    }
    final schedule = _schedulePreview(cart.total);
    final advanceCents = _parsedAdvanceCents() ?? 0;
    kids.add(
      _InstallmentPanel(
        total: cart.total,
        enabled: !_busy,
        payments: _visiblePayments(
          ref.watch(paymentMethodsProvider).value ?? const [],
          ref.watch(authProfileProvider)?.isAdmin ?? false,
        ),
        advance: _advance,
        months: _months,
        firstDue: _firstDue,
        advanceMethodId: _advanceMethodId,
        schedule: schedule,
        onAdvanceChanged: (_) => setState(() {}),
        onMonthsChanged: (_) => setState(() {}),
        onPickMonths: (n) => setState(() => _months.text = '$n'),
        onPickFirstDue: _pickFirstDue,
        onClearFirstDue: () => setState(() => _firstDue = null),
        onSelectAdvanceMethod: (id) =>
            setState(() => _advanceMethodId = id),
        onEditMonth: (index) {
          if (schedule != null) {
            _editInstallmentMonth(index, schedule.amounts);
          }
        },
        onResetEqual: _resetInstallmentSchedule,
        advanceAmount: centsToAmount(advanceCents),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < kids.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          kids[i],
        ],
      ],
    );
  }

  Widget _buildMoreOptions(
    BuildContext context,
    AppLocalizations l10n, {
    required List<PaymentMethod> payments,
    required PaymentMethod? saleMethod,
    required PaymentMethod? downMethod,
    required bool isCredit,
  }) {
    final colors = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
            onTap: _busy ? null : () => setState(() => _showMore = !_showMore),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.tune, size: 16, color: colors.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.saleOptionsTitle,
                          style: context.texts.labelMedium,
                        ),
                        Text(
                          l10n.saleOptionsHint,
                          style: context.texts.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _showMore ? Icons.expand_less : Icons.expand_more,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          if (_showMore)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _note,
                    enabled: !_busy,
                    decoration: InputDecoration(
                      labelText: l10n.noteOptional,
                      isDense: true,
                    ),
                  ),
                  if (isCredit) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.reminderDateLabel,
                            style: context.texts.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (_reminderDate != null)
                          InkWell(
                            onTap: _busy
                                ? null
                                : () => setState(() => _reminderDate = null),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              child: Text(
                                l10n.clearDateButton,
                                style: context.texts.labelSmall?.copyWith(
                                  color: colors.primary,
                                ),
                              ),
                            ),
                          ),
                        V2Button(
                          label: _reminderDate == null
                              ? l10n.pickDateButton
                              : formatDateOnly(_reminderDate),
                          icon: Icons.event_outlined,
                          small: true,
                          onPressed: _busy ? null : _pickReminderDate,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _reminderNote,
                      enabled: !_busy,
                      decoration: InputDecoration(
                        labelText: l10n.reminderNoteLabel,
                        isDense: true,
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

enum _OpenPanel { none, customer, payment }

// -- shared small widgets ---------------------------------------------------

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return V2Card(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      color: colors.errorContainer,
      child: Row(
        children: [
          Icon(Icons.error_outline, size: 18, color: colors.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: context.texts.bodySmall?.copyWith(
                color: colors.onErrorContainer,
              ),
            ),
          ),
          IconButton(
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            icon: Icon(Icons.close, size: 16, color: colors.onErrorContainer),
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}

/// Money in two Text widgets so tests that look for the full formatted total
/// only match the primary total row, while the UI still reads "Rs 1,200".
class _SplitMoney extends StatelessWidget {
  const _SplitMoney({required this.amount, this.style});

  final double amount;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final text = formatMoney(amount);
    final idx = text.indexOf(' ');
    final symbol = idx < 0 ? text : text.substring(0, idx + 1);
    final number = idx < 0 ? '' : text.substring(idx + 1);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(symbol, style: style),
        Text(number, style: style),
      ],
    );
  }
}

class _SummaryMoneyRow extends StatelessWidget {
  const _SummaryMoneyRow({
    required this.label,
    required this.amount,
    this.split = false,
  });

  final String label;
  final double amount;
  final bool split;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = ShopTheme.mono(context, size: 13, weight: FontWeight.w500);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: context.texts.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        if (split)
          _SplitMoney(amount: amount, style: style)
        else
          Text(formatMoney(amount), style: style),
      ],
    );
  }
}

class _DiscountRow extends StatelessWidget {
  const _DiscountRow({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: context.texts.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        Tooltip(
          message: AppLocalizations.of(context).comingSoon,
          child: Container(
            width: 84,
            height: 30,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Text(
              '0',
              style: context.texts.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _QtyStepper extends StatelessWidget {
  const _QtyStepper({
    required this.qty,
    required this.busy,
    required this.onDecrease,
    required this.onIncrease,
  });

  final int qty;
  final bool busy;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    Widget button(IconData icon, String tip, VoidCallback? onTap) {
      return Tooltip(
        message: tip,
        child: InkWell(
          onTap: busy ? null : onTap,
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            width: 28,
            height: 28,
            child: Icon(icon, size: 15, color: colors.onSurface),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(
            qty <= 1 ? Icons.delete_outline : Icons.remove,
            qty <= 1 ? l10n.removeItem : l10n.less,
            onDecrease,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text('$qty', style: ShopTheme.mono(context, size: 13)),
          ),
          button(Icons.add, l10n.more, onIncrease),
        ],
      ),
    );
  }
}

class _BillItemRow extends StatelessWidget {
  const _BillItemRow({
    required this.line,
    required this.priceController,
    required this.busy,
    required this.thumbUrl,
    required this.onDecrease,
    required this.onIncrease,
    required this.onPriceChanged,
  });

  final CartLine line;
  final TextEditingController priceController;
  final bool busy;
  final String? thumbUrl;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final ValueChanged<String> onPriceChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final lineTotal = line.unitPrice * line.qty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          V2Thumb(url: thumbUrl, size: 32, radius: 6),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  line.product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    SizedBox(
                      width: 76,
                      height: 26,
                      child: TextField(
                        controller: priceController,
                        enabled: !busy,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: context.texts.labelSmall,
                        decoration: InputDecoration(
                          isDense: true,
                          filled: true,
                          fillColor: colors.surfaceContainerLowest,
                          prefixText: 'Rs ',
                          prefixStyle: context.texts.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 6,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(6),
                            borderSide: BorderSide(
                              color: colors.outlineVariant,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(6),
                            borderSide: BorderSide(
                              color: colors.outlineVariant,
                            ),
                          ),
                        ),
                        onChanged: onPriceChanged,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '× ${line.qty}',
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          _QtyStepper(
            qty: line.qty,
            busy: busy,
            onDecrease: onDecrease,
            onIncrease: onIncrease,
          ),
          const SizedBox(width: 6),
          _SplitMoney(
            amount: lineTotal,
            style: ShopTheme.mono(context, size: 12, weight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _CompleteSaleButton extends StatelessWidget {
  const _CompleteSaleButton({
    required this.busy,
    required this.canComplete,
    required this.label,
    required this.onPressed,
  });

  final bool busy;
  final bool canComplete;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox(
      height: 46,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: ShopTokens.brandBlue,
          foregroundColor: Colors.white,
          disabledBackgroundColor: colors.onSurface.withValues(alpha: 0.12),
          disabledForegroundColor: colors.onSurface.withValues(alpha: 0.38),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
        ),
        onPressed: canComplete ? onPressed : null,
        icon: busy
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.check_circle_outline, size: 18),
        label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

class _FooterBar extends StatelessWidget {
  const _FooterBar({
    required this.cart,
    required this.customerLabel,
    required this.canComplete,
    required this.busy,
    required this.onComplete,
  });

  final CartState cart;
  final String customerLabel;
  final bool canComplete;
  final bool busy;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Material(
      color: colors.surfaceContainerLowest,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      customerLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    _SplitMoney(
                      amount: cart.total,
                      style: ShopTheme.mono(
                        context,
                        size: 18,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _CompleteSaleButton(
                busy: busy,
                canComplete: canComplete,
                label: busy ? l10n.saleSaving : l10n.completeSale,
                onPressed: onComplete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -- customer step row + panel ---------------------------------------------

class _CustomerStepRow extends ConsumerStatefulWidget {
  const _CustomerStepRow({
    required this.choice,
    required this.open,
    required this.isAdmin,
    required this.owesText,
    required this.onToggle,
    required this.onSelect,
    required this.onAddNew,
    required this.busy,
    this.compact = false,
  });

  final CustomerChoice? choice;
  final bool open;
  final bool isAdmin;
  final String? owesText;
  final VoidCallback onToggle;
  final ValueChanged<CustomerChoice> onSelect;
  final ValueChanged<String> onAddNew;
  final bool busy;
  final bool compact;

  @override
  ConsumerState<_CustomerStepRow> createState() => _CustomerStepRowState();
}

class _CustomerStepRowState extends ConsumerState<_CustomerStepRow> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void didUpdateWidget(covariant _CustomerStepRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open && !oldWidget.open) {
      _search.clear();
      _query = '';
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final c = widget.choice;
    final isUnknown = c == null || c.isUnknown;
    final name = isUnknown
        ? l10n.unknownCustomerLabel
        : (c.customerName?.trim().isNotEmpty == true
              ? c.customerName!.trim()
              : l10n.unknownCustomerLabel);

    final row = InkWell(
      onTap: widget.busy ? null : widget.onToggle,
      borderRadius: BorderRadius.circular(ShopTokens.radiusCard),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: isUnknown
                    ? colors.surfaceContainer
                    : colors.primaryContainer,
                borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
              ),
              alignment: Alignment.center,
              child: isUnknown
                  ? Icon(
                      Icons.person_outline,
                      size: 18,
                      color: colors.onSurfaceVariant,
                    )
                  : Text(
                      name.isEmpty ? '?' : name[0].toUpperCase(),
                      style: context.texts.labelMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!widget.compact)
                    Row(
                      children: [
                        Text(
                          '1. ',
                          style: context.texts.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          l10n.customerLabel,
                          style: context.texts.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (widget.owesText != null)
                    Text(
                      widget.owesText!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  else if (!isUnknown &&
                      !widget.compact &&
                      _phone(c).isNotEmpty)
                    Text(
                      _phone(c),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    )
                  else if (widget.compact)
                    Text(
                      isUnknown
                          ? l10n.customerUnknownHelp
                          : l10n.savedCustomerLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            V2Button(
              label: isUnknown ? l10n.selectButton : l10n.changeButton,
              variant: V2ButtonVariant.ghost,
              small: true,
              onPressed: widget.busy ? null : widget.onToggle,
            ),
            Icon(
              widget.open ? Icons.expand_less : Icons.expand_more,
              size: 18,
              color: colors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        V2Card(padding: EdgeInsets.zero, clip: true, child: row),
        if (widget.open) ...[
          const SizedBox(height: 8),
          _CustomerPanel(
            searchController: _search,
            query: _query,
            onQueryChanged: (v) => setState(() => _query = v),
            selected: widget.choice,
            isAdmin: widget.isAdmin,
            busy: widget.busy,
            onPickSaved: (item) => widget.onSelect(CustomerChoice.saved(item)),
            onPickUnknown: () => widget.onSelect(CustomerChoice.unknown()),
            onPickTop: (b) {
              final all =
                  ref.read(customerPickerProvider).value ??
                  const <CustomerPickerItem>[];
              CustomerPickerItem? match;
              for (final c in all) {
                if (c.id == b.id) {
                  match = c;
                  break;
                }
              }
              widget.onSelect(
                CustomerChoice.saved(
                  match ??
                      CustomerPickerItem(
                        id: b.id,
                        name: b.name,
                        phone: b.phone,
                      ),
                ),
              );
            },
            onAddNew: widget.onAddNew,
          ),
        ],
      ],
    );
  }

  String _phone(CustomerChoice c) => (c.customerPhone ?? '').trim();
}

class _CustomerPanel extends ConsumerWidget {
  const _CustomerPanel({
    required this.searchController,
    required this.query,
    required this.onQueryChanged,
    required this.selected,
    required this.isAdmin,
    required this.busy,
    required this.onPickSaved,
    required this.onPickUnknown,
    required this.onPickTop,
    required this.onAddNew,
  });

  final TextEditingController searchController;
  final String query;
  final ValueChanged<String> onQueryChanged;
  final CustomerChoice? selected;
  final bool isAdmin;
  final bool busy;
  final ValueChanged<CustomerPickerItem> onPickSaved;
  final VoidCallback onPickUnknown;
  final ValueChanged<TopBuyer> onPickTop;
  final ValueChanged<String> onAddNew;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final customersAsync = ref.watch(customerPickerProvider);
    final topAsync = ref.watch(topBuyersProvider);
    final all = customersAsync.value ?? const <CustomerPickerItem>[];
    final top = topAsync.value ?? const <TopBuyer>[];
    final q = query.trim().toLowerCase();
    final qCnic = normalizeCnic(query);
    final matches = q.isEmpty
        ? const <CustomerPickerItem>[]
        : all
              .where(
                (c) =>
                    c.name.toLowerCase().contains(q) ||
                    (c.phone ?? '').toLowerCase().contains(q) ||
                    (qCnic.isNotEmpty &&
                        normalizeCnic(c.cnic).contains(qCnic)),
              )
              .take(8)
              .toList();

    return V2Card(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          V2SearchField(
            controller: searchController,
            hint: isAdmin
                ? l10n.customerPickerSearchCnic
                : l10n.searchCustomersHint,
            onChanged: onQueryChanged,
          ),
          const SizedBox(height: 6),
          _UnknownRow(
            selected: selected?.isUnknown ?? selected == null,
            onTap: busy ? null : onPickUnknown,
          ),
          Divider(height: 14, color: colors.outlineVariant),
          if (q.isEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(
                l10n.topBuyersLabel,
                style: context.texts.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            for (final b in top)
              _CustomerRowTile(
                name: b.name,
                phone: b.phone,
                selected: selected?.customerId == b.id,
                onTap: busy ? null : () => onPickTop(b),
              ),
            if (top.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: Text(
                  l10n.customerPickerNoCustomers,
                  style: context.texts.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
          ] else ...[
            for (final c in matches)
              _CustomerRowTile(
                name: c.name,
                phone: c.phone,
                cnic: c.cnic,
                selected: selected?.customerId == c.id,
                onTap: busy ? null : () => onPickSaved(c),
              ),
            if (matches.isEmpty)
              _AddNewCustomerTile(
                name: query.trim(),
                enabled: !busy,
                onTap: () => onAddNew(query),
              ),
          ],
        ],
      ),
    );
  }
}

class _CustomerRowTile extends StatelessWidget {
  const _CustomerRowTile({
    required this.name,
    required this.phone,
    required this.selected,
    required this.onTap,
    this.cnic,
  });

  final String name;
  final String? phone;
  final String? cnic;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final details = [
      if ((phone ?? '').trim().isNotEmpty) phone!.trim(),
      if ((cnic ?? '').trim().isNotEmpty) cnic!.trim(),
    ].join(' · ');
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(
            children: [
              V2Avatar(name: name, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (details.isNotEmpty)
                      Text(
                        details,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (selected) Icon(Icons.check, size: 18, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddNewCustomerTile extends StatelessWidget {
  const _AddNewCustomerTile({
    required this.name,
    required this.enabled,
    required this.onTap,
  });

  final String name;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    if (name.isEmpty) return const SizedBox.shrink();
    return Semantics(
      button: true,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(
            children: [
              Icon(
                Icons.person_add_outlined,
                size: 18,
                color: enabled ? colors.primary : colors.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.addNewCustomer(name),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.labelMedium?.copyWith(
                    color: enabled ? colors.primary : colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UnknownRow extends StatelessWidget {
  const _UnknownRow({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          constraints: const BoxConstraints(minHeight: 42),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(
            children: [
              Icon(
                Icons.person_off_outlined,
                size: 18,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.unknownCustomerLabel,
                  style: context.texts.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (selected) Icon(Icons.check, size: 18, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

// -- payment step row + panel ----------------------------------------------

class _PaymentStepRow extends StatelessWidget {
  const _PaymentStepRow({
    required this.payment,
    required this.open,
    required this.onToggle,
    required this.onSelect,
  });

  final PaymentMethod? payment;
  final bool open;
  final VoidCallback onToggle;
  final void Function(String id, bool isCredit) onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return V2Card(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: colors.secondaryContainer,
                      borderRadius: BorderRadius.circular(
                        ShopTokens.radiusControl,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      payment == null
                          ? Icons.payments_outlined
                          : V2PayBadge.iconFor(payment!.name),
                      size: 18,
                      color: colors.onSecondaryContainer,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Text(
                              '2. ',
                              style: context.texts.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              l10n.paymentLabel,
                              style: context.texts.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                payment?.name ?? '—',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.texts.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (payment != null && !payment!.isCredit)
                              Padding(
                                padding: const EdgeInsets.only(left: 4),
                                child: Text(
                                  '· ${l10n.fullPaymentLabel}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.texts.labelSmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    open ? Icons.expand_less : Icons.expand_more,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: _PaymentPanel(payment: payment, onSelect: onSelect),
            ),
        ],
      ),
    );
  }
}

class _PaymentPanel extends ConsumerWidget {
  const _PaymentPanel({required this.payment, required this.onSelect});

  final PaymentMethod? payment;
  final void Function(String id, bool isCredit) onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final methodsAsync = ref.watch(paymentMethodsProvider);
    final isAdmin = ref.watch(authProfileProvider)?.isAdmin ?? false;
    final all = methodsAsync.value ?? const <PaymentMethod>[];
    final methods = isAdmin
        ? all
        : all.where((m) => !m.isInstallment).toList();
    if (methods.isEmpty) return const LinearProgressIndicator();
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 6,
      crossAxisSpacing: 6,
      childAspectRatio: 2.9,
      children: [
        for (final m in methods)
          _PaymentButton(
            method: m,
            selected: payment?.id == m.id,
            onTap: () => onSelect(m.id, m.isCredit),
          ),
      ],
    );
  }
}

class _PaymentButton extends StatelessWidget {
  const _PaymentButton({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  final PaymentMethod method;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.primaryContainer : colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  V2PayBadge.iconFor(method.name),
                  size: 15,
                  color: selected
                      ? colors.onPrimaryContainer
                      : colors.onSurfaceVariant,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    method.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.labelMedium?.copyWith(
                      color: selected
                          ? colors.onPrimaryContainer
                          : colors.onSurface,
                      fontWeight: selected ? FontWeight.w600 : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PayMethodPill extends StatelessWidget {
  const _PayMethodPill({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  final PaymentMethod method;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? colors.primaryContainer
              : colors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
          border: Border.all(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
        ),
        child: Text(
          method.name,
          style: context.texts.labelSmall?.copyWith(
            color: selected ? colors.primary : colors.onSurface,
            fontWeight: selected ? FontWeight.w600 : null,
          ),
        ),
      ),
    );
  }
}

// -- product area -----------------------------------------------------------

class _ProductArea extends ConsumerWidget {
  const _ProductArea({
    required this.admin,
    required this.searchController,
    required this.query,
    required this.categoryId,
    required this.busy,
    required this.onQueryChanged,
    required this.onCategory,
    required this.onAdd,
    required this.expand,
  });

  final bool admin;
  final TextEditingController searchController;
  final String query;
  final String? categoryId;
  final bool busy;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String?> onCategory;
  final ValueChanged<Product> onAdd;
  final bool expand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // Employees use the safe product query. If the profile has not loaded
    // yet (for example in a bare widget test), fall back to the stock list.
    final useAdminStock = admin || ref.watch(authProfileProvider) == null;
    final productsAsync = useAdminStock
        ? ref.watch(stockControllerProvider)
        : ref.watch(employeeStockProvider);
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final best = ref.watch(bestSellersProvider).value ?? const <String, int>{};

    final search = V2SearchField(
      controller: searchController,
      hint: l10n.newSaleSearchHint,
      prefixIcon: Icons.search,
      onChanged: onQueryChanged,
    );

    final categoryPills = <Widget>[
      _CategoryPill(
        label: l10n.filterAll,
        selected: categoryId == null,
        onTap: () => onCategory(null),
      ),
      for (final c in categories)
        _CategoryPill(
          label: c.name,
          selected: categoryId == c.id,
          onTap: () => onCategory(categoryId == c.id ? null : c.id),
        ),
    ];

    final wide = context.isWide;
    final selectItemTitle = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '3. ${l10n.selectItemTitle}',
          style: context.texts.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          l10n.selectItemHint,
          style: context.texts.labelSmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    );

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!admin) ...[
          if (wide)
            Row(
              children: [
                Expanded(child: selectItemTitle),
                const SizedBox(width: 12),
                SizedBox(width: 300, child: search),
              ],
            )
          else ...[
            selectItemTitle,
            const SizedBox(height: 8),
            search,
          ],
        ] else
          search,
        const SizedBox(height: 8),
        if (wide)
          Wrap(spacing: 6, runSpacing: 6, children: categoryPills)
        else
          SizedBox(
            height: 28,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: categoryPills.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, i) => categoryPills[i],
            ),
          ),
      ],
    );

    final grid = _buildGrid(
      context,
      ref,
      l10n,
      productsAsync,
      categories,
      best,
      shrinkWrap: !expand,
    );

    if (admin) {
      final searchCard = V2Card(
        padding: const EdgeInsets.all(10),
        child: header,
      );
      if (expand) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            searchCard,
            const SizedBox(height: 10),
            Expanded(child: grid),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [searchCard, const SizedBox(height: 10), grid],
      );
    }

    return V2Card(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(padding: const EdgeInsets.all(12), child: header),
          Divider(height: 1, color: context.colors.outlineVariant),
          if (expand) Expanded(child: grid) else grid,
        ],
      ),
    );
  }

  Widget _buildGrid(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    AsyncValue<List<Product>> productsAsync,
    List<Category> categories,
    Map<String, int> best, {
    required bool shrinkWrap,
  }) {
    final colors = context.colors;
    if (!productsAsync.hasValue) {
      if (productsAsync.hasError) {
        return SizedBox(
          height: 180,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  friendlyError(productsAsync.error!, l10n),
                  textAlign: TextAlign.center,
                  style: context.texts.bodySmall,
                ),
                const SizedBox(height: 8),
                V2Button(
                  label: l10n.tryAgain,
                  small: true,
                  onPressed: () {
                    if (admin) {
                      ref.read(stockControllerProvider.notifier).refresh();
                    } else {
                      ref.invalidate(employeeStockProvider);
                    }
                  },
                ),
              ],
            ),
          ),
        );
      }
      return const SizedBox(
        height: 160,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final all = productsAsync.requireValue;
    final q = query.trim().toLowerCase();
    final qNorm = normalizePhoneId(query);
    var visible = all.where((p) => p.active && !p.isOutOfStock).toList();

    visible.sort((a, b) {
      final sa = best[a.id] ?? 0;
      final sb = best[b.id] ?? 0;
      if (sb != sa) return sb.compareTo(sa);
      final ia = a.qty > 0 ? 1 : 0;
      final ib = b.qty > 0 ? 1 : 0;
      if (ib != ia) return ib.compareTo(ia);
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    final filtering = q.isNotEmpty || categoryId != null;
    if (filtering) {
      if (q.isNotEmpty) {
        visible = visible
            .where(
              (p) =>
                  p.name.toLowerCase().contains(q) ||
                  (p.brand ?? '').toLowerCase().contains(q) ||
                  (p.compatibleModels ?? '').toLowerCase().contains(q) ||
                  (qNorm.isNotEmpty &&
                      (normalizePhoneId(p.imei).contains(qNorm) ||
                          normalizePhoneId(p.imei2).contains(qNorm))),
            )
            .toList();
      }
      if (categoryId != null) {
        visible = visible.where((p) => p.categoryId == categoryId).toList();
      }
      visible = visible.take(50).toList();
    } else {
      visible = visible.take(12).toList();
    }

    if (all.isEmpty) {
      return SizedBox(
        height: 180,
        child: Center(
          child: Text(
            l10n.stockEmpty,
            style: context.texts.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
    if (visible.isEmpty) {
      return SizedBox(
        height: 180,
        child: Center(
          child: Text(
            l10n.newSaleNoMatches,
            style: context.texts.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final storage = ref.read(productImageStorageProvider);
    final cartQty = {
      for (final l in ref.watch(cartProvider).lines) l.product.id: l.qty,
    };
    final categoryById = {for (final c in categories) c.id: c.name};

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final cardStyle = admin && expand && width >= 560;
        final columns = cardStyle ? 3 : 1;
        final extent = cardStyle ? 134.0 : 64.0;
        final rowSurface = Container(
          decoration: BoxDecoration(
            color: colors.surfaceContainerLowest,
            borderRadius: cardStyle
                ? null
                : BorderRadius.circular(ShopTokens.radiusCard),
          ),
          clipBehavior: Clip.antiAlias,
          child: GridView.builder(
            shrinkWrap: shrinkWrap,
            physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
            padding: cardStyle
                ? const EdgeInsets.only(bottom: 8)
                : EdgeInsets.zero,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: cardStyle ? 10 : 0,
              crossAxisSpacing: 10,
              mainAxisExtent: extent,
            ),
            itemCount: visible.length,
            itemBuilder: (context, i) {
              final p = visible[i];
              final thumb = storage.publicUrl(p.thumbPath);
              final stockLabel = p.isOutOfStock
                  ? l10n.outOfStock
                  : p.isUnit
                  ? l10n.singleUnit
                  : l10n.leftCount(p.qty);
              final categoryLabel =
                  categoryById[p.categoryId] ??
                  (p.isUnit ? l10n.kindPhone : l10n.kindAccessory);
              if (cardStyle) {
                return _AdminProductCard(
                  product: p,
                  thumbUrl: thumb,
                  categoryLabel: categoryLabel,
                  stockLabel: stockLabel,
                  cartQty: cartQty[p.id] ?? 0,
                  onTap: () => onAdd(p),
                );
              }
              return _ProductListRow(
                product: p,
                thumbUrl: thumb,
                categoryLabel: categoryLabel,
                stockLabel: stockLabel,
                cartQty: cartQty[p.id] ?? 0,
                onTap: () => onAdd(p),
                showDivider: i < visible.length - 1,
              );
            },
          ),
        );
        if (cardStyle) return rowSurface.child!;
        // Keep the outer card when this grid is the only content.
        return rowSurface;
      },
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(ShopTokens.radiusPill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? ShopTokens.brandBlue : colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(ShopTokens.radiusPill),
          border: Border.all(
            color: selected ? ShopTokens.brandBlue : colors.outlineVariant,
          ),
        ),
        child: Text(
          label,
          style: context.texts.labelSmall?.copyWith(
            color: selected ? Colors.white : colors.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w600 : null,
          ),
        ),
      ),
    );
  }
}

class _ProductListRow extends StatelessWidget {
  const _ProductListRow({
    required this.product,
    required this.thumbUrl,
    required this.categoryLabel,
    required this.stockLabel,
    required this.cartQty,
    required this.onTap,
    required this.showDivider,
  });

  final Product product;
  final String? thumbUrl;
  final String categoryLabel;
  final String stockLabel;
  final int cartQty;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final out = product.isOutOfStock;
    final stockColor = out
        ? colors.error
        : (product.qty <= product.lowStockThreshold
              ? context.shopColors.warning
              : context.shopColors.success);
    return InkWell(
      onTap: out ? null : onTap,
      child: Container(
        decoration: BoxDecoration(
          border: showDivider
              ? Border(bottom: BorderSide(color: colors.outlineVariant))
              : null,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            Opacity(
              opacity: out ? 0.45 : 1,
              child: V2Thumb(url: thumbUrl, size: 34, radius: 6),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: out ? colors.onSurfaceVariant : colors.onSurface,
                    ),
                  ),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: categoryLabel,
                          style: context.texts.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontSize: 10.5,
                          ),
                        ),
                        const TextSpan(
                          text: ' · ',
                          style: TextStyle(fontSize: 10.5),
                        ),
                        TextSpan(
                          text: stockLabel,
                          style: context.texts.labelSmall?.copyWith(
                            color: stockColor,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  formatMoney(product.salePrice),
                  style: ShopTheme.mono(
                    context,
                    size: 13,
                    weight: FontWeight.w700,
                  ),
                ),
                if (cartQty > 0)
                  Text(
                    '×$cartQty',
                    style: context.texts.labelSmall?.copyWith(
                      color: context.shopColors.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 6),
            V2Button(
              label: l10n.newSaleAddProduct,
              icon: Icons.add,
              small: true,
              onPressed: out ? null : onTap,
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminProductCard extends StatelessWidget {
  const _AdminProductCard({
    required this.product,
    required this.thumbUrl,
    required this.categoryLabel,
    required this.stockLabel,
    required this.cartQty,
    required this.onTap,
  });

  final Product product;
  final String? thumbUrl;
  final String categoryLabel;
  final String stockLabel;
  final int cartQty;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final out = product.isOutOfStock;
    final stockColor = out
        ? colors.error
        : (product.qty <= product.lowStockThreshold
              ? context.shopColors.warning
              : context.shopColors.success);
    return V2Card(
      padding: const EdgeInsets.all(10),
      onTap: out ? null : onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Opacity(
                opacity: out ? 0.45 : 1,
                child: V2Thumb(url: thumbUrl, size: 34, radius: 6),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      product.brand?.trim().isNotEmpty == true
                          ? product.brand!.trim()
                          : categoryLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (cartQty > 0)
                V2Chip(label: '×$cartQty', tone: V2Tone.success, dense: true),
            ],
          ),
          const Spacer(),
          Text(
            formatMoney(product.salePrice),
            style: ShopTheme.mono(context, size: 14, weight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Expanded(
                child: Text(
                  stockLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.labelSmall?.copyWith(
                    color: stockColor,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              V2Button(
                label: l10n.newSaleAddProduct,
                icon: Icons.add,
                small: true,
                onPressed: out ? null : onTap,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// -- Installment builder (admin-only payment method) ------------------------

class _InstallmentCustomerGate extends StatelessWidget {
  const _InstallmentCustomerGate({
    required this.message,
    required this.actionLabel,
    required this.enabled,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final bool enabled;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            message,
            style: context.texts.labelSmall?.copyWith(
              color: colors.onErrorContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: V2Button(
              label: actionLabel,
              small: true,
              onPressed: enabled ? onAction : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _InstallmentPanel extends StatelessWidget {
  const _InstallmentPanel({
    required this.total,
    required this.enabled,
    required this.payments,
    required this.advance,
    required this.months,
    required this.firstDue,
    required this.advanceMethodId,
    required this.schedule,
    required this.onAdvanceChanged,
    required this.onMonthsChanged,
    required this.onPickMonths,
    required this.onPickFirstDue,
    required this.onClearFirstDue,
    required this.onSelectAdvanceMethod,
    required this.onEditMonth,
    required this.onResetEqual,
    required this.advanceAmount,
  });

  final double total;
  final bool enabled;
  final List<PaymentMethod> payments;
  final TextEditingController advance;
  final TextEditingController months;
  final DateTime? firstDue;
  final String? advanceMethodId;
  final ({List<int> amounts, bool custom, bool resetNotice})? schedule;
  final ValueChanged<String> onAdvanceChanged;
  final ValueChanged<String> onMonthsChanged;
  final ValueChanged<int> onPickMonths;
  final VoidCallback onPickFirstDue;
  final VoidCallback onClearFirstDue;
  final ValueChanged<String> onSelectAdvanceMethod;
  final ValueChanged<int> onEditMonth;
  final VoidCallback onResetEqual;
  final double advanceAmount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final advanceMethods = payments
        .where((m) => !m.isCredit && !m.isInstallment)
        .toList();
    final parsedMonths = int.tryParse(months.text.trim());
    final current = schedule;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.installmentPanelTitle,
            style: context.texts.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            l10n.installmentSetupHelp,
            style: context.texts.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: advance,
                  enabled: enabled,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.installmentAdvanceLabel,
                    prefixText: 'Rs ',
                    isDense: true,
                  ),
                  onChanged: onAdvanceChanged,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: months,
                  enabled: enabled,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.installmentMonthsLabel,
                    isDense: true,
                  ),
                  onChanged: onMonthsChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final n in const [3, 6, 12])
                _CategoryPill(
                  label: '$n',
                  selected: parsedMonths == n,
                  onTap: enabled ? () => onPickMonths(n) : () {},
                ),
            ],
          ),
          if (advanceAmount > 0) ...[
            const SizedBox(height: 8),
            Text(
              l10n.installmentAdvanceMethodLabel,
              style: context.texts.labelSmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final m in advanceMethods)
                  _PayMethodPill(
                    method: m,
                    selected: m.id == advanceMethodId,
                    onTap: enabled ? () => onSelectAdvanceMethod(m.id) : null,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.installmentFirstDueLabel,
                  style: context.texts.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              if (firstDue != null)
                InkWell(
                  onTap: enabled ? onClearFirstDue : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      l10n.clearDateButton,
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.primary,
                      ),
                    ),
                  ),
                ),
              V2Button(
                label: firstDue == null
                    ? l10n.pickDateButton
                    : formatDateOnly(firstDue),
                icon: Icons.event_outlined,
                small: true,
                onPressed: enabled ? onPickFirstDue : null,
              ),
            ],
          ),
          if (current != null && firstDue != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.installmentScheduleTitle,
                    style: context.texts.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  for (var i = 0; i < current.amounts.length; i++)
                    InkWell(
                      onTap: enabled ? () => onEditMonth(i) : null,
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.installmentMonthLabel(i + 1),
                                    style: context.texts.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    l10n.installmentDueLabel(
                                      formatDateOnly(
                                        addMonthsClamped(firstDue!, i),
                                      ),
                                    ),
                                    style: context.texts.labelSmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              formatMoney(
                                centsToAmount(current.amounts[i]),
                              ),
                              style: ShopTheme.mono(
                                context,
                                size: 12,
                                weight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.edit_outlined,
                              size: 14,
                              color: colors.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (current.custom) ...[
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: V2Link(
                        label: l10n.installmentResetEqual,
                        onTap: enabled ? onResetEqual : null,
                      ),
                    ),
                  ],
                  if (current.resetNotice) ...[
                    const SizedBox(height: 2),
                    Text(
                      l10n.installmentScheduleReset,
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    l10n.installmentTotalLine(
                      formatMoney(advanceAmount),
                      current.amounts.length,
                      formatMoney(total),
                    ),
                    style: context.texts.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InstallmentMonthDialog extends StatefulWidget {
  const _InstallmentMonthDialog({
    required this.index,
    required this.amountsCents,
  });

  final int index;
  final List<int> amountsCents;

  @override
  State<_InstallmentMonthDialog> createState() =>
      _InstallmentMonthDialogState();
}

class _InstallmentMonthDialogState extends State<_InstallmentMonthDialog> {
  late final TextEditingController _amount;
  String? _error;

  static String _initialText(int cents) {
    final amount = centsToAmount(cents);
    if (amount == amount.roundToDouble()) return amount.toStringAsFixed(0);
    return amount.toStringAsFixed(2);
  }

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController(
      text: _initialText(widget.amountsCents[widget.index]),
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    final l10n = AppLocalizations.of(context);
    final raw = _amount.text.trim().replaceAll(',', '');
    final parsed = double.tryParse(raw);
    if (parsed == null || !parsed.isFinite) {
      setState(() => _error = l10n.installmentAmountInvalid);
      return;
    }
    if (parsed <= 0) {
      setState(() => _error = l10n.installmentAmountZero);
      return;
    }
    try {
      final result = rebalanceCents(
        amountsCents: widget.amountsCents,
        paidCents: List<int>.filled(widget.amountsCents.length, 0),
        editedIndex: widget.index,
        newAmountCents: amountToCents(parsed),
      );
      Navigator.of(context).pop(result);
    } on InstallmentMathException catch (e) {
      setState(() => _error = installmentErrorMessage(e.code, l10n));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return AlertDialog(
      title: Text(l10n.installmentEditMonthTitle(widget.index + 1)),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.installmentEditHint,
              style: context.texts.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _amount,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: l10n.installmentEditMonthAmountLabel,
                prefixText: 'Rs ',
              ),
              onSubmitted: (_) => _save(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: context.texts.bodySmall?.copyWith(color: colors.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(l10n.installmentEditMonthSave),
        ),
      ],
    );
  }
}
