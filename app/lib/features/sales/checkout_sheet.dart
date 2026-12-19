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
import '../inventory/inventory_providers.dart';
import 'offline_sale_queue.dart';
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

class CheckoutSheet extends ConsumerStatefulWidget {
  const CheckoutSheet({super.key, this.embedded = false});

  /// True when shown as the persistent cart side panel on wide screens.
  final bool embedded;

  @override
  ConsumerState<CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends ConsumerState<CheckoutSheet> {
  final _customerName = TextEditingController();
  final _customerPhone = TextEditingController();
  final _note = TextEditingController();
  final Map<String, TextEditingController> _priceControllers = {};

  String? _paymentId;
  String? _error;
  bool _busy = false;
  bool _saved = false;
  bool _savedWaiting = false;

  @override
  void dispose() {
    _customerName.dispose();
    _customerPhone.dispose();
    _note.dispose();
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

  Future<void> _safeRefresh(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      // The sale is already saved; a list refresh failure must not show an error.
    }
  }

  Future<void> _confirm() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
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

    final customerName = _customerName.text.trim();
    final customerPhone = _customerPhone.text.trim();
    if (payment.isCredit &&
        (customerName.isEmpty || customerPhone.isEmpty)) {
      setState(() => _error = l10n.udhaarNeedsCustomer);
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
      if (price == null) {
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
            customerName: customerName.isEmpty ? null : customerName,
            customerPhone: customerPhone.isEmpty ? null : customerPhone,
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          );

      ref.read(cartProvider.notifier).clear();
      await Future.wait([
        _safeRefresh(
          () => ref.read(stockControllerProvider.notifier).refresh(),
        ),
        _safeRefresh(
          () => ref.read(mySalesControllerProvider.notifier).refresh(),
        ),
      ]);

      if (!mounted) return;
      setState(() {
        _busy = false;
        _saved = true;
        _savedWaiting = false;
      });
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;
      if (widget.embedded) {
        setState(() => _saved = false);
      } else {
        Navigator.of(context).pop();
      }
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
                  onCredit: payment.isCredit,
                  customerName: customerName.isEmpty ? null : customerName,
                  customerPhone: customerPhone.isEmpty ? null : customerPhone,
                  note: _note.text.trim().isEmpty ? null : _note.text.trim(),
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
        ref.read(cartProvider.notifier).clear();
        await _safeRefresh(
          () => ref.read(mySalesControllerProvider.notifier).refresh(),
        );
        if (!mounted) return;
        _customerName.clear();
        _customerPhone.clear();
        _note.clear();
        setState(() {
          _busy = false;
          _saved = true;
          _savedWaiting = true;
          _error = null;
        });
        await Future<void>.delayed(const Duration(milliseconds: 1100));
        if (!mounted) return;
        if (widget.embedded) {
          setState(() {
            _saved = false;
            _savedWaiting = false;
          });
        } else {
          Navigator.of(context).pop();
        }
        return;
      }
      setState(() {
        _busy = false;
        _error = saleErrorMessage(e, l10n);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    if (_saved) {
      return Padding(
        padding: const EdgeInsets.all(ShopTokens.section),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_rounded,
              size: 72,
              color: context.shopColors.success,
            ),
            const SizedBox(height: ShopTokens.md),
            Text(
              l10n.saleSaved,
              textAlign: TextAlign.center,
              style: context.texts.headlineMedium,
            ),
            if (_savedWaiting) ...[
              const SizedBox(height: ShopTokens.sm),
              Text(
                l10n.saleWaitingInternet,
                textAlign: TextAlign.center,
                style: context.texts.bodyMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      );
    }

    final cart = ref.watch(cartProvider);
    final paymentsAsync = ref.watch(paymentMethodsProvider);
    final payments = paymentsAsync.value ?? const <PaymentMethod>[];
    final selectedPayment = _selectedPayment(payments);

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
              Expanded(child: Text(cartTitle, style: context.texts.titleLarge)),
              if (widget.embedded && !cart.isEmpty)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () {
                          ref.read(cartProvider.notifier).clear();
                          setState(() => _error = null);
                        },
                  child: Text(l10n.clearCart),
                )
              else ...[
                PriceText(cart.total, size: 17, weight: FontWeight.w700),
                if (!widget.embedded)
                  IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    icon: const Icon(Icons.close),
                    onPressed: _busy ? null : () => Navigator.of(context).pop(),
                  ),
              ],
            ],
          ),
        ),
        const Divider(),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              ShopTokens.page,
              ShopTokens.md,
              ShopTokens.page,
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
                        if (n != null && n >= 0) {
                          ref
                              .read(cartProvider.notifier)
                              .setUnitPrice(line.product.id, n);
                        }
                      },
                    ),
                const Divider(height: ShopTokens.section),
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
                              : () => setState(() => _paymentId = m.id),
                        ),
                    ],
                  ),
                if (selectedPayment?.isCredit == true) ...[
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
                const SizedBox(height: ShopTokens.lg),
                TextField(
                  controller: _customerName,
                  enabled: !_busy,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: selectedPayment?.isCredit == true
                        ? '${l10n.customerNameRequiredLabel} *'
                        : l10n.customerNameLabel,
                  ),
                ),
                const SizedBox(height: ShopTokens.md),
                TextField(
                  controller: _customerPhone,
                  enabled: !_busy,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: selectedPayment?.isCredit == true
                        ? '${l10n.customerPhoneRequiredLabel} *'
                        : l10n.customerPhoneLabel,
                  ),
                ),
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
