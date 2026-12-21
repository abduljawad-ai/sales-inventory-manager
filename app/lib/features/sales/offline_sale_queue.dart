import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors.dart';
import '../../core/offline_cache.dart';
import '../../core/supabase_provider.dart';
import '../../l10n/gen/app_localizations.dart';
import '../auth/auth_providers.dart';
import '../customers/customer_providers.dart';
import '../dashboard/dashboard_providers.dart';
import '../installments/installment_providers.dart';
import '../inventory/inventory_providers.dart';
import '../reports/reports_providers.dart';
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
    this.installmentAmounts,
    this.legacyEmi = false,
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
  final List<double>? installmentAmounts;

  /// True for a sale migrated from the old Udhaar + EMI toggle. On replay it
  /// is converted to an Installment sale using the seeded method.
  final bool legacyEmi;
  final String status;
  final String? error;

  bool get needsFixing => status == queuedNeedsFixing;
  int get itemCount => items.fold(0, (sum, i) => sum + i.qty);
  double get total => items.fold(0.0, (sum, i) => sum + i.qty * i.unitPrice);
  String get title =>
      items.isEmpty ? '' : items.map((i) => i.productName).join(' + ');

  QueuedSale copyWith({
    String? paymentMethodId,
    String? paymentMethodName,
    String? status,
    String? error,
    bool? legacyEmi,
  }) {
    return QueuedSale(
      clientRef: clientRef,
      paymentMethodId: paymentMethodId ?? this.paymentMethodId,
      paymentMethodName: paymentMethodName ?? this.paymentMethodName,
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
      installmentAmounts: installmentAmounts,
      legacyEmi: legacyEmi ?? this.legacyEmi,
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
    'installment_amounts': installmentAmounts,
    'legacy_emi': legacyEmi,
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
      installmentAmounts: switch (map['installment_amounts']) {
        final List raw => raw
            .whereType<num>()
            .map((v) => v.toDouble())
            .toList(),
        _ => null,
      },
      legacyEmi: (map['legacy_emi'] as bool?) ?? false,
      status: (map['status'] as String?) ?? queuedPending,
      error: map['error'] as String?,
    );
  }
}

/// A customer payment waiting to sync or refused by the server.
class QueuedPayment {
  const QueuedPayment({
    required this.clientRef,
    required this.customerId,
    required this.amount,
    required this.paymentMethodId,
    required this.paymentMethodName,
    required this.createdAt,
    this.customerName,
    this.paidDate,
    this.note,
    this.status = QueuedSale.queuedPending,
    this.error,
  });

  final String clientRef;
  final String customerId;
  final String? customerName;
  final double amount;
  final String paymentMethodId;
  final String paymentMethodName;

  /// ISO date (yyyy-MM-dd); defaults to the day it was queued on replay.
  final String? paidDate;
  final String? note;
  final DateTime createdAt;
  final String status;
  final String? error;

  bool get needsFixing => status == QueuedSale.queuedNeedsFixing;

  QueuedPayment copyWith({String? status, String? error}) {
    return QueuedPayment(
      clientRef: clientRef,
      customerId: customerId,
      customerName: customerName,
      amount: amount,
      paymentMethodId: paymentMethodId,
      paymentMethodName: paymentMethodName,
      paidDate: paidDate,
      note: note,
      createdAt: createdAt,
      status: status ?? this.status,
      error: error ?? this.error,
    );
  }

  Map<String, dynamic> toMap() => {
    'client_ref': clientRef,
    'customer_id': customerId,
    'customer_name': customerName,
    'amount': amount,
    'payment_method_id': paymentMethodId,
    'payment_method_name': paymentMethodName,
    'paid_date': paidDate,
    'note': note,
    'created_at': createdAt.toUtc().toIso8601String(),
    'status': status,
    'error': error,
  };

  factory QueuedPayment.fromMap(Map<String, dynamic> map) {
    return QueuedPayment(
      clientRef: (map['client_ref'] as String?) ?? '',
      customerId: (map['customer_id'] as String?) ?? '',
      customerName: map['customer_name'] as String?,
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      paymentMethodId: (map['payment_method_id'] as String?) ?? '',
      paymentMethodName: (map['payment_method_name'] as String?) ?? '',
      paidDate: map['paid_date'] as String?,
      note: map['note'] as String?,
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '')?.toUtc() ??
          DateTime.now().toUtc(),
      status: (map['status'] as String?) ?? QueuedSale.queuedPending,
      error: map['error'] as String?,
    );
  }
}

