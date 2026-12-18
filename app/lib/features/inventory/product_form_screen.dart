import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/product_image.dart';
import 'image_uploader.dart';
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
  String _condition = 'new';
  bool _onePhone = false;
  Uint8List? _pickedBytes;
  String? _existingImagePath;
  String? _existingThumbPath;
  bool _loaded = false;
  bool _saving = false;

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
      _threshold.text = '${(f['low_stock_threshold'] as num?)?.toInt() ?? 2}';
      _brand.text = (f['brand'] as String?) ?? '';
      _models.text = (f['compatible_models'] as String?) ?? '';
      _shelf.text = (f['shelf_location'] as String?) ?? '';
      _notes.text = (f['notes'] as String?) ?? '';
      _imei.text = '';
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
      _threshold.text = '2';
      _brand.clear();
      _models.clear();
      _shelf.clear();
      _notes.clear();
      _imei.clear();
      _categoryId = null;
      _condition = 'new';
      _onePhone = false;
      _pickedBytes = null;
      _existingImagePath = null;
      _existingThumbPath = null;
      _categoryError = null;
    });
  }

  Future<void> _save({required bool addAnother}) async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);

    final formOk = _formKey.currentState?.validate() ?? false;
    final categoryOk = _categoryId != null;
    setState(
      () => _categoryError = categoryOk ? null : l10n.errCategoryRequired,
    );
    if (!formOk || !categoryOk) return;

    final price = _parseNumber(_price.text) ?? 0;
    final cost = _parseNumber(_cost.text);
    final threshold = int.parse(_threshold.text.trim());
    final qty = _onePhone ? null : int.tryParse(_qty.text.trim());
    final trimmedImei = _imei.text.trim();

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

    final repo = ref.read(stockRepositoryProvider);
    final images = ref.read(productImageStorageProvider);
    final isCreate = widget.productId == null;

    try {
      final newId = await repo.saveProduct(
        id: widget.productId,
        fields: fields,
        cost: isCreate ? (cost ?? 0) : cost,
        initialQty: isCreate && !_onePhone ? (qty ?? 0) : null,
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

    if (widget.isEdit && !_loaded) {
      final detailAsync = ref.watch(productDetailProvider(widget.productId!));
      return Scaffold(
        appBar: AppBar(title: Text(l10n.editProductTitle)),
        body: detailAsync.when(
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

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEdit ? l10n.editProductTitle : l10n.newProductTitle,
        ),
      ),
      body: _buildForm(context, l10n),
    );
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

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        ShopTokens.page,
        ShopTokens.sm,
        ShopTokens.page,
        ShopTokens.section,
      ),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: _photoBox(context, l10n, existingUrl),
                  ),
                ),
                const SizedBox(height: ShopTokens.lg),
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
                  style: context.texts.labelLarge,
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
                        ChoiceChip(
                          label: Text(c.name),
                          selected: _categoryId == c.id,
                          onSelected: _saving
                              ? null
                              : (_) => setState(() {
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
                Wrap(
                  spacing: ShopTokens.md,
                  runSpacing: ShopTokens.md,
                  children: [
                    SizedBox(
                      width: 220,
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
                    SizedBox(
                      width: 220,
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
                Wrap(
                  spacing: ShopTokens.md,
                  runSpacing: ShopTokens.md,
                  children: [
                    if (!widget.isEdit && !_onePhone)
                      SizedBox(
                        width: 220,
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
                    SizedBox(
                      width: 220,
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
                  ],
                ),
                const SizedBox(height: ShopTokens.lg),
                Card(
                  child: SwitchListTile(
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
                ),
                if (_onePhone) ...[
                  const SizedBox(height: ShopTokens.md),
                  TextFormField(
                    controller: _imei,
                    enabled: !_saving,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(labelText: l10n.imeiLabel),
                  ),
                ],
                const SizedBox(height: ShopTokens.md),
                Card(
                  child: Theme(
                    data: Theme.of(
                      context,
                    ).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      title: Text(l10n.moreDetails),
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
                          controller: _brand,
                          enabled: !_saving,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: l10n.brandLabel,
                          ),
                        ),
                        const SizedBox(height: ShopTokens.md),
                        TextFormField(
                          controller: _models,
                          enabled: !_saving,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: l10n.compatibleModelsLabel,
                          ),
                        ),
                        const SizedBox(height: ShopTokens.md),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            l10n.conditionLabel,
                            style: context.texts.labelLarge,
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
                          controller: _shelf,
                          enabled: !_saving,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: l10n.shelfLabel,
                          ),
                        ),
                        const SizedBox(height: ShopTokens.md),
                        TextFormField(
                          controller: _notes,
                          enabled: !_saving,
                          maxLines: 3,
                          decoration: InputDecoration(
                            labelText: l10n.notesLabel,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: ShopTokens.xl),
                SizedBox(
                  height: ShopTokens.tapTarget,
                  child: FilledButton(
                    onPressed: _saving ? null : () => _save(addAnother: false),
                    child: _saving
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              const SizedBox(width: ShopTokens.sm),
                              Text(l10n.saving),
                            ],
                          )
                        : Text(l10n.saveButton),
                  ),
                ),
                if (!widget.isEdit) ...[
                  const SizedBox(height: ShopTokens.md),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: ShopTokens.sm,
                    runSpacing: ShopTokens.sm,
                    children: [
                      OutlinedButton(
                        onPressed: _saving
                            ? null
                            : () => _save(addAnother: true),
                        child: Text(l10n.saveAndAddAnother),
                      ),
                      TextButton(
                        onPressed: _saving || !hasLastDraft
                            ? null
                            : _copyLastProduct,
                        child: Text(l10n.copyLastProduct),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _conditionChip(AppLocalizations l10n, String value, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _condition == value,
      onSelected: _saving ? null : (_) => setState(() => _condition = value),
    );
  }

  Widget _photoBox(
    BuildContext context,
    AppLocalizations l10n,
    String? existingUrl,
  ) {
    final colors = context.colors;
    final hasPhoto = _pickedBytes != null || existingUrl != null;

    return AspectRatio(
      aspectRatio: 4 / 3,
      child: Material(
        color: colors.surfaceContainerHigh,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ShopTokens.radiusLarge),
          side: BorderSide(color: colors.outlineVariant),
        ),
        child: InkWell(
          onTap: _saving ? null : _pickPhoto,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_pickedBytes != null)
                Image.memory(_pickedBytes!, fit: BoxFit.cover)
              else
                ProductImage(url: existingUrl, iconSize: 48),
              if (!hasPhoto)
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.add_a_photo_outlined,
                        size: 40,
                        color: colors.primary,
                      ),
                      const SizedBox(height: ShopTokens.sm),
                      Text(
                        l10n.photoHint,
                        style: context.texts.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: ShopTokens.xs),
                      Text(
                        l10n.addPhoto,
                        style: context.texts.labelLarge?.copyWith(
                          color: colors.primary,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Positioned(
                  right: ShopTokens.sm,
                  bottom: ShopTokens.sm,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(
                        ShopTokens.radiusPill,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          size: 16,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          l10n.changePhoto,
                          style: context.texts.labelMedium?.copyWith(
                            color: colors.primary,
                          ),
                        ),
                      ],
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
