import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/offline_actions.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/filter_pill.dart';
import '../../shared/widgets/product_image.dart';
import '../../shared/widgets/v2_ui.dart';
import '../customers/customer_picker_dialog.dart';
import '../inventory/image_uploader.dart';
import '../inventory/inventory_providers.dart';
import 'phone_fields.dart';

/// Admin Buy phone: buy a phone from a customer (existing or new seller).
/// Entering an IMEI checks `lookup_phone_by_imei`: in-stock phones block the
/// save; previously sold phones reuse the same row/history.
class BuyPhoneScreen extends ConsumerStatefulWidget {
  const BuyPhoneScreen({super.key});

  @override
  ConsumerState<BuyPhoneScreen> createState() => _BuyPhoneScreenState();
}

class _BuyPhoneScreenState extends ConsumerState<BuyPhoneScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _imei1 = TextEditingController();
  final _imei2 = TextEditingController();
  final _cost = TextEditingController();
  final _price = TextEditingController();
  final _brand = TextEditingController();
  final _shelf = TextEditingController();
  final _notes = TextEditingController();
  final _sellerName = TextEditingController();
  final _sellerMobile = TextEditingController();
  final _sellerCnic = TextEditingController();
  final _imei1Focus = FocusNode();
  final _imei2Focus = FocusNode();

  bool _existingSeller = false;
  String? _sellerCustomerId;
  String? _sellerCustomerName;
  String _condition = 'used';
  Uint8List? _pickedBytes;
  bool _busy = false;
  bool _lookupBusy = false;
  bool _lookupDone = false;
  String? _lookupKey;
  Map<String, dynamic>? _existing;
  bool _lockImei1 = false;
  bool _lockImei2 = false;

  @override
  void initState() {
    super.initState();
    _imei1Focus.addListener(_onImeiFocus);
    _imei2Focus.addListener(_onImeiFocus);
  }

  @override
  void dispose() {
    _imei1Focus.removeListener(_onImeiFocus);
    _imei2Focus.removeListener(_onImeiFocus);
    _imei1Focus.dispose();
    _imei2Focus.dispose();
    _name.dispose();
    _imei1.dispose();
    _imei2.dispose();
    _cost.dispose();
    _price.dispose();
    _brand.dispose();
    _shelf.dispose();
    _notes.dispose();
    _sellerName.dispose();
    _sellerMobile.dispose();
    _sellerCnic.dispose();
    super.dispose();
  }

  void _onImeiFocus() {
    if (_imei1Focus.hasFocus || _imei2Focus.hasFocus) return;
    _checkImeiLookup();
  }

  void _onImeiChanged() {
    _lookupDone = false;
    if (_existing == null) {
      // Nothing to reset until the next lookup.
      return;
    }
  }

  String _lookupValue() {
    final a = normalizePhoneId(_imei1.text);
    if (a.isNotEmpty) return a;
    return normalizePhoneId(_imei2.text);
  }

  Future<void> _checkImeiLookup() async {
    if (_busy || _lookupBusy) return;
    final value = _lookupValue();
    if (value.isEmpty) {
      if (_existing != null || _lookupDone) {
        setState(() {
          _existing = null;
          _lookupDone = false;
          _lookupKey = null;
          _lockImei1 = false;
          _lockImei2 = false;
        });
      }
      return;
    }
    final key =
        '$value|${normalizePhoneId(_imei2.text)}|${normalizePhoneId(_imei1.text)}';
    if (_lookupDone && _lookupKey == key) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _lookupBusy = true);
    Map<String, dynamic>? found;
    try {
      found = await ref.read(stockRepositoryProvider).lookupPhoneByImei(value);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _lookupBusy = false;
        _lookupDone = true;
        _lookupKey = key;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.phoneLookupError)));
      return;
    }
    if (!mounted) return;
    final previousId = _existing?['id'] as String?;
    final changedRecord =
        found != null && previousId != (found['id'] as String?);
    setState(() {
      _lookupBusy = false;
      _lookupDone = true;
      _lookupKey = key;
      _existing = found;
      if (found != null) {
        final qty = (found['qty'] as num?)?.toInt() ?? 0;
        if (qty <= 0) {
          final ex1 = normalizePhoneId(found['imei'] as String?);
          final ex2 = normalizePhoneId(found['imei2'] as String?);
          if (changedRecord) {
            // Previously sold: reuse record and prefill the phone details.
            _name.text = (found['name'] as String?) ?? _name.text;
            _price.text = _numText((found['sale_price'] as num?) ?? 0);
            _condition = ((found['condition'] as String?) ?? 'used').isEmpty
                ? 'used'
                : (found['condition'] as String);
            _brand.text = (found['brand'] as String?) ?? '';
            _shelf.text = (found['shelf_location'] as String?) ?? '';
            _notes.text = (found['notes'] as String?) ?? '';
          }
          // Known identity stays locked; only a missing IMEI 2 may be filled.
          _imei1.text = ex1;
          _lockImei1 = true;
          if (ex2.isNotEmpty) {
            _imei2.text = ex2;
            _lockImei2 = true;
          } else {
            if (normalizePhoneId(_imei2.text) == ex1) _imei2.clear();
            _lockImei2 = false;
          }
        } else {
          _lockImei1 = true;
          _lockImei2 = true;
        }
      } else {
        _lockImei1 = false;
        _lockImei2 = false;
      }
    });
  }

  String _numText(num value) {
    if (value is int) return '$value';
    final d = value.toDouble();
    if (d == d.roundToDouble()) return d.toStringAsFixed(0);
    return d.toString();
  }

  Future<void> _pickSeller() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final choice = await showCustomerPickerDialog(
      context,
      title: l10n.buySellerPick,
      searchHint: l10n.customerPickerSearchCnic,
      allowFreeText: false,
      allowUnknown: false,
      allowAdd: true,
      requireSaved: true,
    );
    if (choice == null || !mounted) return;
    if (choice.isSaved) {
      setState(() {
        _sellerCustomerId = choice.customerId;
        _sellerCustomerName = choice.customerName;
      });
    }
  }

  Future<void> _pickPhoto() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    try {
      Uint8List? bytes;
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final camera = await showModalBottomSheet<bool>(
          context: context,
          showDragHandle: true,
          builder: (sheetContext) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: ShopTokens.sm),
                  child: Text(
                    l10n.choosePhotoTitle,
                    style: context.texts.titleLarge,
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: Text(l10n.photoFromCamera),
                  onTap: () => Navigator.pop(sheetContext, true),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: Text(l10n.photoFromGallery),
                  onTap: () => Navigator.pop(sheetContext, false),
                ),
                const SizedBox(height: ShopTokens.sm),
              ],
            ),
          ),
        );
        if (camera == null) return;
        bytes = await pickProductPhoto(camera: camera);
      } else {
        bytes = await pickProductPhoto(camera: false);
      }
      if (bytes != null && mounted) {
        setState(() => _pickedBytes = bytes);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.photoFailed)));
      }
    }
  }

  String? _usedPhonesCategoryId() {
    final categories = ref.read(categoriesProvider).value ?? const <Category>[];
    for (final c in categories) {
      if (c.name.trim().toLowerCase() == 'used phones') return c.id;
    }
    return null;
  }

  Future<void> _save() async {
    if (_busy) return;
    if (!requireOnline(context, ref)) return;
    final l10n = AppLocalizations.of(context);
    final formOk = _formKey.currentState?.validate() ?? false;
    if (!formOk) return;
    if (!_existingSeller &&
        _sellerMobile.text.trim().isEmpty &&
        _sellerCnic.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.buySellerContactRequired)));
      return;
    }
    if (_existingSeller && _sellerCustomerId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.buySellerPick)));
      return;
    }

    if (_existing != null) {
      final qty = (_existing!['qty'] as num?)?.toInt() ?? 0;
      if (qty > 0) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.phoneAlreadyInStock)));
        return;
      }
    }

    final cost = parseNumberInput(_cost.text.trim());
    final priceRaw = _price.text.trim();
    final price = priceRaw.isEmpty ? 0.0 : (parseNumberInput(priceRaw) ?? 0);
    final imei1 = normalizePhoneId(_imei1.text);
    final imei2 = normalizePhoneId(_imei2.text);

    final phone = <String, dynamic>{
      'name': _name.text.trim(),
      'condition': _condition,
      'sale_price': price,
      'low_stock_threshold': 2,
      'brand': _brand.text.trim(),
      'shelf_location': _shelf.text.trim(),
      'notes': _notes.text.trim(),
      if (_usedPhonesCategoryId() != null)
        'category_id': _usedPhonesCategoryId(),
    };

    final sellerMap = _existingSeller
        ? null
        : <String, dynamic>{
            'name': _sellerName.text.trim(),
            if (_sellerMobile.text.trim().isNotEmpty)
              'phone': _sellerMobile.text.trim(),
            if (_sellerCnic.text.trim().isNotEmpty)
              'cnic': _sellerCnic.text.trim(),
          };

    setState(() => _busy = true);
    try {
      final repo = ref.read(stockRepositoryProvider);
      final result = await repo.buyPhone(
        phone: phone,
        imei1: imei1,
        imei2: imei2,
        cost: cost ?? 0,
        sellerCustomerId: _existingSeller ? _sellerCustomerId : null,
        seller: sellerMap,
        note: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      );
      final productId = result['product_id'] as String?;
      if (productId == null) throw StateError('missing_product_id');

      final bytes = _pickedBytes;
      if (bytes != null) {
        try {
          final uploaded = await ref
              .read(productImageStorageProvider)
              .upload(productId, bytes);
          await repo.saveProduct(
            id: productId,
            fields: {
              'image_path': uploaded.imagePath,
              'thumb_path': uploaded.thumbPath,
            },
          );
        } catch (_) {
          // The phone was bought; a photo failure must not hide that.
        }
      }

      await ref.read(stockControllerProvider.notifier).refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.phoneBought)));
      context.go('/phones/$productId');
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(setupError(e, l10n))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isWide = context.isWide;

    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/phones');
      }
    }

    Widget fieldLabel(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: context.texts.labelMedium?.copyWith(
          color: colors.onSurfaceVariant,
        ),
      ),
    );

    final header = V2PageHeader(
      leading: Align(
        alignment: Alignment.centerLeft,
        child: V2Link(label: l10n.backLabel, onTap: goBack),
      ),
      title: l10n.buyPhoneTitle,
      subtitle: l10n.phonesSubtitle,
      actions: [
        V2Button(
          label: l10n.cancelButton,
          small: !isWide,
          onPressed: _busy ? null : goBack,
        ),
        V2Button(
          label: _busy ? l10n.saving : l10n.saveButton,
          icon: Icons.check,
          variant: V2ButtonVariant.primary,
          small: !isWide,
          onPressed: _busy ? null : _save,
        ),
      ],
    );

    final sellerCard = V2Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.buySellerSection, style: context.texts.titleMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterPill(
                label: l10n.buySellerExisting,
                selected: _existingSeller,
                compact: true,
                onTap: _busy
                    ? null
                    : () => setState(() => _existingSeller = true),
              ),
              FilterPill(
                label: l10n.buySellerNew,
                selected: !_existingSeller,
                compact: true,
                onTap: _busy
                    ? null
                    : () => setState(() => _existingSeller = false),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_existingSeller)
            Row(
              children: [
                Expanded(
                  child: Text(
                    _sellerCustomerName ?? l10n.buySellerPick,
                    style: context.texts.bodyMedium?.copyWith(
                      color: _sellerCustomerName == null
                          ? colors.onSurfaceVariant
                          : colors.onSurface,
                    ),
                  ),
                ),
                V2Link(
                  label: _sellerCustomerName == null
                      ? l10n.buySellerPick
                      : l10n.buySellerChange,
                  onTap: _busy ? null : _pickSeller,
                ),
              ],
            )
          else ...[
            TextFormField(
              controller: _sellerName,
              enabled: !_busy,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: '${l10n.buySellerNameLabel} *',
              ),
              validator: (v) {
                if (_existingSeller) return null;
                if (v == null || v.trim().isEmpty) {
                  return l10n.buySellerNameRequired;
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _sellerMobile,
                    enabled: !_busy,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l10n.buySellerMobileLabel,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _sellerCnic,
                    enabled: !_busy,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l10n.buySellerCnicLabel,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              l10n.buySellerContactRequired,
              style: context.texts.labelSmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );

    final existing = _existing;
    final existingQty = (existing?['qty'] as num?)?.toInt() ?? 0;
    final existingId = existing?['id'] as String?;

    final phoneCard = V2Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.buyPhoneSection, style: context.texts.titleMedium),
          if (_lookupBusy) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(minHeight: 2),
          ],
          if (existing != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: existingQty > 0
                    ? colors.errorContainer
                    : colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
                border: Border.all(
                  color: existingQty > 0
                      ? colors.error.withValues(alpha: 0.4)
                      : colors.outlineVariant,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    existingQty > 0 ? Icons.error_outline : Icons.history,
                    size: 18,
                    color: existingQty > 0 ? colors.error : colors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      existingQty > 0
                          ? l10n.phoneAlreadyInStock
                          : l10n.phonePreviouslyHere,
                      style: context.texts.bodySmall?.copyWith(
                        color: existingQty > 0
                            ? colors.onErrorContainer
                            : colors.onSurface,
                      ),
                    ),
                  ),
                  if (existingId != null)
                    TextButton(
                      onPressed: () => context.push('/phones/$existingId'),
                      child: Text(l10n.phoneViewHistory),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextFormField(
            controller: _name,
            enabled: !_busy,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: '${l10n.phoneNameLabel} *',
              hintText: l10n.phoneNameHint,
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return l10n.phoneNameRequired;
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          PhoneImeiFields(
            imei1: _imei1,
            imei2: _imei2,
            enabled: !_busy,
            lockImei1: _lockImei1,
            lockImei2: _lockImei2,
            onChanged: _onImeiChanged,
            focusNode1: _imei1Focus,
            focusNode2: _imei2Focus,
          ),
          const SizedBox(height: 12),
          fieldLabel(l10n.conditionLabel),
          PhoneConditionPills(
            condition: _condition,
            enabled: !_busy,
            onChanged: (v) => setState(() => _condition = v),
          ),
          const SizedBox(height: 12),
          Material(
            type: MaterialType.transparency,
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(top: 4),
              title: Text(
                l10n.moreDetailsOptional,
                style: context.texts.labelLarge,
              ),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _brand,
                        enabled: !_busy,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(labelText: l10n.brandLabel),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _shelf,
                        enabled: !_busy,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(labelText: l10n.colShelf),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _notes,
                  enabled: !_busy,
                  maxLines: 2,
                  decoration: InputDecoration(labelText: l10n.notesLabel),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          fieldLabel(l10n.productPhotoTitle),
          V2Card(
            padding: EdgeInsets.zero,
            clip: true,
            child: InkWell(
              onTap: _busy ? null : _pickPhoto,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(
                        ShopTokens.radiusControl,
                      ),
                      child: Container(
                        width: 48,
                        height: 48,
                        color: colors.surfaceContainer,
                        child: _pickedBytes != null
                            ? Image.memory(_pickedBytes!, fit: BoxFit.cover)
                            : ProductImage(
                                url: ref
                                    .read(productImageStorageProvider)
                                    .publicUrl(
                                      existing?['thumb_path'] as String?,
                                    ),
                                iconSize: 26,
                              ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.photoHint,
                        style: context.texts.labelSmall,
                      ),
                    ),
                    V2Button(
                      label: _pickedBytes != null
                          ? l10n.changePhoto
                          : l10n.pickImage,
                      icon: Icons.upload_outlined,
                      small: true,
                      onPressed: _busy ? null : _pickPhoto,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );

    final priceCard = V2Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.buyPriceSection, style: context.texts.titleMedium),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _cost,
                  enabled: !_busy,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: '${l10n.buyPhonePaidLabel} *',
                    prefixText: 'Rs ',
                  ),
                  validator: (v) {
                    final raw = (v ?? '').trim();
                    if (raw.isEmpty) return l10n.phoneBuyingPriceRequired;
                    final n = parseNumberInput(raw);
                    if (n == null || n < 0) {
                      return l10n.phoneBuyingPriceInvalid;
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _price,
                  enabled: !_busy,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l10n.buyPhoneSellingPriceLabel,
                    prefixText: 'Rs ',
                  ),
                  validator: (v) {
                    final raw = (v ?? '').trim();
                    if (raw.isEmpty) return null;
                    final n = parseNumberInput(raw);
                    if (n == null || n < 0) {
                      return l10n.phoneSellingPriceInvalid;
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            isWide ? 16 : 12,
            isWide ? 16 : 12,
            isWide ? 16 : 12,
            isWide ? 16 : 24,
          ),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            header,
            SizedBox(height: isWide ? 16 : 10),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      sellerCard,
                      const SizedBox(height: 12),
                      phoneCard,
                      const SizedBox(height: 12),
                      priceCard,
                      const SizedBox(height: 12),
                      V2Button(
                        label: _busy ? l10n.saving : l10n.buyPhoneButton,
                        icon: Icons.check,
                        variant: V2ButtonVariant.primary,
                        expand: true,
                        onPressed: _busy ? null : _save,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