enum OutboxKind { sale, payment }

/// Flat view of one outbox entry for lists and the pending queue sheet.
class OutboxEntry {
  const OutboxEntry({
    required this.kind,
    required this.clientRef,
    required this.createdAt,
    required this.status,
    required this.amount,
    required this.title,
    this.subtitle,
    this.error,
    this.sale,
    this.payment,
  });

  final OutboxKind kind;
  final String clientRef;
  final DateTime createdAt;
  final String status;
  final double amount;
  final String title;
  final String? subtitle;
  final String? error;
  final QueuedSale? sale;
  final QueuedPayment? payment;

  bool get needsFixing => status == QueuedSale.queuedNeedsFixing;
  bool get isSale => kind == OutboxKind.sale;
  bool get isPayment => kind == OutboxKind.payment;
}

class OutboxState {
  const OutboxState({this.sales = const [], this.payments = const []});

  static const empty = OutboxState();

  final List<QueuedSale> sales;
  final List<QueuedPayment> payments;

  bool get isEmpty => sales.isEmpty && payments.isEmpty;
  bool get isNotEmpty => !isEmpty;
  int get pendingCount =>
      sales.where((s) => !s.needsFixing).length +
      payments.where((p) => !p.needsFixing).length;
  int get needsFixingCount =>
      sales.where((s) => s.needsFixing).length +
      payments.where((p) => p.needsFixing).length;
  int get totalCount => sales.length + payments.length;
  bool get hasPending => pendingCount > 0;

  /// Oldest first, so offline sales/payments sync in the order they were made.
  List<OutboxEntry> get entries {
    final list = <OutboxEntry>[
      for (final s in sales)
        OutboxEntry(
          kind: OutboxKind.sale,
          clientRef: s.clientRef,
          createdAt: s.createdAt,
          status: s.status,
          amount: s.total,
          title: s.title,
          subtitle: s.customerName,
          error: s.error,
          sale: s,
        ),
      for (final p in payments)
        OutboxEntry(
          kind: OutboxKind.payment,
          clientRef: p.clientRef,
          createdAt: p.createdAt,
          status: p.status,
          amount: p.amount,
          title: p.customerName ?? '',
          subtitle: p.paymentMethodName,
          error: p.error,
          payment: p,
        ),
    ];
    list.sort((a, b) {
      final byDate = a.createdAt.compareTo(b.createdAt);
      if (byDate != 0) return byDate;
      return a.clientRef.compareTo(b.clientRef);
    });
    return list;
  }

  OutboxState copyWith({List<QueuedSale>? sales, List<QueuedPayment>? payments}) {
    return OutboxState(
      sales: sales ?? this.sales,
      payments: payments ?? this.payments,
    );
  }
}

/// Offline sales and payments for the signed-in user, saved as JSON on the
/// device and retried on connectivity change, app resume and every 30 seconds.
final offlineOutboxProvider =
    AsyncNotifierProvider<OfflineOutboxController, OutboxState>(
      OfflineOutboxController.new,
    );

class OfflineOutboxController extends AsyncNotifier<OutboxState> {
  Timer? _timer;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  AppLifecycleListener? _lifecycle;
  String? _userId;
  bool _flushing = false;
  bool _rerun = false;
  bool _disposed = false;
  Future<OutboxState>? _loading;

  String? get _key => _userId == null ? null : '${OfflineCacheStore.outboxPrefix}$_userId';
  String? get _legacyKey =>
      _userId == null ? null : '${OfflineCacheStore.legacyOutboxPrefix}$_userId';

  @override
  Future<OutboxState> build() {
    final loading = _build();
    _loading = loading;
    return loading;
  }

  Future<OutboxState> _build() async {
    final profile = ref.watch(authProfileProvider);
    _disposed = false;
    _flushing = false;
    _rerun = false;
    _userId = profile?.id;
    _timer?.cancel();
    _connectivitySub?.cancel();
    _lifecycle?.dispose();
    _timer = null;
    _connectivitySub = null;
    _lifecycle = null;

    if (profile == null) return OutboxState.empty;

    final loaded = await _load();

    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      final list = state.value ?? OutboxState.empty;
      if (list.hasPending) unawaited(retryAll());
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

    return loaded;
  }

