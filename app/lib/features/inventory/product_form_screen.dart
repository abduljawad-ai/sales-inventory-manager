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
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/filter_pill.dart';
import '../../shared/widgets/product_image.dart';
import '../../shared/widgets/v2_ui.dart';
import '../customers/customer_picker_dialog.dart';
import '../phones/phone_fields.dart';
import '../phones/phone_form_screen.dart';
import 'buyback_dialog.dart';
import 'image_uploader.dart';
import '../settings/settings_providers.dart';
import 'inventory_providers.dart';

/// Add / Edit product — one scrolling screen (no wizard), plan section 13.
class ProductFormScreen extends ConsumerStatefulWidget {
  const ProductFormScreen({super.key, this.productId});

  final String? productId;

  bool get isEdit => productId != null;

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _cost = TextEditingController();
  final _qty = TextEditingController();
  final _threshold = TextEditingController(text: '2');
  final _brand = TextEditingController();
  final _models = TextEditingController();
  final _shelf = TextEditingController();
  final _notes = TextEditingController();
  final _imei = TextEditingController();
  final _imei2 = TextEditingController();

  String? _categoryId;
  String? _categoryError;
  String? _sellerCustomerId;
  String? _sellerName;
  String _condition = 'new';
  bool _onePhone = false;
  Uint8List? _pickedBytes;
  String? _existingImagePath;
  String? _existingThumbPath;
  bool _loaded = false;
  bool _saving = false;
  int _defaultThreshold = 2;

