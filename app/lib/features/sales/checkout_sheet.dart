import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/ids.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/filter_pill.dart';
import '../../shared/widgets/price_text.dart';
import '../../shared/widgets/product_card.dart';
import '../../shared/widgets/product_image.dart';
import '../auth/auth_providers.dart';
import '../customers/customer_picker_dialog.dart';
import '../customers/customer_providers.dart';
import '../dashboard/dashboard_providers.dart';
import '../inventory/image_uploader.dart';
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

/// New Sale popup, redesigned for fast counter work on a phone.
///
/// Order (top to bottom): Customer row (collapsed) → Payment row (collapsed)
/// → product search + category chips → product grid → selected items list →
/// sticky footer with the item count, total and Complete sale button.
///
/// Mobile: full-screen bottom sheet. Desktop (>= 1000px): centered dialog
/// with products on the left and the sale details (rows + items) on the right.
Future<void> showNewSaleDialog(BuildContext context) {
  final isDesktop = MediaQuery.sizeOf(context).width >= 1000;
  if (isDesktop) {
    return showDialog<void>(
      context: context,
      useSafeArea: true,
      builder: (dialogContext) {
        return Dialog(
          insetPadding: const EdgeInsets.all(20),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000, maxHeight: 900),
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

/// One-screen New Sale popup for a used-phone and spare-parts shop.
///
/// Only the products area takes real screen space. The customer and payment
/// rows stay collapsed to a single slim line until tapped.
class NewSaleWizard extends ConsumerStatefulWidget {
  const NewSaleWizard({super.key, this.desktop = false});

  /// Wide-screen layout: products on the left, sale details on the right.
  final bool desktop;

  @override
  ConsumerState<NewSaleWizard> createState() => _NewSaleWizardState();
}

class _NewSaleWizardState extends ConsumerState<NewSaleWizard> {
  final _productSearch = TextEditingController();
  final Map<String, TextEditingController> _priceControllers = {};

  String _productQuery = '';
  String? _categoryId;

  /// Which panel is open: none, customer or payment. Only one at a time.
  _OpenPanel _panel = _OpenPanel.none;

  CustomerChoice? _customer;
  String? _paymentId;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _productSearch.dispose();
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

  bool get _creditBlocked {
    final payment = _selectedPayment(
      ref.read(paymentMethodsProvider).value ?? const [],
    );
    return payment?.isCredit == true && !(_customer?.isSaved ?? false);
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
    setState(() {
      _paymentId = id;
      _panel = _OpenPanel.none;
      _error = null;
      // A credit sale always needs a saved customer: open the customer
      // panel so the staff can pick one before completing.
      if (isCredit && !(_customer?.isSaved ?? false)) {
        _customer = null;
        _error = AppLocalizations.of(context).pickCustomerForCredit;
        _panel = _OpenPanel.customer;
      }
    });
  }

  Future<void> _createOrSelectTyped(String name) async {
    final l10n = AppLocalizations.of(context);
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final isAdmin = ref.read(authProfileProvider)?.isAdmin ?? false;
    final needSaved = _selectedPayment(
          ref.read(paymentMethodsProvider).value ?? const [],
        )?.isCredit ==
        true;

    if (needSaved) {
      // Credit always needs a saved customer; a typed name cannot satisfy it.
      setState(() => _error = l10n.pickCustomerForCredit);
      return;
    }

    if (isAdmin) {
      // Admin: create a real saved customer and select it.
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
          _error = friendlyError(e, l10n);
        });
        return;
      }
      setState(() => _busy = false);
      return;
    }

    // Employee on a cash sale: typed name only, not linked to a saved record.
    _selectCustomer(CustomerChoice.freeText(trimmed));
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
      setState(() => _error = l10n.pickCustomerForCredit);
      return;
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

    final customerId = savedCustomer?.customerId;
    final customerPhone = savedCustomer?.customerPhone;

    final clientRef = generateClientRef();
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await ref
          .read(salesRepositoryProvider)
          .recordSale(
            clientRef: clientRef,
            paymentMethodId: payment.id,
            items: items,
            customerId: customerId,
            customerName: customerName,
            customerPhone: customerPhone,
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
      _finishSale(total: cart.total, waiting: false);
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
        _finishSale(total: cart.total, waiting: true);
        return;
      }
      setState(() {
        _busy = false;
        _error = saleErrorMessage(e, l10n);
      });
    }
  }

  Future<void> _safeRefresh(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      // The sale is already saved; a list refresh failure must not show an error.
    }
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
    Navigator.of(context).maybePop();
    messenger?.showSnackBar(SnackBar(content: Text(message)));
  }

  // -- build --------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cart = ref.watch(cartProvider);
    final payments = ref.watch(paymentMethodsProvider).value ?? const [];
    final selectedPayment = _selectedPayment(payments);
    final isAdmin = ref.watch(authProfileProvider)?.isAdmin ?? false;

    final headerRows = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CustomerRow(
          choice: _customer,
          open: _panel == _OpenPanel.customer,
          isAdmin: isAdmin,
          owesText: _owesTextFor(_customer, l10n),
          onToggle: () => _togglePanel(_OpenPanel.customer),
          onSelect: _selectCustomer,
          onAddNew: (name) => _createOrSelectTyped(name),
          busy: _busy,
        ),
        const SizedBox(height: ShopTokens.sm),
        _PaymentRow(
          payment: selectedPayment,
          open: _panel == _OpenPanel.payment,
          onToggle: () => _togglePanel(_OpenPanel.payment),
          onSelect: _selectPayment,
        ),
      ],
    );

    final itemsList = _SelectedItemsList(
          cart: cart,
          priceControllerFor: _priceController,
          busy: _busy,
          storage: ref.read(productImageStorageProvider),
          onDecrease: (line) {
            if (line.qty <= 1) {
              ref.read(cartProvider.notifier).remove(line.product.id);
              _priceControllers.remove(line.product.id)?.dispose();
            } else {
              ref
                  .read(cartProvider.notifier)
                  .setQty(line.product.id, line.qty - 1);
            }
            setState(() {});
          },
          onIncrease: (line) {
            if (line.qty + 1 > line.product.qty) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    l10n.notEnoughStock(line.product.name, line.product.qty),
                  ),
                ),
              );
              return;
            }
            ref.read(cartProvider.notifier).setQty(
              line.product.id,
              line.qty + 1,
            );
            setState(() {});
          },
          onPriceChanged: (line, raw) {
            final cleaned = raw.trim().replaceAll(',', '');
            final n = double.tryParse(cleaned);
            if (n != null && n.isFinite && n >= 0) {
              ref
                  .read(cartProvider.notifier)
                  .setUnitPrice(line.product.id, n);
            }
          },
        );

    final productArea = _ProductArea(
      searchController: _productSearch,
      query: _productQuery,
      categoryId: _categoryId,
      busy: _busy,
      onQueryChanged: (v) => setState(() => _productQuery = v),
      onCategory: (id) => setState(() => _categoryId = id),
      onAdd: _addProduct,
      expand: widget.desktop,
    );

    final footer = _FooterBar(
      cart: cart,
      customerLabel: _customerFooter(l10n, cart),
      canComplete: !cart.isEmpty && !_creditBlocked && !_busy,
      busy: _busy,
      onComplete: _confirm,
    );

    // Back/escape closes an open panel first, then the popup.
    final errorBanner = _error == null
        ? null
        : _ErrorBanner(
            message: _error!,
            onDismiss: () => setState(() => _error = null),
          );

    final body = PopScope(
      canPop: _panel == _OpenPanel.none,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _panel != _OpenPanel.none) {
          setState(() => _panel = _OpenPanel.none);
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _WizardHeader(
            title: l10n.newSaleTitle,
            onClose: () => Navigator.of(context).pop(),
          ),
          const Divider(height: 1),
          if (widget.desktop)
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: productArea),
                  const VerticalDivider(width: 1),
                  SizedBox(
                    width: 400,
                    child: Padding(
                      padding: const EdgeInsets.all(ShopTokens.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (errorBanner != null) ...[
                            errorBanner,
                            const SizedBox(height: ShopTokens.sm),
                          ],
                          Expanded(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.stretch,
                                children: [
                                  headerRows,
                                  const Divider(
                                    height: ShopTokens.section,
                                  ),
                                  itemsList,
                                ],
                              ),
                            ),
                          ),
                          footer,
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (errorBanner != null) ...[
                      errorBanner,
                      const SizedBox(height: ShopTokens.sm),
                    ],
                    headerRows,
                    const SizedBox(height: ShopTokens.sm),
                    productArea,
                    const Divider(height: ShopTokens.section),
                    itemsList,
                  ],
                ),
              ),
            ),
          if (!widget.desktop) footer,
        ],
      ),
    );

    return body;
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
}

