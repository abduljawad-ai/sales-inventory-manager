import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/filter_pill.dart';
import '../../shared/widgets/page_header.dart';
import '../../shared/widgets/product_image.dart';
import '../../shared/widgets/theme_toggle_button.dart';
import '../customers/customer_picker_dialog.dart';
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

  double? _parseNumber(String raw) {
    final cleaned = raw.trim().replaceAll(',', '');
    if (cleaned.isEmpty) return null;
    return double.tryParse(cleaned);
  }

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
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(stockRepositoryProvider);
    final images = ref.read(productImageStorageProvider);
    final isCreate = widget.productId == null;
    final trimmedImei = _imei.text.trim();

    // Adding a used phone with an IMEI that already exists: block when in
    // stock, otherwise open buy-back mode for the sold phone record.
    if (isCreate && _onePhone && trimmedImei.isNotEmpty) {
      setState(() => _saving = true);
      Map<String, dynamic>? existing;
      try {
        existing = await repo.lookupPhoneByImei(trimmedImei);
      } catch (e) {
        if (!mounted) return;
        setState(() => _saving = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(e, l10n))));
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
                photoFailed
                    ? l10n.productSavedPhotoFailed
                    : l10n.productSaved,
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
          ).showSnackBar(SnackBar(content: Text(friendlyError(e, l10n))));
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
      ).showSnackBar(SnackBar(content: Text(friendlyError(e, l10n))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final wide = context.isWide;

    Widget scaffold(Widget body) {
      return Scaffold(
        backgroundColor: colors.surface,
        body: Column(
          children: [
            ContextualHeader(
              title: widget.isEdit ? l10n.editProductTitle : l10n.addProduct,
              backLabel: wide ? l10n.backToStock : l10n.backLabel,
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/stock');
                }
              },
              trailing: const ThemeToggleButton(compact: true),
            ),
            Expanded(child: body),
          ],
        ),
      );
    }

    if (widget.isEdit && !_loaded) {
      final detailAsync = ref.watch(productDetailProvider(widget.productId!));
      return scaffold(
        detailAsync.when(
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
                  : () => ref.invalidate(
                      productDetailProvider(widget.productId!),
                    ),
              retryLabel: l10n.tryAgain,
            );
          },
          data: (detail) {
            _applyDetail(detail);
            return _buildForm(context, l10n);
          },
        ),
      );
    }

    return scaffold(_buildForm(context, l10n));
  }

  Widget _buildForm(BuildContext context, AppLocalizations l10n) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final categories = categoriesAsync.value ?? const <Category>[];
    final hasLastDraft = ref.watch(lastProductDraftProvider) != null;
    final storage = ref.read(productImageStorageProvider);
    final existingUrl = storage.publicUrl(
      _existingImagePath?.isNotEmpty == true
          ? _existingImagePath
          : _existingThumbPath,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final compact = width < 700;
        final pad = compact ? 12.0 : ShopTokens.page;

        final formCard = Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: EdgeInsets.all(compact ? ShopTokens.md : ShopTokens.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _name,
                  enabled: !_saving,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: '${l10n.nameLabel} *'),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return l10n.errNameRequired;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: ShopTokens.lg),
                Text(
                  '${l10n.categoryLabel} *',
                  style: context.texts.labelMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: ShopTokens.sm),
                if (categoriesAsync.isLoading && categories.isEmpty)
                  const LinearProgressIndicator()
                else if (categoriesAsync.hasError && categories.isEmpty)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          friendlyError(categoriesAsync.error!, l10n),
                          style: context.texts.bodyMedium?.copyWith(
                            color: context.colors.error,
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
                    spacing: ShopTokens.sm,
                    runSpacing: ShopTokens.sm,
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
                  const SizedBox(height: ShopTokens.xs),
                  Text(
                    _categoryError!,
                    style: context.texts.bodySmall?.copyWith(
                      color: context.colors.error,
                    ),
                  ),
                ],
                const SizedBox(height: ShopTokens.lg),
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
                    const SizedBox(width: ShopTokens.md),
                    Expanded(
                      child: TextFormField(
                        controller: _cost,
                        enabled: !_saving,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: l10n.buyingPriceLabel,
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
                const SizedBox(height: ShopTokens.lg),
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
                          decoration: InputDecoration(
                            labelText: '${l10n.howManyLabel} *',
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
                      const SizedBox(width: ShopTokens.md),
                    ],
                    Expanded(
                      child: TextFormField(
                        controller: _threshold,
                        enabled: !_saving,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: l10n.warnBelowLabel,
                        ),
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
                    if (widget.isEdit || _onePhone) ...[
                      const SizedBox(width: ShopTokens.md),
                      const Expanded(child: SizedBox.shrink()),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );

        final afterForm = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: ShopTokens.lg),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    value: _onePhone,
                    onChanged: _saving
                        ? null
                        : (v) => setState(() => _onePhone = v),
                    title: Text(l10n.oneUsedPhone),
                    subtitle: Text(l10n.oneUsedPhoneHelp),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: ShopTokens.lg,
                      vertical: ShopTokens.xs,
                    ),
                  ),
                  if (_onePhone) ...[
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(ShopTokens.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _imei,
                            enabled: !_saving,
                            textCapitalization:
                                TextCapitalization.characters,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: '${l10n.imeiLabel} *',
                            ),
                            validator: (v) {
                              if (!_onePhone) return null;
                              if (v == null || v.trim().isEmpty) {
                                return l10n.phoneIdRequired;
                              }
                              return null;
                            },
                          ),
                          if (!widget.isEdit) ...[
                            const SizedBox(height: ShopTokens.md),
                            Text(
                              l10n.sellerLabel,
                              style: context.texts.labelMedium?.copyWith(
                                color: context.colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: ShopTokens.xs),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _sellerName ?? l10n.customerPickerOldStock,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.texts.bodyMedium,
                                  ),
                                ),
                                TextButton(
                                  onPressed: _saving ? null : _pickSeller,
                                  child: Text(
                                    _sellerCustomerId == null
                                        ? l10n.customerPickButton
                                        : l10n.saleCustomerPickerChange,
                                  ),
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
            const SizedBox(height: ShopTokens.md),
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Theme(
                data: Theme.of(
                  context,
                ).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  title: Text(l10n.moreDetailsOptional),
                  tilePadding: const EdgeInsets.symmetric(
                    horizontal: ShopTokens.lg,
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(
                    ShopTokens.lg,
                    0,
                    ShopTokens.lg,
                    ShopTokens.lg,
                  ),
                  children: [
                    TextFormField(
                      controller: _models,
                      enabled: !_saving,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: l10n.compatibleModelsLabel,
                      ),
                    ),
                    const SizedBox(height: ShopTokens.md),
                    TextFormField(
                      controller: _shelf,
                      enabled: !_saving,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(labelText: l10n.shelfLabel),
                    ),
                    const SizedBox(height: ShopTokens.md),
                    TextFormField(
                      controller: _brand,
                      enabled: !_saving,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(labelText: l10n.brandLabel),
                    ),
                    const SizedBox(height: ShopTokens.md),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        l10n.conditionLabel,
                        style: context.texts.labelMedium?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(height: ShopTokens.sm),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: ShopTokens.sm,
                        runSpacing: ShopTokens.sm,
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
                    ),
                    const SizedBox(height: ShopTokens.md),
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
          ],
        );

        final actions = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: ShopTokens.xl),
            SizedBox(
              width: compact ? null : 420,
              child: widget.isEdit
                  ? SizedBox(
                      height: ShopTokens.tapTarget,
                      child: FilledButton(
                        onPressed: _saving
                            ? null
                            : () => _save(addAnother: false),
                        child: _saveButtonChild(l10n),
                      ),
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: ShopTokens.tapTarget,
                            child: OutlinedButton(
                              onPressed: _saving
                                  ? null
                                  : () => _save(addAnother: true),
                              child: Text(
                                l10n.saveAndAddAnother,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: ShopTokens.md),
                        Expanded(
                          child: SizedBox(
                            height: ShopTokens.tapTarget,
                            child: FilledButton(
                              onPressed: _saving
                                  ? null
                                  : () => _save(addAnother: false),
                              child: _saveButtonChild(l10n),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        );

        final heading = Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.isEdit
                        ? l10n.editProductTitle
                        : l10n.newProductTitle,
                    style: context.texts.headlineMedium,
                  ),
                ],
              ),
            ),
            if (!widget.isEdit) ...[
              const SizedBox(width: ShopTokens.sm),
              TextButton.icon(
                onPressed: _saving || !hasLastDraft ? null : _copyLastProduct,
                icon: const Icon(Icons.content_copy, size: 16),
                label: Text(
                  compact ? l10n.copyLastProduct : l10n.copyLastProduct,
                  overflow: TextOverflow.ellipsis,
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
            ],
          ],
        );

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            pad,
            compact ? 10 : ShopTokens.sm,
            pad,
            ShopTokens.section,
          ),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    heading,
                    const SizedBox(height: ShopTokens.md),
                    if (compact) ...[
                      _photoCard(context, l10n, existingUrl, compact: true),
                      const SizedBox(height: ShopTokens.md),
                      formCard,
                      afterForm,
                    ] else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 320,
                            child: _photoCard(
                              context,
                              l10n,
                              existingUrl,
                              compact: false,
                            ),
                          ),
                          const SizedBox(width: ShopTokens.lg),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [formCard, afterForm],
                            ),
                          ),
                        ],
                      ),
                    Align(
                      alignment: compact
                          ? Alignment.center
                          : Alignment.centerRight,
                      child: actions,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _saveButtonChild(AppLocalizations l10n) {
    if (!_saving) return Text(l10n.saveButton);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: ShopTokens.sm),
        Text(l10n.saving),
      ],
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
      return Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _saving ? null : _pickPhoto,
          child: Padding(
            padding: const EdgeInsets.all(ShopTokens.md),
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
                OutlinedButton(
                  onPressed: _saving ? null : _pickPhoto,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.upload_outlined, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        hasPhoto ? l10n.changePhoto : l10n.pickImage,
                        style: context.texts.labelMedium,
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

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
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
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: OutlinedButton.icon(
                    onPressed: _saving ? null : _pickPhoto,
                    icon: const Icon(Icons.upload_outlined, size: 18),
                    label: Text(hasPhoto ? l10n.changePhoto : l10n.addPhoto),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
