import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors.dart';
import '../../core/supabase_provider.dart';
import '../../l10n/gen/app_localizations.dart';
import '../auth/auth_providers.dart';
import '../customers/customer_providers.dart';
import '../dashboard/dashboard_providers.dart';
import '../inventory/inventory_providers.dart';
import '../udhaar/udhaar_providers.dart';
import 'admin_sales_providers.dart';
import 'sales_providers.dart';

/// One line in a sale saved while the phone had no internet.
class QueuedSaleItem {
  const QueuedSaleItem({
    required this.productId,
    required this.productName,
    required this.qty,
    required this.unitPrice,
  });

  final String productId;
  final String productName;
  final int qty;
  final double unitPrice;

  Map<String, dynamic> toMap() => {
    'product_id': productId,
    'product_name': productName,
    'qty': qty,
    'unit_price': unitPrice,
  };

  factory QueuedSaleItem.fromMap(Map<String, dynamic> map) {
    return QueuedSaleItem(
      productId: (map['product_id'] as String?) ?? '',
      productName: (map['product_name'] as String?) ?? '',
      qty: (map['qty'] as num?)?.toInt() ?? 0,
      unitPrice: (map['unit_price'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// A sale waiting to sync (pending) or one the server refused (needsFixing).
class QueuedSale {
  const QueuedSale({
    required this.clientRef,
    required this.paymentMethodId,
    required this.paymentMethodName,
    required this.items,
    required this.createdAt,
    this.onCredit = false,
    this.customerId,
    this.customerName,
    this.customerPhone,
    this.note,
    this.nextReminderDate,
    this.reminderNote,
    this.downPayment = 0,
    this.downPaymentMethodId,
    this.emiMonths,
    this.emiFirstDue,
    this.status = queuedPending,
    this.error,
  });

  static const queuedPending = 'pending';
  static const queuedNeedsFixing = 'needs_fixing';

  final String clientRef;
  final String paymentMethodId;
  final String paymentMethodName;
  final List<QueuedSaleItem> items;
  final DateTime createdAt;
  final bool onCredit;
  final String? customerId;
  final String? customerName;
  final String? customerPhone;
  final String? note;
  final String? nextReminderDate;
  final String? reminderNote;
  final double downPayment;
  final String? downPaymentMethodId;
  final int? emiMonths;
  final String? emiFirstDue;
  final String status;
  final String? error;

  bool get needsFixing => status == queuedNeedsFixing;
  int get itemCount => items.fold(0, (sum, i) => sum + i.qty);
  double get total => items.fold(0.0, (sum, i) => sum + i.qty * i.unitPrice);
  String get title =>
      items.isEmpty ? '' : items.map((i) => i.productName).join(' + ');

  QueuedSale copyWith({String? status, String? error}) {
    return QueuedSale(
      clientRef: clientRef,
      paymentMethodId: paymentMethodId,
      paymentMethodName: paymentMethodName,
      items: items,
      createdAt: createdAt,
      onCredit: onCredit,
      customerId: customerId,
      customerName: customerName,
      customerPhone: customerPhone,
      note: note,
      nextReminderDate: nextReminderDate,
      reminderNote: reminderNote,
      downPayment: downPayment,
      downPaymentMethodId: downPaymentMethodId,
      emiMonths: emiMonths,
      emiFirstDue: emiFirstDue,
      status: status ?? this.status,
      error: error ?? this.error,
    );
  }

  Map<String, dynamic> toMap() => {
    'client_ref': clientRef,
    'payment_method_id': paymentMethodId,
    'payment_method_name': paymentMethodName,
    'items': items.map((i) => i.toMap()).toList(),
    'created_at': createdAt.toUtc().toIso8601String(),
    'on_credit': onCredit,
    'customer_id': customerId,
    'customer_name': customerName,
    'customer_phone': customerPhone,
    'note': note,
    'next_reminder_date': nextReminderDate,
    'reminder_note': reminderNote,
    'down_payment': downPayment,
    'down_payment_method_id': downPaymentMethodId,
    'emi_months': emiMonths,
    'emi_first_due': emiFirstDue,
    'status': status,
    'error': error,
  };

  factory QueuedSale.fromMap(Map<String, dynamic> map) {
    final rawItems = map['items'];
    return QueuedSale(
      clientRef: (map['client_ref'] as String?) ?? '',
      paymentMethodId: (map['payment_method_id'] as String?) ?? '',
      paymentMethodName: (map['payment_method_name'] as String?) ?? '',
      items: rawItems is List
          ? rawItems
                .whereType<Map>()
                .map(
                  (i) => QueuedSaleItem.fromMap(Map<String, dynamic>.from(i)),
                )
                .toList()
          : const [],
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '')?.toUtc() ??
          DateTime.now().toUtc(),
      onCredit: (map['on_credit'] as bool?) ?? false,
      customerId: map['customer_id'] as String?,
      customerName: map['customer_name'] as String?,
      customerPhone: map['customer_phone'] as String?,
      note: map['note'] as String?,
      nextReminderDate: map['next_reminder_date'] as String?,
      reminderNote: map['reminder_note'] as String?,
      downPayment: (map['down_payment'] as num?)?.toDouble() ?? 0,
      downPaymentMethodId: map['down_payment_method_id'] as String?,
      emiMonths: (map['emi_months'] as num?)?.toInt(),
      emiFirstDue: map['emi_first_due'] as String?,
      status: (map['status'] as String?) ?? queuedPending,
      error: map['error'] as String?,
    );
  }
}

/// Offline sales for the signed-in employee, saved on the device as JSON and
/// retried on connectivity change, app resume and every 30 seconds.
final offlineQueueProvider =
    AsyncNotifierProvider<OfflineQueueController, List<QueuedSale>>(
      OfflineQueueController.new,
    );

class OfflineQueueController extends AsyncNotifier<List<QueuedSale>> {
  static const _prefix = 'queued_sales_v1_';

  Timer? _timer;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  AppLifecycleListener? _lifecycle;
  String? _userId;
  bool _retrying = false;
  bool _disposed = false;

  @override
  Future<List<QueuedSale>> build() async {
    final client = ref.watch(supabaseProvider);
    final profile = ref.watch(authProfileProvider);
    _disposed = false;
    _retrying = false;
    _userId = profile?.id;
    _timer?.cancel();
    _connectivitySub?.cancel();
    _lifecycle?.dispose();
    _timer = null;
    _connectivitySub = null;
    _lifecycle = null;

    if (profile == null) return const [];

    final loaded = await _load();

    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      final list = state.value ?? const [];
      if (list.any((s) => !s.needsFixing)) unawaited(retryAll());
    });

    try {
      _connectivitySub = Connectivity().onConnectivityChanged.listen((
        results,
      ) {
        if (results.any((r) => r != ConnectivityResult.none)) {
          unawaited(retryAll());
        }
      });
    } catch (_) {
      // Connectivity events unavailable on this platform; timer still retries.
    }

    _lifecycle = AppLifecycleListener(onResume: () => unawaited(retryAll()));

    ref.onDispose(() {
      _disposed = true;
      _timer?.cancel();
      _timer = null;
      unawaited(_connectivitySub?.cancel());
      _connectivitySub = null;
      _lifecycle?.dispose();
      _lifecycle = null;
    });

    // Silence unused warning for client (used by ref reads in _call).
    assert(client == ref.read(supabaseProvider));
    return loaded;
  }

  String? get _key => _userId == null ? null : '$_prefix$_userId';

  Future<List<QueuedSale>> _load() async {
    final key = _key;
    if (key == null) return const [];
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((e) => QueuedSale.fromMap(Map<String, dynamic>.from(e)))
          .where((s) => s.clientRef.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _persist(List<QueuedSale> list) async {
    final key = _key;
    if (key == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(list.map((s) => s.toMap()).toList()));
  }

  Future<void> enqueue(QueuedSale sale) async {
    final current = state.value ?? const <QueuedSale>[];
    final next = [...current, sale];
    await _persist(next);
    if (_disposed) return;
    state = AsyncData(next);
  }

  Future<void> remove(String clientRef) async {
    final current = state.value ?? const <QueuedSale>[];
    final next = current.where((s) => s.clientRef != clientRef).toList();
    await _persist(next);
    if (_disposed) return;
    state = AsyncData(next);
  }

  Future<String?> _callServer(QueuedSale sale) async {
    await ref
        .read(salesRepositoryProvider)
        .recordSale(
          clientRef: sale.clientRef,
          paymentMethodId: sale.paymentMethodId,
          items: sale.items
              .map(
                (i) => {
                  'product_id': i.productId,
                  'qty': i.qty,
                  'unit_price': i.unitPrice,
                },
              )
              .toList(),
          customerId: sale.customerId,
          customerName: sale.customerName,
          customerPhone: sale.customerPhone,
          note: sale.note,
          nextReminderDate: sale.nextReminderDate,
          reminderNote: sale.reminderNote,
          downPayment: sale.downPayment,
          downPaymentMethodId: sale.downPaymentMethodId,
          emiMonths: sale.emiMonths,
          emiFirstDue: sale.emiFirstDue,
        );
    return null;
  }

  Future<void> _afterSaved() async {
    if (_disposed) return;
    final isAdmin = ref.read(authProfileProvider)?.isAdmin ?? false;
    try {
      await ref.read(mySalesControllerProvider.notifier).refresh();
    } catch (_) {}
    if (_disposed) return;
    try {
      await ref.read(stockControllerProvider.notifier).refresh();
    } catch (_) {}
    if (!isAdmin) return;
    try {
      await ref.read(dashboardControllerProvider.notifier).refresh();
      await ref.read(adminSalesControllerProvider.notifier).refresh();
      await ref.read(udhaarCustomersProvider.notifier).refresh();
      await ref.read(adminCustomersProvider.notifier).refresh();
    } catch (_) {}
  }

  /// Retries every pending (not "needs fixing") sale.
  Future<void> retryAll() async {
    if (_disposed || _retrying || _userId == null) return;
    final current = state.value;
    if (current == null || current.isEmpty) return;
    if (!current.any((s) => !s.needsFixing)) return;

    _retrying = true;
    try {
      final next = [...current];
      var changed = false;
      var savedAny = false;
      for (final sale in current) {
        if (sale.needsFixing) continue;
        try {
          await _callServer(sale);
          next.removeWhere((s) => s.clientRef == sale.clientRef);
          changed = true;
          savedAny = true;
        } catch (e) {
          if (isNetworkFailure(e)) {
            // Still offline; keep it waiting.
            continue;
          }
          final message = e is PostgrestException
              ? e.message
              : e.toString();
          final i = next.indexWhere((s) => s.clientRef == sale.clientRef);
          if (i >= 0) {
            next[i] = next[i].copyWith(
              status: QueuedSale.queuedNeedsFixing,
              error: message,
            );
            changed = true;
          }
        }
      }
      if (changed && !_disposed) {
        try {
          await _persist(next);
        } catch (_) {}
        if (!_disposed) state = AsyncData(next);
      }
      if (savedAny) await _afterSaved();
    } finally {
      _retrying = false;
    }
  }

  /// Manual "Try now" for one queued sale (pending or needs fixing).
  Future<void> retryOne(String clientRef) async {
    if (_disposed || _retrying) return;
    final current = state.value;
    if (current == null) return;
    final i = current.indexWhere((s) => s.clientRef == clientRef);
    if (i < 0) return;

    _retrying = true;
    try {
      final sale = current[i];
      try {
        await _callServer(sale);
        final next = [...current]..removeAt(i);
        try {
          await _persist(next);
        } catch (_) {}
        if (_disposed) return;
        state = AsyncData(next);
        await _afterSaved();
      } catch (e) {
        if (isNetworkFailure(e)) return;
        final message = e is PostgrestException ? e.message : e.toString();
        final next = [...current];
        next[i] = sale.copyWith(
          status: QueuedSale.queuedNeedsFixing,
          error: message,
        );
        try {
          await _persist(next);
        } catch (_) {}
        if (!_disposed) state = AsyncData(next);
      }
    } finally {
      _retrying = false;
    }
  }
}

/// Plain-English message for a sale the server refused while syncing.
String queuedSaleErrorText(String? raw, AppLocalizations l10n) {
  final m = (raw ?? '').trim();
  final lower = m.toLowerCase();
  const stockPrefix = 'insufficient stock for ';
  if (lower.startsWith(stockPrefix)) {
    final name = m.substring(stockPrefix.length).trim();
    return l10n.notEnoughStockSimple(name);
  }
  if (lower.contains('product not found or inactive')) {
    return l10n.productUnavailable;
  }
  if (lower.contains('sale needs at least one item')) return l10n.cartEmpty;
  if (lower.contains('saved customer for udhaar')) {
    return l10n.udhaarNeedsCustomer;
  }
  if (lower.contains('emi payments')) {
    return l10n.emiVoidBlocked;
  }
  if (lower.contains('not allowed') ||
      m.isEmpty ||
      m.contains('Exception') ||
      m.contains('Postgrest') ||
      lower.contains('pgrst')) {
    return l10n.somethingWentWrong;
  }
  return m;
}