enum _OpenPanel { none, customer, payment }

// -- header --------------------------------------------------------------

class _WizardHeader extends StatelessWidget {
  const _WizardHeader({required this.title, required this.onClose});

  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: context.texts.titleLarge),
          ),
          IconButton(
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            icon: const Icon(Icons.close),
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

// -- customer row + panel --------------------------------------------------

/// Collapsed customer row (56px). Tapping it or "Select" opens the panel.
class _CustomerRow extends ConsumerStatefulWidget {
  const _CustomerRow({
    required this.choice,
    required this.open,
    required this.isAdmin,
    required this.owesText,
    required this.onToggle,
    required this.onSelect,
    required this.onAddNew,
    required this.busy,
  });

  final CustomerChoice? choice;
  final bool open;
  final bool isAdmin;
  final String? owesText;
  final VoidCallback onToggle;
  final ValueChanged<CustomerChoice> onSelect;
  final ValueChanged<String> onAddNew;
  final bool busy;

  @override
  ConsumerState<_CustomerRow> createState() => _CustomerRowState();
}

class _CustomerRowState extends ConsumerState<_CustomerRow> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void didUpdateWidget(covariant _CustomerRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Re-opening always starts on the top-buyers list, not a stale search.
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

    final Widget avatar;
    if (isUnknown) {
      avatar = CircleAvatar(
        radius: 18,
        backgroundColor: colors.surfaceContainerHigh,
        child: Icon(
          Icons.person_outline,
          size: 20,
          color: colors.onSurfaceVariant,
        ),
      );
    } else {
      final initial = name.isEmpty ? '?' : name[0].toUpperCase();
      avatar = CircleAvatar(
        radius: 18,
        backgroundColor: colors.primaryContainer,
        child: Text(
          initial,
          style: context.texts.titleMedium?.copyWith(
            color: colors.onPrimaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: widget.open,
          child: Material(
            color: colors.surfaceContainerLowest,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
              side: BorderSide(
                color: widget.open ? colors.primary : colors.outlineVariant,
              ),
            ),
            child: InkWell(
              onTap: widget.busy ? null : widget.onToggle,
              borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
              child: SizedBox(
                height: 56,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      avatar,
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.texts.titleSmall,
                            ),
                            if (!isUnknown) ...[
                              const SizedBox(height: 1),
                              Text(
                                _subtitle(l10n, c),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.texts.labelSmall?.copyWith(
                                  color: widget.owesText != null
                                      ? colors.error
                                      : colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (widget.owesText != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          widget.owesText!,
                          style: context.texts.labelMedium?.copyWith(
                            color: colors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(width: 8),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(72, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        onPressed: widget.busy ? null : widget.onToggle,
                        child: Text(
                          isUnknown ? l10n.selectButton : l10n.changeButton,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (widget.open) ...[
          const SizedBox(height: ShopTokens.sm),
          _CustomerPanel(
            searchController: _search,
            query: _query,
            onQueryChanged: (v) => setState(() => _query = v),
            selected: widget.choice,
            isAdmin: widget.isAdmin,
            busy: widget.busy,
            onPickSaved: (item) =>
                widget.onSelect(CustomerChoice.saved(item)),
            onPickUnknown: () => widget.onSelect(CustomerChoice.unknown()),
            onPickTop: (b) => widget.onSelect(
              CustomerChoice.saved(
                CustomerPickerItem(id: b.id, name: b.name, phone: b.phone),
              ),
            ),
            onAddNew: widget.onAddNew,
          ),
        ],
      ],
    );
  }

  String _subtitle(AppLocalizations l10n, CustomerChoice c) {
    if (c.isSaved) {
      final phone = (c.customerPhone ?? '').trim();
      return phone.isEmpty ? l10n.savedCustomerLabel : phone;
    }
    return l10n.customerTypedNameHelp;
  }
}

/// Inline expanding panel: search box, top buyers, Unknown row, matches.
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

    final matches = q.isEmpty
        ? const <CustomerPickerItem>[]
        : all
              .where(
                (c) =>
                    c.name.toLowerCase().contains(q) ||
                    (c.phone ?? '').toLowerCase().contains(q),
              )
              .take(8)
              .toList();

    return Material(
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: ShopTokens.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: ShopTokens.md),
              child: TextField(
                controller: searchController,
                enabled: !busy,
                textInputAction: TextInputAction.search,
                style: const TextStyle(fontSize: 16),
                decoration: InputDecoration(
                  hintText: l10n.searchCustomersHint,
                  prefixIcon: const Icon(Icons.search, size: 20),
                  isDense: true,
                ),
                onChanged: onQueryChanged,
              ),
            ),
            const SizedBox(height: ShopTokens.xs),
            // First row: Unknown customer (clears the selection).
            _UnknownRow(
              selected: selected?.isUnknown ?? selected == null,
              onTap: busy ? null : onPickUnknown,
            ),
            const Divider(height: ShopTokens.lg),
            if (q.isEmpty)
              _TopBuyersList(
                top: top,
                selected: selected,
                onPick: onPickTop,
              )
            else ...[
              for (final c in matches)
                _CustomerRowTile(
                  name: c.name,
                  phone: c.phone,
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
      ),
    );
  }
}

/// Vertical list of top repeat buyers (never a horizontal chip row).
class _TopBuyersList extends StatelessWidget {
  const _TopBuyersList({
    required this.top,
    required this.selected,
    required this.onPick,
  });

  final List<TopBuyer> top;
  final CustomerChoice? selected;
  final ValueChanged<TopBuyer> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: ShopTokens.md),
          child: Text(
            l10n.topBuyersLabel,
            style: context.texts.labelSmall?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 2),
        for (final b in top)
          _CustomerRowTile(
            name: b.name,
            phone: b.phone,
            selected: selected?.customerId == b.id,
            onTap: () => onPick(b),
          ),
        if (top.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: ShopTokens.md,
              vertical: 4,
            ),
            child: Text(
              l10n.customerPickerNoCustomers,
              style: context.texts.labelSmall?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

/// One vertical customer row (>= 48px tall).
class _CustomerRowTile extends StatelessWidget {
  const _CustomerRowTile({
    required this.name,
    required this.phone,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String? phone;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final initial = name.isEmpty ? '?' : name[0].toUpperCase();
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: ShopTokens.md),
          child: Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: colors.surfaceContainerHigh,
                child: Text(
                  initial,
                  style: context.texts.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleSmall,
                    ),
                    if ((phone ?? '').trim().isNotEmpty)
                      Text(
                        phone!.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (selected)
                Icon(Icons.check, size: 20, color: colors.primary),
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
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: ShopTokens.md),
          child: Row(
            children: [
              Icon(
                Icons.person_add_outlined,
                size: 20,
                color: enabled ? colors.primary : colors.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.addNewCustomer(name),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.titleSmall?.copyWith(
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
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: ShopTokens.md),
          child: Row(
            children: [
              Icon(
                Icons.person_off_outlined,
                size: 20,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.unknownCustomerLabel,
                  style: context.texts.titleSmall,
                ),
              ),
              if (selected)
                Icon(Icons.check, size: 20, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

// -- payment row + panel --------------------------------------------------

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: open,
          child: Material(
            color: colors.surfaceContainerLowest,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
              side: BorderSide(
                color: open ? colors.primary : colors.outlineVariant,
              ),
            ),
            child: InkWell(
              onTap: onToggle,
              borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
              child: SizedBox(
                height: 56,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      Icon(
                        Icons.payments_outlined,
                        size: 20,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l10n.paymentLabel,
                          style: context.texts.titleSmall,
                        ),
                      ),
                      Text(
                        payment?.name ?? '—',
                        style: context.texts.titleSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        open
                            ? Icons.keyboard_arrow_up
                            : Icons.keyboard_arrow_down,
                        size: 20,
                        color: colors.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (open) ...[
          const SizedBox(height: ShopTokens.sm),
          _PaymentPanel(payment: payment, onSelect: onSelect),
        ],
      ],
    );
  }
}

class _PaymentPanel extends ConsumerWidget {
  const _PaymentPanel({required this.payment, required this.onSelect});

  final PaymentMethod? payment;
  final void Function(String id, bool isCredit) onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final methodsAsync = ref.watch(paymentMethodsProvider);
    final methods = methodsAsync.value ?? const <PaymentMethod>[];

    return Material(
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(ShopTokens.md),
        child: methods.isEmpty
            ? const LinearProgressIndicator()
            : GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: ShopTokens.sm,
                crossAxisSpacing: ShopTokens.sm,
                childAspectRatio: 2.4,
                children: [
                  for (final m in methods)
                    _PaymentButton(
                      method: m,
                      selected: payment?.id == m.id,
                      onTap: () => onSelect(m.id, m.isCredit),
                    ),
                ],
              ),
      ),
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
        color: selected ? colors.primaryContainer : colors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                method.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: context.texts.titleSmall?.copyWith(
                  color: selected ? colors.primary : colors.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// -- products --------------------------------------------------------------

class _ProductArea extends ConsumerWidget {
  const _ProductArea({
    required this.searchController,
    required this.query,
    required this.categoryId,
    required this.busy,
    required this.onQueryChanged,
    required this.onCategory,
    required this.onAdd,
    this.expand = false,
  });

  final TextEditingController searchController;
  final String query;
  final String? categoryId;
  final bool busy;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String?> onCategory;
  final ValueChanged<Product> onAdd;

  /// When true (desktop left pane) the grid fills the available height and
  /// scrolls on its own. When false (inside the mobile page scroll) the grid
  /// sizes to its content and the page scrolls.
  final bool expand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final productsAsync = ref.watch(stockControllerProvider);
    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
    final best = ref.watch(bestSellersProvider).value ?? const <String, int>{};

    final searchField = TextField(
      controller: searchController,
      enabled: !busy,
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontSize: 16),
      decoration: InputDecoration(
        hintText: l10n.newSaleSearchHint,
        prefixIcon: const Icon(Icons.search),
        suffixIcon: query.isEmpty
            ? null
            : IconButton(
                tooltip: MaterialLocalizations.of(
                  context,
                ).deleteButtonTooltip,
                icon: const Icon(Icons.close),
                onPressed: () {
                  searchController.clear();
                  onQueryChanged('');
                },
              ),
      ),
      onChanged: onQueryChanged,
    );

    final pills = <Widget>[
      FilterPill(
        label: l10n.filterAll,
        selected: categoryId == null,
        onTap: () => onCategory(null),
      ),
      for (final c in categories)
        FilterPill(
          label: c.name,
          selected: categoryId == c.id,
          onTap: () => onCategory(categoryId == c.id ? null : c.id),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: searchField,
        ),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (var i = 0; i < pills.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                pills[i],
              ],
            ],
          ),
        ),
        const SizedBox(height: 4),
        if (expand)
          Expanded(
            child: _buildGrid(
              ref,
              l10n,
              productsAsync,
              categories,
              best,
              false,
            ),
          )
        else
          _buildGrid(ref, l10n, productsAsync, categories, best, true),
      ],
    );
  }

  Widget _buildGrid(
    WidgetRef ref,
    AppLocalizations l10n,
    AsyncValue<List<Product>> productsAsync,
    List<Category> categories,
    Map<String, int> best,
    bool shrinkWrap,
  ) {
    if (!productsAsync.hasValue) {
      if (productsAsync.hasError) {
        return SizedBox(
          height: 240,
          child: ErrorState(
            title: l10n.somethingWentWrong,
            message: friendlyError(productsAsync.error!, l10n),
            onRetry: () =>
                ref.read(stockControllerProvider.notifier).refresh(),
            retryLabel: l10n.tryAgain,
          ),
        );
      }
      return SizedBox(
        height: 240,
        child: Center(
          child: Semantics(
            label: l10n.loading,
            child: const CircularProgressIndicator(),
          ),
        ),
      );
    }

    final all = productsAsync.requireValue;
    final q = query.trim().toLowerCase();
    var visible = all.where((p) => p.active).toList();

    // Rank by units sold in the last 90 days, then in-stock, then name.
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
      // Searching or picking a category reaches the full catalogue so any
      // part can still be sold; the rendered rows are capped for speed.
      if (q.isNotEmpty) {
        visible = visible
            .where(
              (p) =>
                  p.name.toLowerCase().contains(q) ||
                  (p.brand ?? '').toLowerCase().contains(q) ||
                  (p.compatibleModels ?? '').toLowerCase().contains(q) ||
                  (p.imei ?? '').toLowerCase().contains(q),
            )
            .toList();
      }
      if (categoryId != null) {
        visible = visible.where((p) => p.categoryId == categoryId).toList();
      }
      visible = visible.take(50).toList();
    } else {
      // Default view: only the top 10 products — never the whole catalogue.
      visible = visible.take(10).toList();
    }

    if (all.isEmpty) {
      return SizedBox(
        height: 240,
        child: EmptyState(
          title: l10n.stockEmpty,
          icon: Icons.inventory_2_outlined,
        ),
      );
    }
    if (visible.isEmpty) {
      return SizedBox(
        height: 240,
        child: EmptyState(
          title: l10n.newSaleNoMatches,
          icon: Icons.search_off,
        ),
      );
    }

    final storage = ref.read(productImageStorageProvider);
    final cartQty = {
      for (final l in ref.watch(cartProvider).lines) l.product.id: l.qty,
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 700 ? 3 : 2;
        final tileWidth = (width - 24 - 10 * (columns - 1)) / columns;
        return GridView.builder(
          shrinkWrap: shrinkWrap,
          physics: shrinkWrap
              ? const NeverScrollableScrollPhysics()
              : null,
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            mainAxisExtent: productGridExtent(context, tileWidth),
          ),
          itemCount: visible.length,
          itemBuilder: (context, i) {
            final p = visible[i];
            return _SaleProductCard(
              product: p,
              thumbUrl: storage.publicUrl(p.thumbPath),
              stockLabel: p.isUnit ? l10n.singleUnit : l10n.leftCount(p.qty),
              cartQty: cartQty[p.id] ?? 0,
              onTap: () => onAdd(p),
            );
          },
        );
      },
    );
  }
}

/// Compact tap-to-add product card: thumb, name, price, stock, count badge.
class _SaleProductCard extends StatelessWidget {
  const _SaleProductCard({
    required this.product,
    required this.thumbUrl,
    required this.stockLabel,
    required this.cartQty,
    required this.onTap,
  });

  final Product product;
  final String? thumbUrl;
  final String stockLabel;
  final int cartQty;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final out = product.isOutOfStock;
    final selected = cartQty > 0;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ShopTokens.radiusCard),
        side: BorderSide(
          color: selected ? context.shopColors.success : colors.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: out ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: colors.surfaceContainer,
                          border: Border.all(color: colors.outlineVariant),
                          borderRadius: BorderRadius.circular(
                            ShopTokens.radiusControl,
                          ),
                        ),
                        child: Opacity(
                          opacity: out ? 0.45 : 1,
                          child: ProductImage(url: thumbUrl, iconSize: 28),
                        ),
                      ),
                      if (selected)
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: context.shopColors.success,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '×$cartQty',
                              style: context.texts.labelSmall?.copyWith(
                                color: context.shopColors.onSuccess,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.texts.titleSmall?.copyWith(
                  color: out ? colors.onSurfaceVariant : colors.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                formatMoney(product.salePrice),
                style: ShopTheme.mono(
                  context,
                  size: 13,
                  weight: FontWeight.w600,
                  color: out ? colors.onSurfaceVariant : colors.primary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                out ? AppLocalizations.of(context).outOfStock : stockLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.texts.labelSmall?.copyWith(
                  color: out ? colors.error : colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -- selected items --------------------------------------------------------

class _SelectedItemsList extends StatelessWidget {
  const _SelectedItemsList({
    required this.cart,
    required this.priceControllerFor,
    required this.busy,
    required this.storage,
    required this.onDecrease,
    required this.onIncrease,
    required this.onPriceChanged,
  });

  final CartState cart;
  final TextEditingController Function(CartLine) priceControllerFor;
  final bool busy;
  final ProductImageStorage storage;
  final ValueChanged<CartLine> onDecrease;
  final ValueChanged<CartLine> onIncrease;
  final void Function(CartLine, String) onPriceChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (cart.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: ShopTokens.md),
        child: Text(
          l10n.tapProductToAdd,
          textAlign: TextAlign.center,
          style: context.texts.bodyMedium?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final line in cart.lines)
          _SelectedItemRow(
            line: line,
            priceController: priceControllerFor(line),
            busy: busy,
            storage: storage,
            onDecrease: () => onDecrease(line),
            onIncrease: () => onIncrease(line),
            onPriceChanged: (raw) => onPriceChanged(line, raw),
          ),
      ],
    );
  }
}

class _SelectedItemRow extends StatelessWidget {
  const _SelectedItemRow({
    required this.line,
    required this.priceController,
    required this.busy,
    required this.storage,
    required this.onDecrease,
    required this.onIncrease,
    required this.onPriceChanged,
  });

  final CartLine line;
  final TextEditingController priceController;
  final bool busy;
  final ProductImageStorage storage;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final ValueChanged<String> onPriceChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ShopTokens.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colors.surfaceContainer,
                border: Border.all(color: colors.outlineVariant),
                borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
              ),
              child: ProductImage(
                url: storage.publicUrl(line.product.thumbPath),
                iconSize: 20,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line.product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.titleSmall,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _QtyStepper(
                      qty: line.qty,
                      busy: busy,
                      onDecrease: onDecrease,
                      onIncrease: onIncrease,
                    ),
                    const Spacer(),
                    SizedBox(
                      width: 104,
                      child: TextField(
                        controller: priceController,
                        enabled: !busy,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: const TextStyle(fontSize: 16),
                        decoration: InputDecoration(
                          labelText: AppLocalizations.of(context).priceLabel,
                          prefixText: 'Rs ',
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                        ),
                        onChanged: onPriceChanged,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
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
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            tooltip: qty <= 1
                ? AppLocalizations.of(context).removeItem
                : AppLocalizations.of(context).less,
            onPressed: busy ? null : onDecrease,
            icon: Icon(
              qty <= 1 ? Icons.delete_outline : Icons.remove,
              size: 18,
            ),
          ),
          Text('$qty', style: ShopTheme.mono(context, size: 15)),
          IconButton(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            tooltip: AppLocalizations.of(context).more,
            onPressed: busy ? null : onIncrease,
            icon: const Icon(Icons.add, size: 18),
          ),
        ],
      ),
    );
  }
}

// -- footer ---------------------------------------------------------------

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
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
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
                      style: context.texts.labelMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatMoney(cart.total),
                      style: ShopTheme.mono(
                        context,
                        size: 22,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: canComplete ? onComplete : null,
                  icon: busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_circle_outline, size: 20),
                  label: Text(
                    busy ? l10n.saleSaving : l10n.completeSale,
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

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.errorContainer,
      borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        child: Row(
          children: [
            Icon(Icons.error_outline, size: 20, color: colors.onErrorContainer),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: context.texts.bodyMedium?.copyWith(
                  color: colors.onErrorContainer,
                ),
              ),
            ),
            IconButton(
              tooltip: MaterialLocalizations.of(
                context,
              ).closeButtonTooltip,
              icon: const Icon(Icons.close, size: 18),
              onPressed: onDismiss,
            ),
          ],
        ),
      ),
    );
  }
}