  @override
  void initState() {
    super.initState();
    if (!widget.isEdit) {
      Future<void>(() async {
        try {
          final settings = await ref.read(shopSettingsProvider.future);
          if (!mounted || _loaded) return;
          _defaultThreshold = settings.defaultLowStock;
          if (_threshold.text == '2') {
            _threshold.text = '${settings.defaultLowStock}';
          }
        } catch (_) {}
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _cost.dispose();
    _qty.dispose();
    _threshold.dispose();
    _brand.dispose();
    _models.dispose();
    _shelf.dispose();
    _notes.dispose();
    _imei.dispose();
    _imei2.dispose();
    super.dispose();
  }

  void _applyDetail(ProductDetail detail) {
    final p = detail.product;
    _name.text = p.name;
    _price.text = _numText(p.salePrice);
    _cost.text = detail.costPrice == null ? '' : _numText(detail.costPrice!);
    _qty.text = '${p.qty}';
    _threshold.text = '${p.lowStockThreshold}';
    _brand.text = p.brand ?? '';
    _models.text = p.compatibleModels ?? '';
    _shelf.text = p.shelfLocation ?? '';
    _notes.text = p.notes ?? '';
    _imei.text = p.imei ?? '';
    _imei2.text = p.imei2 ?? '';
    _categoryId = p.categoryId;
    _condition = p.condition;
    _onePhone = p.isUnit;
    _existingImagePath = p.imagePath;
    _existingThumbPath = p.thumbPath;
    _loaded = true;
  }

  String _numText(num value) {
    if (value is int) return '$value';
    final d = value.toDouble();
    if (d == d.roundToDouble()) return d.toStringAsFixed(0);
    return d.toString();
  }

  double? _parseNumber(String raw) => parseNumberInput(raw);

  Future<void> _pickPhoto() async {
    if (_saving) return;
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

  void _copyLastProduct() {
    final draft = ref.read(lastProductDraftProvider);
    if (draft == null) return;
    final f = draft.fields;
    setState(() {
      _formKey.currentState?.reset();
      _name.text = (f['name'] as String?) ?? '';
      _price.text = _numText((f['sale_price'] as num?) ?? 0);
      _cost.text = draft.cost == null ? '' : _numText(draft.cost!);
      _qty.text = draft.initialQty == null ? '' : '${draft.initialQty}';
      _threshold.text =
          '${(f['low_stock_threshold'] as num?)?.toInt() ?? _defaultThreshold}';
      _brand.text = (f['brand'] as String?) ?? '';
      _models.text = (f['compatible_models'] as String?) ?? '';
      _shelf.text = (f['shelf_location'] as String?) ?? '';
      _notes.text = (f['notes'] as String?) ?? '';
      _imei.text = '';
      _imei2.text = '';
      _sellerCustomerId = null;
      _sellerName = null;
      _categoryId = f['category_id'] as String?;
      _condition = (f['condition'] as String?) ?? 'new';
      _onePhone = f['track_mode'] == 'unit';
      _pickedBytes = null;
      _existingImagePath = null;
      _existingThumbPath = null;
      _categoryError = null;
    });
  }

  void _resetForAnother() {
    _formKey.currentState?.reset();
    setState(() {
      _name.clear();
      _price.clear();
      _cost.clear();
      _qty.clear();
      _threshold.text = '$_defaultThreshold';
      _brand.clear();
      _models.clear();
      _shelf.clear();
      _notes.clear();
      _imei.clear();
      _imei2.clear();
      _sellerCustomerId = null;
      _sellerName = null;
      _categoryId = null;
      _condition = 'new';
      _onePhone = false;
      _pickedBytes = null;
      _existingImagePath = null;
      _existingThumbPath = null;
      _categoryError = null;
    });
  }

  Future<void> _pickSeller() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    final choice = await showCustomerPickerDialog(
      context,
      title: l10n.sellerLabel,
      searchHint: l10n.customerPickerSearchHint,
      unknownLabel: l10n.customerPickerOldStock,
      unknownHelp: l10n.sellerNotRecorded,
      allowFreeText: false,
      allowUnknown: true,
      allowAdd: true,
      requireSaved: false,
    );
    if (choice == null || !mounted) return;
    setState(() {
      _sellerCustomerId = choice.isSaved ? choice.customerId : null;
      _sellerName = choice.isSaved ? choice.customerName : null;
    });
  }

  Future<void> _save({required bool addAnother}) async {
    if (_saving) return;
    if (!requireOnline(context, ref)) return;
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(stockRepositoryProvider);
    final images = ref.read(productImageStorageProvider);
    final isCreate = widget.productId == null;
    final trimmedImei = _imei.text.trim();
    final trimmedImei2 = _imei2.text.trim();
    final lookupImei = trimmedImei.isNotEmpty ? trimmedImei : trimmedImei2;

    // Adding a used phone with an IMEI that already exists: block when in
    // stock, otherwise open buy-back mode for the sold phone record.
    if (isCreate && _onePhone && lookupImei.isNotEmpty) {
      setState(() => _saving = true);
      Map<String, dynamic>? existing;
      try {
        existing = await repo.lookupPhoneByImei(lookupImei);
      } catch (e) {
        if (!mounted) return;
        setState(() => _saving = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(setupError(e, l10n))));
        return;
      }
      if (!mounted) return;
      if (existing != null) {
        final qty = (existing['qty'] as num?)?.toInt() ?? 0;
        if (qty > 0) {
          setState(() => _saving = false);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.phoneIdInStock)));
          return;
        }
        final result = await showBuybackDialog(
          context,
          existing: existing,
          initialCost: _parseNumber(_cost.text),
          initialCondition: _condition,
          initialNotes: _notes.text.trim(),
        );
        if (!mounted) return;
        if (result == null) {
          setState(() => _saving = false);
          return;
        }
        try {
          final productId = existing['id'] as String;
          await repo.buybackPhone(
            productId: productId,
            sellerCustomerId: result.sellerCustomerId,
            cost: result.cost,
            fields: {
              'condition': result.condition,
              'notes': result.notes ?? '',
            },
          );
          var photoFailed = false;
          final bytes = _pickedBytes;
          if (bytes != null) {
            try {
              final uploaded = await images.upload(productId, bytes);
              await repo.saveProduct(
                id: productId,
                fields: {
                  'image_path': uploaded.imagePath,
                  'thumb_path': uploaded.thumbPath,
                },
              );
              final oldImage = existing['image_path'] as String?;
              final oldThumb = existing['thumb_path'] as String?;
              await images.delete([
                if (oldImage?.isNotEmpty == true) oldImage!,
                if (oldThumb?.isNotEmpty == true) oldThumb!,
              ]);
            } catch (_) {
              photoFailed = true;
            }
          }
          await ref.read(stockControllerProvider.notifier).refresh();
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                photoFailed ? l10n.productSavedPhotoFailed : l10n.productSaved,
              ),
            ),
          );
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/stock/product/$productId');
          }
        } catch (e) {
          if (!mounted) return;
          setState(() => _saving = false);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(setupError(e, l10n))));
        }
        return;
      }
      if (!mounted) return;
    }

    final formOk = _formKey.currentState?.validate() ?? false;
    final categoryOk = _categoryId != null;
    setState(() {
      _categoryError = categoryOk ? null : l10n.errCategoryRequired;
      if (!formOk || !categoryOk) _saving = false;
    });
    if (!formOk || !categoryOk) return;

    final price = _parseNumber(_price.text) ?? 0;
    final cost = _parseNumber(_cost.text);
    final threshold = int.parse(_threshold.text.trim());
    final qty = _onePhone ? null : int.tryParse(_qty.text.trim());

    final fields = <String, dynamic>{
      'name': _name.text.trim(),
      'category_id': _categoryId,
      'track_mode': _onePhone ? 'unit' : 'quantity',
      'brand': _brand.text.trim(),
      'compatible_models': _models.text.trim(),
      'condition': _condition,
      'imei': _onePhone ? trimmedImei : '',
      'imei2': _onePhone ? trimmedImei2 : '',
      'sale_price': price,
      'low_stock_threshold': threshold,
      'shelf_location': _shelf.text.trim(),
      'notes': _notes.text.trim(),
    };

    setState(() => _saving = true);

    try {
      final newId = await repo.saveProduct(
        id: widget.productId,
        fields: fields,
        cost: isCreate ? (cost ?? 0) : cost,
        initialQty: isCreate && !_onePhone ? (qty ?? 0) : null,
        sellerCustomerId: isCreate && _onePhone ? _sellerCustomerId : null,
      );

      var photoFailed = false;
      final bytes = _pickedBytes;
      if (bytes != null) {
        UploadedPhoto? uploaded;
        try {
          uploaded = await images.upload(newId, bytes);
          await repo.saveProduct(
            id: newId,
            fields: {
              'image_path': uploaded.imagePath,
              'thumb_path': uploaded.thumbPath,
            },
          );
          // Replacing a photo deletes the old files (plan section 11).
          await images.delete([
            if (_existingImagePath?.isNotEmpty == true) _existingImagePath!,
            if (_existingThumbPath?.isNotEmpty == true) _existingThumbPath!,
          ]);
          _pickedBytes = null;
          _existingImagePath = uploaded.imagePath;
          _existingThumbPath = uploaded.thumbPath;
        } catch (_) {
          photoFailed = true;
          if (uploaded != null) {
            await images.delete([uploaded.imagePath, uploaded.thumbPath]);
          }
        }
      }

      if (isCreate) {
        ref
            .read(lastProductDraftProvider.notifier)
            .save(
              LastProductDraft(
                fields: fields,
                cost: cost ?? 0,
                initialQty: qty,
              ),
            );
      }

      await ref.read(stockControllerProvider.notifier).refresh();

      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);

      if (photoFailed) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.productSavedPhotoFailed)),
        );
      } else {
        messenger.showSnackBar(SnackBar(content: Text(l10n.productSaved)));
      }

      if (addAnother && isCreate) {
        setState(() => _saving = false);
        _resetForAnother();
        return;
      }

      if (context.canPop()) {
        context.pop();
      } else {
        context.go(isCreate ? '/stock' : '/stock/product/$newId');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(setupError(e, l10n))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (widget.isEdit && !_loaded) {
      final detailAsync = ref.watch(productDetailProvider(widget.productId!));
      return detailAsync.when(
        loading: () => Center(
          child: Semantics(
            label: l10n.loading,
            child: const CircularProgressIndicator(),
          ),
        ),
        error: (error, _) {
          final notFound =
              error is StateError && error.message == 'product_not_found';
          return ErrorState(
            title: notFound ? l10n.productNotFound : l10n.somethingWentWrong,
            message: notFound ? null : friendlyError(error, l10n),
            onRetry: notFound
                ? null
                : () =>
                      ref.invalidate(productDetailProvider(widget.productId!)),
            retryLabel: l10n.tryAgain,
          );
        },
        data: (detail) {
          if (detail.product.isUnit) {
            return PhoneFormScreen(productId: widget.productId);
          }
          _applyDetail(detail);
          return _buildForm(context, l10n);
        },
      );
    }
    return _buildForm(context, l10n);
  }

  Widget _buildForm(BuildContext context, AppLocalizations l10n) {
    final colors = context.colors;
    final isWide = context.isWide;
    final categoriesAsync = ref.watch(categoriesProvider);
    final categories = categoriesAsync.value ?? const <Category>[];
    final hasLastDraft = ref.watch(lastProductDraftProvider) != null;
    final storage = ref.read(productImageStorageProvider);
    final existingUrl = storage.publicUrl(
      _existingImagePath?.isNotEmpty == true
          ? _existingImagePath
          : _existingThumbPath,
    );
    final products =
        ref.watch(stockControllerProvider).value ?? const <Product>[];

    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/stock');
      }
    }

    final header = V2PageHeader(
      leading: Align(
        alignment: Alignment.centerLeft,
        child: V2Link(label: l10n.backToInventory, onTap: goBack),
      ),
      title: widget.isEdit ? l10n.editProductTitle : l10n.addStockTitle,
      subtitle: l10n.addStockSubtitle,
      actions: [
        V2Button(
          label: l10n.cancelButton,
          small: !isWide,
          onPressed: _saving ? null : goBack,
        ),
        V2Button(
          label: widget.isEdit
              ? (_saving ? l10n.saving : l10n.saveButton)
              : l10n.saveAndAddStock,
          icon: Icons.check,
          variant: V2ButtonVariant.primary,
          small: !isWide,
          onPressed: _saving ? null : () => _save(addAnother: false),
        ),
      ],
    );

    Widget fieldLabel(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: context.texts.labelMedium?.copyWith(
          color: colors.onSurfaceVariant,
        ),
      ),
    );

    final itemDetailsCard = V2Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.itemDetailsTitle,
                  style: context.texts.titleMedium,
                ),
              ),
              if (!widget.isEdit)
                V2Button(
                  label: l10n.copyLastProduct,
                  icon: Icons.content_copy,
                  variant: V2ButtonVariant.ghost,
                  small: true,
                  onPressed: _saving || !hasLastDraft ? null : _copyLastProduct,
                ),
            ],
          ),
          const SizedBox(height: 12),
          fieldLabel(l10n.productPhotoTitle),
          _photoCard(context, l10n, existingUrl, compact: true),
          const SizedBox(height: 14),
          TextFormField(
            controller: _name,
            enabled: !_saving,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: '${l10n.itemNameLabel} *'),
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return l10n.errNameRequired;
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          fieldLabel('${l10n.categoryLabel} *'),
          if (categoriesAsync.isLoading && categories.isEmpty)
            const LinearProgressIndicator()
          else if (categoriesAsync.hasError && categories.isEmpty)
            Row(
              children: [
                Expanded(
                  child: Text(
                    friendlyError(categoriesAsync.error!, l10n),
                    style: context.texts.bodyMedium?.copyWith(
                      color: colors.error,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(categoriesProvider),
                  child: Text(l10n.tryAgain),
                ),
              ],
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in categories)
                  FilterPill(
                    label: c.name,
                    selected: _categoryId == c.id,
                    compact: true,
                    onTap: _saving
                        ? null
                        : () => setState(() {
                            _categoryId = c.id;
                            _categoryError = null;
                          }),
                  ),
              ],
            ),
          if (_categoryError != null) ...[
            const SizedBox(height: 4),
            Text(
              _categoryError!,
              style: context.texts.bodySmall?.copyWith(color: colors.error),
            ),
          ],
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SwitchListTile(
                  value: _onePhone,
                  onChanged: _saving
                      ? null
                      : (v) => setState(() => _onePhone = v),
                  title: Text(
                    l10n.oneUsedPhone,
                    style: context.texts.labelLarge,
                  ),
                  subtitle: Text(
                    l10n.oneUsedPhoneHelp,
                    style: context.texts.labelMedium?.copyWith(
                      fontSize: 11,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                if (_onePhone) ...[
                  Divider(height: 1, color: colors.outlineVariant),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        PhoneImeiFields(
                          imei1: _imei,
                          imei2: _imei2,
                          enabled: !_saving,
                        ),
                        if (!widget.isEdit) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${l10n.sellerLabel}: ${_sellerName ?? l10n.customerPickerOldStock}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.texts.labelMedium?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              V2Link(
                                label: _sellerCustomerId == null
                                    ? l10n.customerPickButton
                                    : l10n.saleCustomerPickerChange,
                                onTap: _saving ? null : _pickSeller,
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Theme(
              data: Theme.of(
                context,
              ).copyWith(dividerColor: Colors.transparent),
              child: Material(
                type: MaterialType.transparency,
                child: ExpansionTile(
                  title: Text(
                    l10n.moreDetailsOptional,
                    style: context.texts.labelLarge,
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  children: [
                    TextFormField(
                      controller: _models,
                      enabled: !_saving,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: l10n.compatibleModelsLabel,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _brand,
                            enabled: !_saving,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: l10n.brandLabel,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _shelf,
                            enabled: !_saving,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: l10n.colShelf,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: fieldLabel(l10n.conditionLabel),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _conditionChip(l10n, 'new', l10n.conditionNew),
                        _conditionChip(l10n, 'used', l10n.conditionUsed),
                        _conditionChip(
                          l10n,
                          'refurbished',
                          l10n.conditionRefurbished,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _notes,
                      enabled: !_saving,
                      maxLines: 3,
                      decoration: InputDecoration(labelText: l10n.notesLabel),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );

    final priceValue = _parseNumber(_price.text);
    final costValue = _parseNumber(_cost.text);
    final qtyValue = (!widget.isEdit && !_onePhone)
        ? (int.tryParse(_qty.text.trim()) ?? 0)
        : 1;
    final unitProfit = priceValue != null && costValue != null
        ? priceValue - costValue
        : null;
    final margin = (priceValue != null && priceValue > 0 && unitProfit != null)
        ? (unitProfit / priceValue * 100).round()
        : null;
    final intake = costValue != null && qtyValue > 0
        ? costValue * qtyValue
        : null;

    final pricingCard = V2Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.pricingQuantityTitle, style: context.texts.titleMedium),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _price,
                  enabled: !_saving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: '${l10n.sellingPriceLabel} *',
                    prefixText: 'Rs ',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return l10n.errPriceRequired;
                    }
                    final n = _parseNumber(v);
                    if (n == null) return l10n.errPriceInvalid;
                    if (n < 0) return l10n.errNumberNegative;
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _cost,
                  enabled: !_saving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: l10n.costPriceLabel,
                    prefixText: 'Rs ',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return null;
                    final n = _parseNumber(v);
                    if (n == null) return l10n.errNumberInvalid;
                    if (n < 0) return l10n.errNumberNegative;
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!widget.isEdit && !_onePhone) ...[
                Expanded(
                  child: TextFormField(
                    controller: _qty,
                    enabled: !_saving,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: '${l10n.quantityToAddLabel} *',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return l10n.errQtyRequired;
                      }
                      final n = int.tryParse(v.trim());
                      if (n == null) return l10n.errQtyInvalid;
                      if (n < 0) return l10n.errQtyNegative;
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: TextFormField(
                  controller: _threshold,
                  enabled: !_saving,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: l10n.lowStockAlertAt),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return l10n.errNumberInvalid;
                    }
                    final n = int.tryParse(v.trim());
                    if (n == null) return l10n.errNumberInvalid;
                    if (n < 0) return l10n.errNumberNegative;
                    return null;
                  },
                ),
              ),
            ],
          ),
          if (unitProfit != null || intake != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.estimatedProfit,
                          style: context.texts.labelMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          unitProfit != null && margin != null
                              ? l10n.perUnitProfitSummary(
                                  formatMoney(unitProfit),
                                  margin,
                                )
                              : '—',
                          style: context.texts.labelLarge?.copyWith(
                            color: unitProfit != null && unitProfit >= 0
                                ? context.shopColors.onSuccessContainer
                                : colors.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (intake != null) ...[
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.totalIntakeCost,
                          style: context.texts.labelMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formatMoney(intake),
                          style: context.texts.labelLarge,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );

    final lowStockProducts = products
        .where((p) => p.active && (p.isLowStock || p.isOutOfStock))
        .take(6)
        .toList();
    final recentProducts = [...products]
      ..sort((a, b) {
        final ad = a.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bd = b.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bd.compareTo(ad);
      });
    final receiptProducts = recentProducts.take(5).toList();

    Widget productLine(Product p, {String? subtitle, VoidCallback? onTap}) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                V2Thumb(
                  url: storage.publicUrl(p.thumbPath),
                  size: 32,
                  icon: p.isUnit ? Icons.smartphone : Icons.build_outlined,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.labelLarge,
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subtitle ??
                            (p.isUnit
                                ? l10n.singleUnit
                                : l10n.leftCount(p.qty)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.labelMedium?.copyWith(
                          fontSize: 11,
                          color: p.isLowStock || p.isOutOfStock
                              ? colors.error
                              : colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final quickFillCard = V2Card(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.lowStockQuickFill, style: context.texts.titleMedium),
                const SizedBox(height: 2),
                Text(
                  l10n.stockQuickFillSubtitle,
                  style: context.texts.labelMedium?.copyWith(
                    fontSize: 11,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: colors.outlineVariant),
          if (lowStockProducts.isEmpty)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                l10n.noLowStock,
                style: context.texts.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else
            for (var i = 0; i < lowStockProducts.length; i++) ...[
              if (i > 0) Divider(height: 1, color: colors.outlineVariant),
              productLine(
                lowStockProducts[i],
                onTap: () => context.push(
                  '/stock/product/${lowStockProducts[i].id}/edit',
                ),
              ),
            ],
        ],
      ),
    );

    final receiptsCard = V2Card(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.recentStockReceipts,
                  style: context.texts.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.recentestReceiptsSubtitle,
                  style: context.texts.labelMedium?.copyWith(
                    fontSize: 11,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: colors.outlineVariant),
          if (receiptProducts.isEmpty)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                l10n.noRecentReceipts,
                style: context.texts.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else
            for (var i = 0; i < receiptProducts.length; i++) ...[
              if (i > 0) Divider(height: 1, color: colors.outlineVariant),
              productLine(
                receiptProducts[i],
                subtitle: receiptProducts[i].updatedAt == null
                    ? l10n.receivedStock
                    : formatShopDateTime(receiptProducts[i].updatedAt!),
                onTap: () =>
                    context.push('/stock/product/${receiptProducts[i].id}'),
              ),
            ],
        ],
      ),
    );

    final formColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        itemDetailsCard,
        const SizedBox(height: 12),
        pricingCard,
        if (!widget.isEdit) ...[
          const SizedBox(height: 12),
          V2Button(
            label: l10n.saveAndAddAnother,
            icon: Icons.add,
            variant: V2ButtonVariant.secondary,
            expand: true,
            onPressed: _saving ? null : () => _save(addAnother: true),
          ),
        ],
      ],
    );

    return RefreshIndicator(
      onRefresh: () => ref.read(stockControllerProvider.notifier).refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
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
          Form(
            key: _formKey,
            child: isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 8, child: formColumn),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            quickFillCard,
                            const SizedBox(height: 12),
                            receiptsCard,
                          ],
                        ),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      formColumn,
                      const SizedBox(height: 10),
                      quickFillCard,
                      const SizedBox(height: 10),
                      receiptsCard,
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _conditionChip(AppLocalizations l10n, String value, String label) {
    return FilterPill(
      label: label,
      selected: _condition == value,
      compact: true,
      onTap: _saving ? null : () => setState(() => _condition = value),
    );
  }

  Widget _photoCard(
    BuildContext context,
    AppLocalizations l10n,
    String? existingUrl, {
    required bool compact,
  }) {
    final colors = context.colors;
    final hasPhoto = _pickedBytes != null || existingUrl != null;

    final preview = _pickedBytes != null
        ? Image.memory(_pickedBytes!, fit: BoxFit.cover)
        : ProductImage(url: existingUrl, iconSize: 40);

    if (compact) {
      return V2Card(
        padding: EdgeInsets.zero,
        clip: true,
        child: InkWell(
          onTap: _saving ? null : _pickPhoto,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: colors.surfaceContainer,
                      border: Border.all(color: colors.outlineVariant),
                      borderRadius: BorderRadius.circular(
                        ShopTokens.radiusControl,
                      ),
                    ),
                    child: hasPhoto
                        ? preview
                        : Icon(
                            Icons.add_a_photo_outlined,
                            size: 22,
                            color: colors.primary,
                          ),
                  ),
                ),
                const SizedBox(width: ShopTokens.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.productPhotoTitle,
                        style: context.texts.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.photoHint,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.labelSmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: ShopTokens.sm),
                V2Button(
                  label: hasPhoto ? l10n.changePhoto : l10n.pickImage,
                  icon: Icons.upload_outlined,
                  small: true,
                  onPressed: _saving ? null : _pickPhoto,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return V2Card(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: _saving ? null : _pickPhoto,
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Container(
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  border: Border(
                    bottom: BorderSide(color: colors.outlineVariant),
                  ),
                ),
                child: hasPhoto
                    ? preview
                    : Center(
                        child: Icon(
                          Icons.add_a_photo_outlined,
                          size: 40,
                          color: colors.primary,
                        ),
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(ShopTokens.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.productPhotoTitle, style: context.texts.titleMedium),
                const SizedBox(height: 4),
                Text(
                  l10n.photoHelp,
                  style: context.texts.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: ShopTokens.md),
                V2Button(
                  label: hasPhoto ? l10n.changePhoto : l10n.addPhoto,
                  icon: Icons.upload_outlined,
                  expand: true,
                  onPressed: _saving ? null : _pickPhoto,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
