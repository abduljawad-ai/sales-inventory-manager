import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/filter_pill.dart';
import '../../shared/widgets/v2_ui.dart';
import '../inventory/inventory_providers.dart';
import 'phone_fields.dart';

enum _PhonesFilter { all, inStock, sold }

/// Admin Phones section: phone-focused view over the same unit product rows
/// as Inventory. Shows available phones by default; sold phones are revealed
/// with the "Show sold phones" toggle.
class PhonesScreen extends ConsumerStatefulWidget {
  const PhonesScreen({super.key});

  @override
  ConsumerState<PhonesScreen> createState() => _PhonesScreenState();
}

class _PhonesScreenState extends ConsumerState<PhonesScreen> {
  final _search = TextEditingController();
  String _query = '';
  _PhonesFilter _filter = _PhonesFilter.all;
  bool _showSold = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      await ref.read(stockControllerProvider.notifier).refresh();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isWide = context.isWide;
    final productsAsync = ref.watch(stockControllerProvider);

    if (!productsAsync.hasValue) {
      if (productsAsync.hasError) {
        return ErrorState(
          title: l10n.somethingWentWrong,
          message: friendlyError(productsAsync.error!, l10n),
          onRetry: () => ref.invalidate(stockControllerProvider),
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

    final allPhones = productsAsync.requireValue
        .where((p) => p.isUnit && p.active)
        .toList();
    final inStockPhones = allPhones.where((p) => !p.isOutOfStock).toList();
    final soldPhones = allPhones.where((p) => p.isOutOfStock).toList();
    final stockValue = inStockPhones.fold<double>(
      0,
      (sum, p) => sum + (p.costPrice ?? 0) * p.qty,
    );
    final saleValue = allPhones.fold<double>(0, (sum, p) => sum + p.salePrice);

    final q = _query.trim().toLowerCase();
    final qNorm = normalizePhoneId(_query);
    final visible = allPhones.where((p) {
      if (!_showSold && p.isOutOfStock) return false;
      switch (_filter) {
        case _PhonesFilter.all:
          break;
        case _PhonesFilter.inStock:
          if (p.isOutOfStock) return false;
        case _PhonesFilter.sold:
          if (!p.isOutOfStock) return false;
      }
      if (q.isEmpty) return true;
      final name = p.name.toLowerCase();
      final brand = (p.brand ?? '').toLowerCase();
      final models = (p.compatibleModels ?? '').toLowerCase();
      if (name.contains(q) || brand.contains(q) || models.contains(q)) {
        return true;
      }
      if (qNorm.isEmpty) return false;
      return normalizePhoneId(p.imei).contains(qNorm) ||
          normalizePhoneId(p.imei2).contains(qNorm);
    }).toList();

    final kpis = <Widget>[
      V2KpiCard(
        title: l10n.phonesKpiInStock,
        value: '${inStockPhones.length}',
        compact: !isWide,
        icon: Icons.phone_iphone,
        tone: V2Tone.primary,
      ),
      V2KpiCard(
        title: l10n.phonesKpiStockValue,
        value: formatMoney(stockValue),
        compact: !isWide,
        icon: Icons.inventory_2_outlined,
      ),
      V2KpiCard(
        title: l10n.phonesKpiSold,
        value: '${soldPhones.length}',
        compact: !isWide,
        icon: Icons.sell_outlined,
        tone: V2Tone.success,
      ),
      V2KpiCard(
        title: l10n.phonesKpiSaleValue,
        value: formatMoney(saleValue),
        compact: !isWide,
        icon: Icons.payments_outlined,
      ),
    ];

    final header = V2PageHeader(
      title: l10n.phonesTitle,
      subtitle: l10n.phonesSubtitle,
      actions: [
        V2Button(
          label: l10n.addPhoneButton,
          icon: Icons.add,
          small: !isWide,
          onPressed: () => context.push('/phones/add'),
        ),
        V2Button(
          label: l10n.buyPhoneButton,
          icon: Icons.shopping_cart_checkout,
          variant: V2ButtonVariant.primary,
          small: !isWide,
          onPressed: () => context.push('/phones/buy'),
        ),
      ],
    );

    final filterPills = Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        FilterPill(
          label: l10n.phonesFilterAll,
          selected: _filter == _PhonesFilter.all,
          compact: !isWide,
          onTap: () => setState(() => _filter = _PhonesFilter.all),
        ),
        FilterPill(
          label: l10n.phonesFilterInStock,
          selected: _filter == _PhonesFilter.inStock,
          compact: !isWide,
          onTap: () => setState(() => _filter = _PhonesFilter.inStock),
        ),
        FilterPill(
          label: l10n.phonesFilterSold,
          selected: _filter == _PhonesFilter.sold,
          compact: !isWide,
          onTap: () => setState(() {
            _filter = _PhonesFilter.sold;
            _showSold = true;
          }),
        ),
        FilterPill(
          label: l10n.showSoldPhones,
          selected: _showSold,
          icon: _showSold ? Icons.visibility : Icons.visibility_outlined,
          compact: !isWide,
          onTap: () => setState(() {
            _showSold = !_showSold;
            if (!_showSold && _filter == _PhonesFilter.sold) {
              _filter = _PhonesFilter.all;
            }
          }),
        ),
      ],
    );

    final searchField = V2SearchField(
      controller: _search,
      hint: l10n.phonesSearchHint,
      onChanged: (v) => setState(() => _query = v),
    );

    final storage = ref.read(productImageStorageProvider);

    final listCard = V2Card(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.all(isWide ? 16 : 12),
            child: isWide
                ? Row(
                    children: [
                      Expanded(child: filterPills),
                      const SizedBox(width: 12),
                      SizedBox(width: 280, child: searchField),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      filterPills,
                      const SizedBox(height: 8),
                      searchField,
                    ],
                  ),
          ),
          Divider(height: 1, color: colors.outlineVariant),
          if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                allPhones.isEmpty ? l10n.phonesEmpty : l10n.phonesNoMatches,
                textAlign: TextAlign.center,
                style: context.texts.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else
            for (var i = 0; i < visible.length; i++) ...[
              if (i > 0) Divider(height: 1, color: colors.outlineVariant),
              _PhoneListRow(
                phone: visible[i],
                thumbUrl: storage.publicUrl(visible[i].thumbPath),
              ),
            ],
        ],
      ),
    );

    return Scaffold(
      backgroundColor: colors.surface,
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            isWide ? 16 : 12,
            isWide ? 16 : 12,
            isWide ? 16 : 12,
            isWide ? 16 : 24,
          ),
          children: [
            header,
            SizedBox(height: isWide ? 16 : 10),
            V2KpiGrid(desktopColumns: 4, firstFlex: 1, children: kpis),
            SizedBox(height: isWide ? 16 : 10),
            listCard,
          ],
        ),
      ),
    );
  }
}