  /// Waits for the initial disk load so a submit made before the provider is
  /// first watched cannot overwrite saved entries.
  Future<OutboxState> _currentState() async {
    final value = state.value;
    if (value != null) return value;
    final loading = _loading;
    if (loading != null) {
      try {
        final loaded = await loading;
        if (!_disposed) state = AsyncData(loaded);
        return loaded;
      } catch (_) {}
    }
    return state.value ?? OutboxState.empty;
  }

  Future<OutboxState> _load() async {
    final userId = _userId;
    if (userId == null) return OutboxState.empty;
    try {
      final prefs = await SharedPreferences.getInstance();
      var sales = <QueuedSale>[];
      var payments = <QueuedPayment>[];
      final outboxKey = _key!;
      final raw = prefs.getString(outboxKey);
      if (raw != null && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map && (decoded['v'] as num?)?.toInt() == 1) {
            final rawSales = decoded['sales'];
            if (rawSales is List) {
              sales = rawSales
                  .whereType<Map>()
                  .map(
                    (m) => QueuedSale.fromMap(Map<String, dynamic>.from(m)),
                  )
                  .where((s) => s.clientRef.isNotEmpty)
                  .toList();
            }
            final rawPayments = decoded['payments'];
            if (rawPayments is List) {
              payments = rawPayments
                  .whereType<Map>()
                  .map(
                    (m) => QueuedPayment.fromMap(Map<String, dynamic>.from(m)),
                  )
                  .where((p) => p.clientRef.isNotEmpty)
                  .toList();
            }
          }
        } catch (_) {
          // Corrupt outbox: treat as empty rather than crash on startup.
        }
      }

      // One-time migration from the old sales-only queue key.
      var migrated = false;
      final legacyRaw = prefs.getString(_legacyKey!);
      if (legacyRaw != null && legacyRaw.isNotEmpty) {
        try {
          final decoded = jsonDecode(legacyRaw);
          if (decoded is List) {
            final known = {for (final s in sales) s.clientRef};
            for (final rawSale in decoded) {
              if (rawSale is! Map) continue;
              var sale = QueuedSale.fromMap(
                Map<String, dynamic>.from(rawSale),
              );
              if (sale.clientRef.isEmpty || !known.add(sale.clientRef)) {
                continue;
              }
              if ((sale.emiMonths ?? 0) > 0 &&
                  (sale.installmentAmounts == null ||
                      sale.installmentAmounts!.isEmpty)) {
                sale = sale.copyWith(legacyEmi: true);
              }
              sales.add(sale);
            }
            migrated = true;
          } else {
            migrated = true;
          }
        } catch (_) {
          // Leave the legacy key for now if it could not be decoded.
        }
        if (migrated) await prefs.remove(_legacyKey!);
      }

