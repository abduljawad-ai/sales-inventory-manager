import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/page_header.dart';
import '../../shared/widgets/theme_toggle_button.dart';
import 'export_repository.dart';

/// Export (admin): Stock CSV, Sales CSV for a date range, Udhaar CSV.
class ExportScreen extends ConsumerStatefulWidget {
  const ExportScreen({super.key});

  @override
  ConsumerState<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends ConsumerState<ExportScreen> {
  DateTime _from = DateTime.now();
  DateTime _to = DateTime.now();
  String? _busyKey;
  String? _dateError;

  String _fmtDate(DateTime d) =>
      DateFormat('d MMM yyyy', 'en_US').format(d);

  String _fileDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate({required bool from}) async {
    final now = DateTime.now();
    final initial = from ? _from : _to;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (from) {
        _from = picked;
      } else {
        _to = picked;
      }
      _dateError = null;
    });
  }

  Future<void> _export(
    String key,
    Future<List<List<dynamic>>> Function() buildRows,
    String fileName,
  ) async {
    if (_busyKey != null) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _busyKey = key);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final rows = await buildRows();
      if (rows.isEmpty) {
        if (mounted) setState(() => _busyKey = null);
        messenger?.showSnackBar(SnackBar(content: Text(l10n.exportEmpty)));
        return;
      }
      final saved = await ref
          .read(exportRepositoryProvider)
          .saveCsv(fileName: fileName, rows: rows);
      if (mounted) setState(() => _busyKey = null);
      if (saved) {
        messenger?.showSnackBar(SnackBar(content: Text(l10n.exportReady)));
      }
    } catch (e) {
      if (mounted) setState(() => _busyKey = null);
      messenger?.showSnackBar(SnackBar(content: Text(l10n.exportFailed)));
    }
  }

  Future<void> _exportSales() async {
    if (_to.isBefore(DateTime(_from.year, _from.month, _from.day))) {
      setState(() => _dateError = AppLocalizations.of(context).exportDateInvalid);
      return;
    }
    setState(() => _dateError = null);
    final l10n = AppLocalizations.of(context);
    await _export(
      'sales',
      () => ref
          .read(exportRepositoryProvider)
          .salesRows(l10n, fromDate: _from, toDate: _to),
      'shopstock-sales-${_fileDate(_from)}_${_fileDate(_to)}.csv',
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    
    Widget card({
      required String key,
      required IconData icon,
      required String title,
      required String help,
      required VoidCallback onExport,
      Widget? extra,
    }) {
      final busy = _busyKey == key;
      return Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(ShopTokens.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(
                        ShopTokens.radiusControl,
                      ),
                    ),
                    child: Icon(icon, size: 20, color: colors.primary),
                  ),
                  const SizedBox(width: ShopTokens.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: context.texts.titleMedium),
                        const SizedBox(height: 2),
                        Text(
                          help,
                          style: context.texts.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (extra != null) ...[
                const SizedBox(height: ShopTokens.md),
                extra,
              ],
              const SizedBox(height: ShopTokens.md),
              SizedBox(
                height: ShopTokens.tapTarget,
                child: OutlinedButton.icon(
                  onPressed: _busyKey != null ? null : onExport,
                  icon: busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download_outlined, size: 20),
                  label: Text(busy ? l10n.exporting : l10n.exportButton),
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget dateField({required String label, required DateTime value, required bool from}) {
      return InkWell(
        borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
        onTap: _busyKey != null ? null : () => _pickDate(from: from),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
          ),
          child: Text(
            _fmtDate(value),
            style: context.texts.bodyMedium,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: colors.surface,
      body: Column(
        children: [
          ContextualHeader(
            title: l10n.exportTitle,
            backLabel: l10n.backLabel,
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/more');
              }
            },
            trailing: const ThemeToggleButton(compact: true),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(ShopTokens.md),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 860),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.exportSubtitle,
                          style: context.texts.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: ShopTokens.lg),
                        card(
                          key: 'stock',
                          icon: Icons.inventory_2_outlined,
                          title: l10n.exportStockCsv,
                          help: l10n.exportStockHelp,
                          onExport: () {
                            final inner = AppLocalizations.of(context);
                            _export(
                              'stock',
                              () => ref
                                  .read(exportRepositoryProvider)
                                  .stockRows(inner),
                              'shopstock-stock-${_fileDate(DateTime.now())}.csv',
                            );
                          },
                        ),
                        const SizedBox(height: ShopTokens.md),
                        card(
                          key: 'sales',
                          icon: Icons.receipt_long_outlined,
                          title: l10n.exportSalesCsv,
                          help: l10n.exportSalesHelp,
                          extra: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              dateField(
                                label: l10n.dateFromLabel,
                                value: _from,
                                from: true,
                              ),
                              const SizedBox(height: ShopTokens.sm),
                              dateField(
                                label: l10n.dateToLabel,
                                value: _to,
                                from: false,
                              ),
                              if (_dateError != null) ...[
                                const SizedBox(height: ShopTokens.xs),
                                Text(
                                  _dateError!,
                                  style: context.texts.bodySmall?.copyWith(
                                    color: colors.error,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          onExport: _exportSales,
                        ),
                        const SizedBox(height: ShopTokens.md),
                        card(
                          key: 'udhaar',
                          icon: Icons.account_balance_wallet_outlined,
                          title: l10n.exportUdhaarCsv,
                          help: l10n.exportUdhaarHelp,
                          onExport: () {
                            final inner = AppLocalizations.of(context);
                            _export(
                              'udhaar',
                              () => ref
                                  .read(exportRepositoryProvider)
                                  .udhaarRows(inner),
                              'shopstock-udhaar-${_fileDate(DateTime.now())}.csv',
                            );
                          },
                        ),
                      ],
                    ),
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