class _PhoneListRow extends StatelessWidget {
  const _PhoneListRow({required this.phone, required this.thumbUrl});

  final Product phone;
  final String? thumbUrl;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isSold = phone.isOutOfStock;
    final subtitleParts = <String>[
      if ((phone.brand ?? '').trim().isNotEmpty) phone.brand!.trim(),
      if ((phone.compatibleModels ?? '').trim().isNotEmpty)
        phone.compatibleModels!.trim(),
      conditionLabel(l10n, phone.condition),
    ];
    final imeiLine = phoneImeiLine(phone);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.push('/phones/${phone.id}'),
        hoverColor: colors.surfaceContainerLow,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              V2Thumb(url: thumbUrl, icon: Icons.phone_iphone, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      phone.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleSmall,
                    ),
                    if (subtitleParts.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitleParts.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (imeiLine.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        imeiLine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ShopTheme.mono(
                          context,
                          size: 11,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    formatMoney(phone.salePrice),
                    style: context.texts.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  V2Chip(
                    label: isSold
                        ? l10n.phoneSoldBadge
                        : l10n.phoneInStockBadge,
                    tone: isSold ? V2Tone.neutral : V2Tone.success,
                    dense: true,
                    outlined: isSold,
                  ),
                ],
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: l10n.edit,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 34,
                  height: 34,
                ),
                icon: Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: colors.onSurfaceVariant,
                ),
                onPressed: () => context.push('/phones/${phone.id}/edit'),
              ),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