      final stateNow = OutboxState(sales: sales, payments: payments);
      if (migrated) {
        try {
          await _persist(stateNow);
        } catch (_) {}
      }
      return stateNow;
    } catch (_) {
      return OutboxState.empty;
    }
  }

  Future<void> _persist(OutboxState next) async {
    final key = _key;
    if (key == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      key,
      jsonEncode({
        'v': 1,
        'sales': next.sales.map((s) => s.toMap()).toList(),
        'payments': next.payments.map((p) => p.toMap()).toList(),
      }),
    );
  }

  Future<void> _save(OutboxState next) async {
    try {
      await _persist(next);
    } catch (_) {}
    if (_disposed) return;
    state = AsyncData(next);
  }

  /// Adds a sale as Pending and tries to sync it in the background.
  Future<void> enqueue(QueuedSale sale) async {
    final current = await _currentState();
    final next = current.copyWith(sales: [...current.sales, sale]);
    await _save(next);
    unawaited(retryAll());
  }

  /// Adds a customer payment as Pending and tries to sync it in the background.
  Future<void> enqueuePayment(QueuedPayment payment) async {
    final current = await _currentState();
    final next = current.copyWith(payments: [...current.payments, payment]);
    await _save(next);
    unawaited(retryAll());
  }

  Future<void> remove(String clientRef) async {
    final current = await _currentState();
    final next = OutboxState(
      sales: current.sales.where((s) => s.clientRef != clientRef).toList(),
      payments: current.payments
          .where((p) => p.clientRef != clientRef)
          .toList(),
    );
    await _save(next);
  }

  Future<void> retryAll() async {
    if (_disposed || _userId == null) return;
    if (_flushing) {
      _rerun = true;
      return;
    }
    final current = await _currentState();
    if (current.isEmpty) return;
    if (!current.hasPending) return;

    _flushing = true;
    try {
      do {
        _rerun = false;
        final working = state.value ?? OutboxState.empty;
        var changed = false;
        var savedAny = false;
        final entries = working.entries;
        for (final entry in entries) {
          if (entry.needsFixing) continue;
          try {
            if (entry.kind == OutboxKind.sale) {
              await _callSale(entry.sale!);
            } else {
              await _callPayment(entry.payment!);
            }
            // Remove from the working copy kept in state.
            final latest = state.value ?? working;
            await _save(
              OutboxState(
                sales: latest.sales
                    .where((s) => s.clientRef != entry.clientRef)
                    .toList(),
                payments: latest.payments
                    .where((p) => p.clientRef != entry.clientRef)
                    .toList(),
              ),
            );
            changed = true;
            savedAny = true;
          } catch (e) {
            if (isNetworkFailure(e)) {
              // Still offline: stop flushing and keep everything Pending.
              break;
            }
            final message = _errorMessage(e);
            final latest = state.value ?? working;
            await _save(
              OutboxState(
                sales: [
                  for (final s in latest.sales)
                    if (s.clientRef == entry.clientRef &&
                        entry.kind == OutboxKind.sale)
                      s.copyWith(
                        status: QueuedSale.queuedNeedsFixing,
                        error: message,
                      )
                    else
                      s,
                ],
                payments: [
                  for (final p in latest.payments)
                    if (p.clientRef == entry.clientRef &&
                        entry.kind == OutboxKind.payment)
                      p.copyWith(
                        status: QueuedSale.queuedNeedsFixing,
                        error: message,
                      )
                    else
                      p,
                ],
              ),
            );
            changed = true;
          }
        }
        if (savedAny) await _afterSaved();
        // If something was enqueued while we were flushing, run once more.
        if (_rerun && !_disposed) continue;
        if (changed) {
          if (!_disposed) state = AsyncData(state.value ?? working);
        }
        break;
      } while (!_disposed && _rerun);
    } finally {
      _flushing = false;
    }
  }

  /// Manual "Try now" for one queued item (pending or needs fixing).
  Future<void> retryOne(String clientRef) async {
    if (_disposed || _userId == null) return;
    final current = state.value;
    if (current == null) return;
    QueuedSale? sale;
    for (final s in current.sales) {
      if (s.clientRef == clientRef) {
        sale = s;
        break;
      }
    }
    QueuedPayment? payment;
    for (final p in current.payments) {
      if (p.clientRef == clientRef) {
        payment = p;
        break;
      }
    }
    if (sale == null && payment == null) return;
    final flushing = _flushing;
    _flushing = true;
    try {
      try {
        if (sale != null) {
          await _callSale(sale);
        } else {
          await _callPayment(payment!);
        }
        final latest = state.value ?? current;
        await _save(
          OutboxState(
            sales: latest.sales
                .where((s) => s.clientRef != clientRef)
                .toList(),
            payments: latest.payments
                .where((p) => p.clientRef != clientRef)
                .toList(),
          ),
        );
        await _afterSaved();
      } catch (e) {
        if (isNetworkFailure(e)) return;
        final message = _errorMessage(e);
        final latest = state.value ?? current;
        await _save(
          OutboxState(
            sales: [
              for (final s in latest.sales)
                if (s.clientRef == clientRef)
                  s.copyWith(
                    status: QueuedSale.queuedNeedsFixing,
                    error: message,
                  )
                else
                  s,
            ],
            payments: [
              for (final p in latest.payments)
                if (p.clientRef == clientRef)
                  p.copyWith(
                    status: QueuedSale.queuedNeedsFixing,
                    error: message,
                  )
                else
                  p,
            ],
          ),
        );
      }
    } finally {
      _flushing = flushing;
    }
  }

  String _errorMessage(Object e) {
    if (e is PostgrestException) {
      final m = e.message.trim();
      if (m.isNotEmpty) return m;
    }
    if (e is FunctionException) {
      final details = e.details;
      if (details is Map && details['error'] is String) {
        return (details['error'] as String).trim();
      }
      if (details is String && details.trim().isNotEmpty) {
        return details.trim();
      }
    }
    return e.toString();
  }

  Future<String> _installmentMethodId() async {
    return ref.read(legacyInstallmentMethodProvider)();
  }

  Future<void> _callSale(QueuedSale sale) async {
    var methodId = sale.paymentMethodId;
    if (sale.legacyEmi) {
      methodId = await _installmentMethodId();
    }
    await ref
        .read(salesRepositoryProvider)
        .recordSale(
          clientRef: sale.clientRef,
          paymentMethodId: methodId,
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
          installmentAmounts: sale.installmentAmounts,
        );
  }

  Future<void> _callPayment(QueuedPayment payment) async {
    await ref
        .read(udhaarRepositoryProvider)
        .recordCustomerPayment(
          clientRef: payment.clientRef,
          customerId: payment.customerId,
          amount: payment.amount,
          paymentMethodId: payment.paymentMethodId,
          note: payment.note,
          paidDate: payment.paidDate,
        );
  }

  Future<void> _afterSaved() async {
    if (_disposed) return;
    await ref.read(outboxAfterSyncProvider)();
  }
}

