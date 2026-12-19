import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/formatters.dart';
import '../../core/supabase_provider.dart';
import '../../l10n/gen/app_localizations.dart';

class ExportResult {
  const ExportResult({required this.empty, required this.saved});

  /// Nothing matched / no rows to write.
  final bool empty;

  /// True when a file was saved; false when the save dialog was cancelled.
  final bool saved;

  static const emptyResult = ExportResult(empty: true, saved: false);
  static const cancelled = ExportResult(empty: false, saved: false);
}

class ExportRepository {
  ExportRepository(this._client);

  final SupabaseClient _client;

  Future<List<List<dynamic>>> stockRows(AppLocalizations l10n) async {
    final results = await Future.wait<dynamic>([
      _client.from('categories').select('id, name'),
      _client
          .from('products')
          .select(
            'name, brand, condition, sale_price, qty, low_stock_threshold, '
            'shelf_location, notes, category_id, product_costs(cost_price)',
          )
          .order('name', ascending: true),
    ]);
    final categories = <String, String>{};
    for (final raw in results[0] as List) {
      final map = Map<String, dynamic>.from(raw as Map);
      categories[map['id'] as String] = (map['name'] as String?) ?? '';
    }
    final products = results[1] as List;
    if (products.isEmpty) return const [];

    final rows = <List<dynamic>>[
      [
        l10n.csvProduct,
        l10n.csvCategory,
        l10n.csvBrand,
        l10n.csvSellingPrice,
        l10n.csvBuyingPrice,
        l10n.csvStock,
        l10n.csvLowStockLevel,
        l10n.csvCondition,
        l10n.csvShelf,
        l10n.csvNotes,
      ],
    ];
    for (final raw in products) {
      final map = Map<String, dynamic>.from(raw as Map);
      final costs = map['product_costs'];
      double? cost;
      if (costs is Map && costs['cost_price'] != null) {
        cost = (costs['cost_price'] as num).toDouble();
      } else if (costs is List && costs.isNotEmpty) {
        final first = costs.first;
        if (first is Map && first['cost_price'] != null) {
          cost = (first['cost_price'] as num).toDouble();
        }
      }
      final price = (map['sale_price'] as num?)?.toDouble() ?? 0;
      rows.add([
        (map['name'] as String?) ?? '',
        categories[map['category_id'] as String?] ?? '',
        (map['brand'] as String?) ?? '',
        _numCsv(price),
        cost == null ? '' : _numCsv(cost),
        (map['qty'] as num?)?.toInt() ?? 0,
        (map['low_stock_threshold'] as num?)?.toInt() ?? 0,
        (map['condition'] as String?) ?? '',
        (map['shelf_location'] as String?) ?? '',
        (map['notes'] as String?) ?? '',
      ]);
    }
    return rows;
  }

  Future<List<List<dynamic>>> salesRows(
    AppLocalizations l10n, {
    required DateTime fromDate,
    required DateTime toDate,
  }) async {
    final from = DateTime.utc(
      fromDate.year,
      fromDate.month,
      fromDate.day,
    ).subtract(kShopUtcOffset);
    final to = DateTime.utc(
      toDate.year,
      toDate.month,
      toDate.day,
    ).add(const Duration(days: 1)).subtract(kShopUtcOffset);

    final rawSales = await _client
        .from('sales')
        .select(
          'id, created_at, total, voided, customer_name, customer_phone, '
          'payment_methods!sales_payment_method_id_fkey(name), '
          'sold_by_profile:profiles!sales_sold_by_fkey(full_name), '
          'sale_items(product_name, qty, unit_price)',
        )
        .gte('created_at', from.toIso8601String())
        .lt('created_at', to.toIso8601String())
        .order('created_at', ascending: true);
    final sales = rawSales as List;
    if (sales.isEmpty) return const [];

    final rows = <List<dynamic>>[
      [
        l10n.csvDate,
        l10n.csvTime,
        l10n.csvStaff,
        l10n.csvCustomer,
        l10n.csvPhone,
        l10n.csvPayment,
        l10n.csvProduct,
        l10n.csvQuantity,
        l10n.csvPrice,
        l10n.csvTotal,
        l10n.csvStatus,
      ],
    ];
    for (final raw in sales) {
      final map = Map<String, dynamic>.from(raw as Map);
      final createdAt = DateTime.parse(map['created_at'] as String);
      final method = map['payment_methods'];
      final staff = map['sold_by_profile'];
      final items = map['sale_items'];
      final status = (map['voided'] as bool?) == true
          ? l10n.csvCancelled
          : '';
      final itemList = items is List
          ? items.whereType<Map>().toList()
          : const <Map>[];
      if (itemList.isEmpty) {
        rows.add([
          formatShopDate(createdAt),
          formatShopTime(createdAt),
          staff is Map ? (staff['full_name'] as String?) ?? '' : '',
          (map['customer_name'] as String?) ?? '',
          (map['customer_phone'] as String?) ?? '',
          method is Map ? (method['name'] as String?) ?? '' : '',
          '',
          0,
          '',
          _numCsv((map['total'] as num?)?.toDouble() ?? 0),
          status,
        ]);
        continue;
      }
      for (final item in itemList) {
        final qty = (item['qty'] as num?)?.toInt() ?? 0;
        final price = (item['unit_price'] as num?)?.toDouble() ?? 0;
        rows.add([
          formatShopDate(createdAt),
          formatShopTime(createdAt),
          staff is Map ? (staff['full_name'] as String?) ?? '' : '',
          (map['customer_name'] as String?) ?? '',
          (map['customer_phone'] as String?) ?? '',
          method is Map ? (method['name'] as String?) ?? '' : '',
          (item['product_name'] as String?) ?? '',
          qty,
          _numCsv(price),
          _numCsv(qty * price),
          status,
        ]);
      }
    }
    return rows;
  }

  Future<List<List<dynamic>>> udhaarRows(AppLocalizations l10n) async {
    final raw = await _client
        .from('customer_balances')
        .select('name, phone, balance')
        .gt('balance', 0)
        .order('balance', ascending: false);
    final list = raw as List;
    if (list.isEmpty) return const [];
    final rows = <List<dynamic>>[
      [l10n.csvCustomer, l10n.csvPhone, l10n.csvOwed],
    ];
    for (final item in list) {
      final map = Map<String, dynamic>.from(item as Map);
      rows.add([
        (map['name'] as String?) ?? '',
        (map['phone'] as String?) ?? '',
        _numCsv((map['balance'] as num?)?.toDouble() ?? 0),
      ]);
    }
    return rows;
  }

  /// Writes rows as CSV via the platform save dialog.
  Future<bool> saveCsv({
    required String fileName,
    required List<List<dynamic>> rows,
  }) async {
    final csv = encodeCsv(rows);
    final uri = await FilePicker.saveFile(
      fileName: fileName,
      bytes: Uint8List.fromList(utf8.encode(csv)),
      mimeType: 'text/csv',
    );
    return uri != null;
  }
}

/// Encodes export rows as CSV with a UTF-8 byte-order mark (so Excel opens
/// Urdu product names correctly) and standard quoting for commas/quotes.
String encodeCsv(List<List<dynamic>> rows) => Csv(addBom: true).encode(rows);

String _numCsv(num value) {
  final d = value.toDouble();
  if (d == d.roundToDouble()) return d.toStringAsFixed(0);
  return d.toStringAsFixed(2);
}

final exportRepositoryProvider = Provider<ExportRepository>((ref) {
  return ExportRepository(ref.watch(supabaseProvider));
});