class CheckoutSheet extends ConsumerStatefulWidget {
  const CheckoutSheet({
    super.key,
    this.embedded = false,
    this.onBack,
  });

  /// True when shown as the persistent cart side panel on wide screens.
  final bool embedded;

  /// When provided (wizard review step), the header shows a back button that
  /// calls this instead of a close button.
  final VoidCallback? onBack;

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
  final Map<String, TextEditingController> _priceControllers = {};

  CustomerChoice? _customer;
  String? _paymentId;
  String? _downPaymentMethodId;
  DateTime? _reminderDate;
  DateTime? _emiFirstDue;
  bool _emiEnabled = false;
  String? _error;
  bool _busy = false;
  _SavedSaleInfo? _saved;

  @override
  void dispose() {
    _note.dispose();
    _reminderNote.dispose();
    _downPayment.dispose();
    _emiMonths.dispose();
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
    _error = null;
    _disposePriceControllers();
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
            widget.embedded ? ShopTokens.md : ShopTokens.page,
            0,
            widget.embedded ? ShopTokens.sm : ShopTokens.md,
            ShopTokens.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  cartTitle,
                  style: context.texts.titleLarge,
                ),
              ),
              PriceText(cart.total, size: 17, weight: FontWeight.w700),
              if (widget.embedded && !cart.isEmpty)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () {
                          _clearCart();
                          setState(() {
                            _error = null;
                          });
                        },
                  child: Text(l10n.clearCart),
                )
              else if (widget.onBack != null)
                IconButton(
                  tooltip: l10n.newSaleBackToItems,
                  icon: const Icon(Icons.arrow_back),
                  onPressed: _busy ? null : widget.onBack,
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