/// Resolves the seeded Installment payment method id when replaying a sale
/// migrated from the old Udhaar + EMI toggle. Overridden in tests.
typedef InstallmentMethodResolver = Future<String> Function();

final legacyInstallmentMethodProvider = Provider<InstallmentMethodResolver>((
  ref,
) {
  final client = ref.watch(supabaseProvider);
  return () async {
    final row = await client
        .from('payment_methods')
        .select('id')
        .eq('is_installment', true)
        .limit(1)
        .maybeSingle();
    final id = row?['id'] as String?;
    if (id == null || id.isEmpty) {
      throw Exception('Installment payment method was not found.');
    }
    return id;
  };
});

/// Refreshes the affected live lists after queued items reach the server,
/// refreshing their saved snapshots too. Overridden in tests.
final outboxAfterSyncProvider = Provider<Future<void> Function()>((ref) {
  return () async {
    final isAdmin = ref.read(authProfileProvider)?.isAdmin ?? false;

    Future<void> safe(Future<void> Function() action) async {
      try {
        await action();
      } catch (_) {}
    }

    await safe(() => ref.read(mySalesControllerProvider.notifier).refresh());
    await safe(() => ref.read(stockControllerProvider.notifier).refresh());
    if (!isAdmin) {
      try {
        ref.invalidate(paymentMethodsProvider);
      } catch (_) {}
      return;
    }
    await safe(
      () => ref.read(dashboardControllerProvider.notifier).refresh(),
    );
    await safe(
      () => ref.read(adminSalesControllerProvider.notifier).refresh(),
    );
    await safe(() => ref.read(udhaarCustomersProvider.notifier).refresh());
    await safe(
      () => ref.read(adminCustomersProvider.notifier).refresh(),
    );
    await safe(
      () => ref.read(installmentsListProvider.notifier).refresh(),
    );
    await safe(
      () => ref.read(reportsControllerProvider.notifier).refresh(),
    );
  };
});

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

/// Plain-English message for a payment the server refused while syncing.
String queuedPaymentErrorText(String? raw, AppLocalizations l10n) {
  final m = (raw ?? '').trim();
  final lower = m.toLowerCase();
  if (lower.contains('amount') && lower.contains('greater')) {
    return m.contains('balance') || lower.contains('owed')
        ? l10n.udhaarAmountTooBig
        : m;
  }
  if (m.isEmpty ||
      m.contains('Exception') ||
      m.contains('Postgrest') ||
      lower.contains('pgrst') ||
      lower.contains('not allowed')) {
    return l10n.somethingWentWrong;
  }
  return m;
}
