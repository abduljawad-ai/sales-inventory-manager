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
import '../../shared/widgets/product_image.dart';
import '../../shared/widgets/v2_ui.dart';
import '../inventory/image_uploader.dart';
import '../inventory/inventory_providers.dart';
import 'phone_fields.dart';

/// Add phone (owned stock) / Edit phone. Shared by the Phones section and the
/// Inventory edit route for unit phones.
class PhoneFormScreen extends ConsumerStatefulWidget {
  const PhoneFormScreen({super.key, this.productId});

  final String? productId;

  bool get isEdit => productId != null;

  @override
  ConsumerState<PhoneFormScreen> createState() => _PhoneFormScreenState();
}

class _PhoneFormScreenState extends ConsumerState<PhoneFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _imei1 = TextEditingController();
  final _imei2 = TextEditingController();
  final _cost = TextEditingController();
  final _price = TextEditingController();
  final _brand = TextEditingController();
  final _shelf = TextEditingController();
  final _notes = TextEditingController();
  final _threshold = TextEditingController(text: '2');

  String _condition = 'used';
  String? _categoryId;
  Uint8List? _pickedBytes;
  String? _existingImagePath;
  String? _existingThumbPath;
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _imei1.dispose();
    _imei2.dispose();
    _cost.dispose();
    _price.dispose();
    _brand.dispose();
    _shelf.dispose();
    _notes.dispose();
    _threshold.dispose();
    super.dispose();
  }

  void _applyDetail(ProductDetail detail) {
    final p = detail.product;
    _name.text = p.name;
    _imei1.text = p.imei ?? '';
    _imei2.text = p.imei2 ?? '';
    _price.text = _numText(p.salePrice);
    _cost.text = detail.costPrice == null ? '' : _numText(detail.costPrice!);
    _threshold.text = '${p.lowStockThreshold}';
    _brand.text = p.brand ?? '';
    _shelf.text = p.shelfLocation ?? '';
    _notes.text = p.notes ?? '';
    _condition = p.condition.isEmpty ? 'used' : p.condition;
    _categoryId = p.categoryId;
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

  double? _parse(String raw) => parseNumberInput(raw);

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

  String? _usedPhonesCategoryId(List<Category> categories) {
    for (final c in categories) {
      if (c.name.trim().toLowerCase() == 'used phones') return c.id;
    }
    return null;
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!requireOnline(context, ref)) return;
    final l10n = AppLocalizations.of(context);
    final formOk = _formKey.currentState?.validate() ?? false;
    if (!formOk) return;

    final costRaw = _cost.text.trim();
    final priceRaw = _price.text.trim();
    final cost = costRaw.isEmpty ? null : _parse(costRaw);
    final price = priceRaw.isEmpty ? null : _parse(priceRaw);
    if (costRaw.isNotEmpty && (cost == null || cost < 0)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.phoneBuyingPriceInvalid)));
      return;
    }
    if (priceRaw.isNotEmpty && (price == null || price < 0)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.phoneSellingPriceInvalid)));
      return;
    }
    // The pair validator makes sure at least one is present.
    final imei1 = normalizePhoneId(_imei1.text);
    final imei2 = normalizePhoneId(_imei2.text);

    final repo = ref.read(stockRepositoryProvider);
    final images = ref.read(productImageStorageProvider);
    final isCreate = widget.productId == null;
    final categories = ref.read(categoriesProvider).value ?? const <Category>[];
    final categoryId = _categoryId ?? _usedPhonesCategoryId(categories);

    setState(() => _saving = true);
    try {
      String productId;

      if (isCreate) {
        final lookupImei = imei1.isNotEmpty ? imei1 : imei2;
        final existing = await repo.lookupPhoneByImei(lookupImei);
        if (existing != null) {
          final qty = (existing['qty'] as num?)?.toInt() ?? 0;
          if (qty > 0) {
            if (!mounted) return;
            setState(() => _saving = false);
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(l10n.phoneAlreadyInStock)));
            return;
          }
          // Sold before: reuse the same phone row and keep its history.
          final existingId = existing['id'] as String;
          final existingImei1 = normalizePhoneId(existing['imei'] as String?);
          final existingImei2 = normalizePhoneId(existing['imei2'] as String?);
          String? extra;
          for (final entered in [imei1, imei2]) {
            if (entered.isEmpty) continue;
            if (entered != existingImei1 && entered != existingImei2) {
              extra = entered;
            }
          }
          final fields = <String, dynamic>{
            'name': _name.text.trim(),
            'condition': _condition,
            'sale_price': price ?? 0,
            'low_stock_threshold': int.tryParse(_threshold.text.trim()) ?? 2,
            'brand': _brand.text.trim(),
            'shelf_location': _shelf.text.trim(),
            'notes': _notes.text.trim(),
            if (extra != null && existingImei2.isEmpty) 'imei2': extra,
          };
          if (categoryId != null) fields['category_id'] = categoryId;
          productId = await repo.buybackPhone(
            productId: existingId,
            cost: cost ?? 0,
            fields: fields,
          );
        } else {
          productId = await repo.saveProduct(
            id: null,
            fields: {
              'name': _name.text.trim(),
              'category_id': categoryId,
              'track_mode': 'unit',
              'brand': _brand.text.trim(),
              'compatible_models': '',
              'condition': _condition,
              'imei': imei1,
              'imei2': imei2,
              'sale_price': price ?? 0,
              'low_stock_threshold': int.tryParse(_threshold.text.trim()) ?? 2,
              'shelf_location': _shelf.text.trim(),
              'notes': _notes.text.trim(),
            },
            cost: cost ?? 0,
            initialQty: null,
          );
        }
      } else {
        final fields = <String, dynamic>{
          'name': _name.text.trim(),
          'track_mode': 'unit',
          'brand': _brand.text.trim(),
          'compatible_models': '',
          'condition': _condition,
          'imei': imei1,
          'imei2': imei2,
          'sale_price': price ?? 0,
          'low_stock_threshold': int.tryParse(_threshold.text.trim()) ?? 2,
          'shelf_location': _shelf.text.trim(),
          'notes': _notes.text.trim(),
        };
        if (categoryId != null) fields['category_id'] = categoryId;
        productId = await repo.saveProduct(
          id: widget.productId,
          fields: fields,
          cost: cost,
          initialQty: null,
        );
      }

      var photoFailed = false;
      final bytes = _pickedBytes;
      if (bytes != null) {
        UploadedPhoto? uploaded;
        try {
          uploaded = await images.upload(productId, bytes);
          await repo.saveProduct(
            id: productId,
            fields: {
              'image_path': uploaded.imagePath,
              'thumb_path': uploaded.thumbPath,
            },
          );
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

      await ref.read(stockControllerProvider.notifier).refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            photoFailed ? l10n.productSavedPhotoFailed : l10n.phoneSaved,
          ),
        ),
      );
      if (widget.isEdit) {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/phones/$productId');
        }
      } else {
        context.go('/phones/$productId');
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
    final storage = ref.read(productImageStorageProvider);
    final existingUrl = storage.publicUrl(
      _existingImagePath?.isNotEmpty == true
          ? _existingImagePath
          : _existingThumbPath,
    );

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
      title: widget.isEdit ? l10n.editPhoneTitle : l10n.addPhoneTitle,
      subtitle: l10n.phonesSubtitle,
      actions: [
        V2Button(
          label: l10n.cancelButton,
          small: !isWide,
          onPressed: _saving ? null : goBack,
        ),
        V2Button(
          label: _saving ? l10n.saving : l10n.saveButton,
          icon: Icons.check,
          variant: V2ButtonVariant.primary,
          small: !isWide,
          onPressed: _saving ? null : _save,
        ),
      ],
    );

    final photoPreview = _pickedBytes != null
        ? Image.memory(_pickedBytes!, fit: BoxFit.cover)
        : ProductImage(url: existingUrl, iconSize: 32);

    final detailsCard = V2Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.buyPhoneSection, style: context.texts.titleMedium),
          const SizedBox(height: 12),
          fieldLabel(l10n.productPhotoTitle),
          V2Card(
            padding: EdgeInsets.zero,
            clip: true,
            child: InkWell(
              onTap: _saving ? null : _pickPhoto,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(
                        ShopTokens.radiusControl,
                      ),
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
                        child: _pickedBytes != null || existingUrl != null
                            ? photoPreview
                            : Icon(
                                Icons.add_a_photo_outlined,
                                size: 22,
                                color: colors.primary,
                              ),
                      ),
                    ),
                    const SizedBox(width: ShopTokens.md),
                    Expanded(
                      child: Text(
                        l10n.photoHint,
                        style: context.texts.labelSmall,
                      ),
                    ),
                    const SizedBox(width: ShopTokens.sm),
                    V2Button(
                      label: (_pickedBytes != null || existingUrl != null)
                          ? l10n.changePhoto
                          : l10n.pickImage,
                      icon: Icons.upload_outlined,
                      small: true,
                      onPressed: _saving ? null : _pickPhoto,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _name,
            enabled: !_saving,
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
          const SizedBox(height: 14),
          PhoneImeiFields(imei1: _imei1, imei2: _imei2, enabled: !_saving),
          const SizedBox(height: 14),
          fieldLabel(l10n.conditionLabel),
          PhoneConditionPills(
            condition: _condition,
            enabled: !_saving,
            onChanged: (v) => setState(() => _condition = v),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _notes,
            enabled: !_saving,
            maxLines: 2,
            decoration: InputDecoration(labelText: l10n.notesLabel),
          ),
          const SizedBox(height: 8),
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
                        enabled: !_saving,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(labelText: l10n.brandLabel),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _shelf,
                        enabled: !_saving,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(labelText: l10n.colShelf),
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

    final pricingCard = V2Card(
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
                  enabled: !_saving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l10n.buyingPriceLabel,
                    prefixText: 'Rs ',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _price,
                  enabled: !_saving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l10n.sellingPriceLabel,
                    prefixText: 'Rs ',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final formColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        detailsCard,
        const SizedBox(height: 12),
        pricingCard,
        const SizedBox(height: 12),
        V2Button(
          label: _saving ? l10n.saving : l10n.saveButton,
          icon: Icons.check,
          variant: V2ButtonVariant.primary,
          expand: true,
          onPressed: _saving ? null : _save,
        ),
      ],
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
                      V2Card(
                        padding: EdgeInsets.zero,
                        clip: true,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  ShopTokens.radiusControl,
                                ),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  color: colors.surfaceContainer,
                                  child:
                                      _pickedBytes != null ||
                                          existingUrl != null
                                      ? photoPreview
                                      : Icon(
                                          Icons.smartphone,
                                          color: colors.primary,
                                        ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  l10n.phoneImeiHelper,
                                  style: context.texts.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      formColumn,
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
