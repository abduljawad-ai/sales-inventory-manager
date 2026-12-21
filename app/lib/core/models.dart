import 'formatters.dart';

enum TrackMode { quantity, unit }

enum UserRole { admin, employee }

/// A row of `profiles`.
class AppProfile {
  const AppProfile({
    required this.id,
    required this.fullName,
    required this.role,
    required this.active,
    this.username,
  });

  final String id;
  final String fullName;
  final UserRole role;
  final bool active;
  final String? username;

  bool get isAdmin => role == UserRole.admin;

  factory AppProfile.fromMap(Map<String, dynamic> map) {
    return AppProfile(
      id: map['id'] as String,
      fullName: (map['full_name'] as String?) ?? '',
      role: (map['role'] as String?) == 'admin'
          ? UserRole.admin
          : UserRole.employee,
      active: (map['active'] as bool?) ?? false,
      username: map['username'] as String?,
    );
  }
}

/// A row of `categories`.
class Category {
  const Category({
    required this.id,
    required this.name,
    this.sortOrder = 0,
    this.active = true,
  });

  final String id;
  final String name;
  final int sortOrder;
  final bool active;

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] as String,
      name: map['name'] as String,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
      active: (map['active'] as bool?) ?? true,
    );
  }
}

/// A row of `stock_movements` (admin only).
class StockMovement {
  const StockMovement({
    required this.id,
    required this.delta,
    required this.qtyAfter,
    required this.reason,
    this.note,
    required this.createdAt,
  });

  final int id;
  final int delta;
  final int qtyAfter;
  final String reason;
  final String? note;
  final DateTime createdAt;

  bool get isIncrease => delta > 0;

  factory StockMovement.fromMap(Map<String, dynamic> map) {
    return StockMovement(
      id: (map['id'] as num).toInt(),
      delta: (map['delta'] as num).toInt(),
      qtyAfter: (map['qty_after'] as num).toInt(),
      reason: (map['reason'] as String?) ?? '',
      note: map['note'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}

/// Product plus the admin-only fields shown on the detail screen.
class ProductDetail {
  const ProductDetail({
    required this.product,
    this.costPrice,
    required this.movements,
  });

  final Product product;
  final double? costPrice;
  final List<StockMovement> movements;
}

/// A row of `payment_methods`.
class PaymentMethod {
  const PaymentMethod({
    required this.id,
    required this.name,
    this.sortOrder = 0,
    this.active = true,
    this.isCredit = false,
    this.isInstallment = false,
  });

  final String id;
  final String name;
  final int sortOrder;
  final bool active;
  final bool isCredit;
  final bool isInstallment;

  factory PaymentMethod.fromMap(Map<String, dynamic> map) {
    return PaymentMethod(
      id: map['id'] as String,
      name: map['name'] as String,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
      active: (map['active'] as bool?) ?? true,
      isCredit: (map['is_credit'] as bool?) ?? false,
      isInstallment: (map['is_installment'] as bool?) ?? false,
    );
  }
}

/// Single row of `shop_settings`.
class ShopSettings {
  const ShopSettings({
    required this.shopName,
    required this.defaultLowStock,
    this.latestVersion,
    this.minVersion,
    this.androidUrl,
    this.windowsUrl,
  });

  final String shopName;
  final int defaultLowStock;
  final String? latestVersion;
  final String? minVersion;
  final String? androidUrl;
  final String? windowsUrl;

  factory ShopSettings.fromMap(Map<String, dynamic> map) {
    String? text(String key) {
      final v = (map[key] as String?)?.trim();
      return (v == null || v.isEmpty) ? null : v;
    }

    return ShopSettings(
      shopName: ((map['shop_name'] as String?) ?? '').trim(),
      defaultLowStock: (map['default_low_stock'] as num?)?.toInt() ?? 2,
      latestVersion: text('latest_version'),
      minVersion: text('min_version'),
      androidUrl: text('android_url'),
      windowsUrl: text('windows_url'),
    );
  }
}

/// One line on a sale (employee read-only view).
class SaleLine {
  const SaleLine({
    required this.productName,
    required this.qty,
    required this.unitPrice,
    this.listPrice,
    this.thumbPath,
    this.unitCost,
    this.productId,
    this.trackMode,
    this.imei,
    this.imei2,
  });

  final String productName;
  final int qty;
  final double unitPrice;
  final double? listPrice;

  /// Thumbnail path embedded from `products(thumb_path)` (optional).
  final String? thumbPath;

  /// Buying price (admin only; RLS omits `sale_item_costs` for employees).
  final double? unitCost;

  /// Product link for opening the phone timeline (admin only).
  final String? productId;
  final String? trackMode;
  final String? imei;
  final String? imei2;

  bool get isUnit => trackMode == 'unit';

  double? get profit => unitCost == null ? null : (unitPrice - unitCost!) * qty;

  factory SaleLine.fromMap(Map<String, dynamic> map) {
    final product = _embeddedProduct(map['products']);
    return SaleLine(
      productName: (map['product_name'] as String?) ?? '',
      qty: (map['qty'] as num?)?.toInt() ?? 0,
      unitPrice: (map['unit_price'] as num?)?.toDouble() ?? 0,
      listPrice: (map['list_price'] as num?)?.toDouble(),
      thumbPath: product?['thumb_path'] as String?,
      unitCost: _unitCostFrom(map['sale_item_costs']),
      productId: (map['product_id'] as String?) ?? product?['id'] as String?,
      trackMode: product?['track_mode'] as String?,
      imei: product?['imei'] as String?,
      imei2: product?['imei2'] as String?,
    );
  }
}

Map<dynamic, dynamic>? _embeddedProduct(Object? embedded) {
  if (embedded is Map) return embedded;
  if (embedded is List && embedded.isNotEmpty) {
    final first = embedded.first;
    if (first is Map) return first;
  }
  return null;
}

double? _unitCostFrom(Object? embedded) {
  if (embedded is Map && embedded['unit_cost'] != null) {
    return (embedded['unit_cost'] as num).toDouble();
  }
  if (embedded is List && embedded.isNotEmpty) {
    final first = embedded.first;
    if (first is Map && first['unit_cost'] != null) {
      return (first['unit_cost'] as num).toDouble();
    }
  }
  return null;
}

/// A sale row for the employee's "My sales" list.
class SaleSummary {
  const SaleSummary({
    required this.id,
    required this.createdAt,
    required this.total,
    required this.voided,
    required this.paymentMethodName,
    required this.lines,
    this.soldByName = '',
    this.customerName,
    this.customerId,
    this.onCredit = false,
  });

  final String id;
  final DateTime createdAt;
  final double total;
  final bool voided;
  final String paymentMethodName;
  final List<SaleLine> lines;
  final String soldByName;
  final String? customerName;
  final String? customerId;
  final bool onCredit;

  int get itemCount => lines.fold(0, (sum, l) => sum + l.qty);

  factory SaleSummary.fromMap(Map<String, dynamic> map) {
    return SaleSummary(
      id: map['id'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      total: (map['total'] as num?)?.toDouble() ?? 0,
      voided: (map['voided'] as bool?) ?? false,
      paymentMethodName: _embeddedName(map['payment_methods']),
      lines: _linesFrom(map['sale_items']),
      soldByName: _embeddedFullName(map['sold_by_profile'] ?? map['profiles']),
      customerName: map['customer_name'] as String?,
      customerId: map['customer_id'] as String?,
      onCredit: (map['on_credit'] as bool?) ?? false,
    );
  }
}

String _embeddedFullName(Object? embedded) {
  if (embedded is Map) return (embedded['full_name'] as String?) ?? '';
  if (embedded is List && embedded.isNotEmpty) {
    final first = embedded.first;
    if (first is Map) return (first['full_name'] as String?) ?? '';
  }
  return '';
}

/// Read-only sale detail (employee view; admins also see costs + profit).
class SaleDetail {
  const SaleDetail({
    required this.id,
    required this.createdAt,
    required this.total,
    required this.voided,
    required this.paymentMethodName,
    required this.lines,
    this.customerName,
    this.customerPhone,
    this.note,
    this.customerId,
    this.onCredit = false,
    this.soldByName = '',
    this.soldById,
    this.voidReason,
    this.voidedAt,
    this.nextReminderDate,
    this.reminderNote,
    this.downPayment = 0,
    this.paymentMethodId,
    this.paymentMethodIsInstallment = false,
    this.plan,
  });

  final String id;
  final DateTime createdAt;
  final double total;
  final bool voided;
  final String paymentMethodName;
  final List<SaleLine> lines;
  final String? customerName;
  final String? customerPhone;
  final String? note;
  final String? customerId;
  final bool onCredit;
  final String soldByName;
  final String? soldById;
  final String? voidReason;
  final DateTime? voidedAt;
  final DateTime? nextReminderDate;
  final String? reminderNote;
  final double downPayment;
  final String? paymentMethodId;
  final bool paymentMethodIsInstallment;
  final EmiPlan? plan;

  bool get hasSavedCustomer => customerId != null && customerId!.isNotEmpty;

  double get totalProfit =>
      lines.fold<double>(0, (sum, l) => sum + (l.profit ?? 0));
  bool get hasCosts => lines.any((l) => l.unitCost != null);

  factory SaleDetail.fromMap(Map<String, dynamic> map) {
    return SaleDetail(
      id: map['id'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      total: (map['total'] as num?)?.toDouble() ?? 0,
      voided: (map['voided'] as bool?) ?? false,
      paymentMethodName: _embeddedName(map['payment_methods']),
      lines: _linesFrom(map['sale_items']),
      customerName: map['customer_name'] as String?,
      customerPhone: map['customer_phone'] as String?,
      note: map['note'] as String?,
      customerId: map['customer_id'] as String?,
      onCredit: (map['on_credit'] as bool?) ?? false,
      soldByName: _embeddedFullName(map['sold_by_profile'] ?? map['profiles']),
      soldById: map['sold_by'] as String?,
      voidReason: map['void_reason'] as String?,
      voidedAt: map['voided_at'] == null
          ? null
          : DateTime.parse(map['voided_at'] as String),
      nextReminderDate: parseDateOnly(map['next_reminder_date']),
      reminderNote: map['reminder_note'] as String?,
      downPayment: (map['down_payment'] as num?)?.toDouble() ?? 0,
      paymentMethodId: _embeddedField(map['payment_methods'], 'id') as String?,
      paymentMethodIsInstallment:
          (_embeddedField(map['payment_methods'], 'is_installment') as bool?) ??
          false,
      plan: _embeddedPlan(map['installment_plans']),
    );
  }
}

Map<String, dynamic>? _embeddedMap(Object? embedded) {
  if (embedded is Map) return Map<String, dynamic>.from(embedded);
  if (embedded is List) {
    for (final item in embedded) {
      if (item is Map) return Map<String, dynamic>.from(item);
    }
  }
  return null;
}

Object? _embeddedField(Object? embedded, String key) {
  return _embeddedMap(embedded)?[key];
}

EmiPlan? _embeddedPlan(Object? embedded) {
  final map = _embeddedMap(embedded);
  if (map == null) return null;
  String? methodName;
  final downMethod = _embeddedMap(map['payment_methods']);
  if (downMethod != null) {
    methodName = downMethod['name'] as String?;
  }
  return EmiPlan.fromMap(map, downPaymentMethodName: methodName);
}

/// A customer with their current udhaar balance (`customer_balances`).
class UdhaarCustomer {
  const UdhaarCustomer({
    required this.id,
    required this.name,
    this.phone,
    required this.balance,
    this.nextReminderDate,
    this.nextDueDate,
    this.installmentUnpaid = 0,
  });

  final String id;
  final String name;
  final String? phone;
  final double balance;
  final DateTime? nextReminderDate;

  /// Earliest due date across simple reminders and unpaid EMI installments.
  final DateTime? nextDueDate;

  /// Unpaid amount across this customer's active installment plans. Combined
  /// with [balance] to find the plain-udhaar portion.
  final double installmentUnpaid;

  DateTime? get effectiveDueDate => nextDueDate ?? nextReminderDate;

  bool get hasInstallments => installmentUnpaid > 0.005;

  UdhaarCustomer copyWith({
    String? name,
    String? phone,
    double? balance,
    DateTime? nextReminderDate,
    DateTime? nextDueDate,
    double? installmentUnpaid,
  }) {
    return UdhaarCustomer(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      balance: balance ?? this.balance,
      nextReminderDate: nextReminderDate ?? this.nextReminderDate,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      installmentUnpaid: installmentUnpaid ?? this.installmentUnpaid,
    );
  }

  factory UdhaarCustomer.fromMap(Map<String, dynamic> map) {
    final due = parseDateOnly(map['next_reminder_date']);
    return UdhaarCustomer(
      id: map['customer_id'] as String,
      name: (map['name'] as String?) ?? '',
      phone: map['phone'] as String?,
      balance: (map['balance'] as num?)?.toDouble() ?? 0,
      nextReminderDate: due,
      nextDueDate: due,
    );
  }
}

/// One row in a customer's udhaar history (credit sale or payment).
class CustomerLedgerEntry {
  const CustomerLedgerEntry({
    required this.id,
    required this.createdAt,
    required this.isPayment,
    required this.amount,
    required this.paymentMethodName,
    this.note,
    this.voided = false,
    this.lines = const [],
    this.paidDate,
    this.soldByName,
    this.nextReminderDate,
    this.reminderNote,
    this.downPayment = 0,
    this.reminderLogs = const [],
  });

  final String id;
  final DateTime createdAt;
  final bool isPayment;
  final double amount;
  final String paymentMethodName;
  final String? note;
  final bool voided;
  final List<SaleLine> lines;
  final DateTime? paidDate;
  final String? soldByName;
  final DateTime? nextReminderDate;
  final String? reminderNote;
  final double downPayment;
  final List<ReminderLogEntry> reminderLogs;

  int get itemCount => lines.fold(0, (sum, l) => sum + l.qty);
}

class ReminderLogEntry {
  const ReminderLogEntry({
    required this.id,
    required this.saleId,
    required this.createdAt,
    this.oldDate,
    this.oldNote,
    required this.newDate,
    this.note,
  });

  final int id;
  final String saleId;
  final DateTime createdAt;
  final DateTime? oldDate;
  final String? oldNote;
  final DateTime newDate;
  final String? note;

  factory ReminderLogEntry.fromMap(Map<String, dynamic> map) {
    return ReminderLogEntry(
      id: (map['id'] as num).toInt(),
      saleId: map['sale_id'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      oldDate: parseDateOnly(map['old_date']),
      oldNote: map['old_note'] as String?,
      newDate: parseDateOnly(map['new_date']) ?? DateTime.utc(1970),
      note: map['note'] as String?,
    );
  }
}

class CustomerLedger {
  const CustomerLedger({
    required this.customer,
    required this.entries,
    this.plans = const [],
  });

  final UdhaarCustomer customer;
  final List<CustomerLedgerEntry> entries;
  final List<EmiPlan> plans;
}

enum InstallmentTiming { overdue, dueToday, upcoming }

enum InstallmentPaidTiming { early, onTime, late }

/// One row of `installments` with derived paid/due statuses.
class Installment {
  const Installment({
    required this.id,
    required this.planId,
    required this.seq,
    required this.dueDate,
    required this.amount,
    this.paidAmount = 0,
    this.paidDate,
  });

  final String id;
  final String planId;
  final int seq;
  final DateTime dueDate;
  final double amount;
  final double paidAmount;
  final DateTime? paidDate;

  bool get isPaid => paidAmount >= amount - 0.005;
  bool get isPartlyPaid => !isPaid && paidAmount > 0.005;
  bool get isUnpaid => paidAmount <= 0.005;
  double get remainingAmount {
    final left = amount - paidAmount;
    return left < 0 ? 0 : left;
  }

  InstallmentTiming timingOn(DateTime today) {
    final diff = daysBetweenDateOnly(dueDate, today);
    if (diff < 0) return InstallmentTiming.overdue;
    if (diff == 0) return InstallmentTiming.dueToday;
    return InstallmentTiming.upcoming;
  }

  /// Paid early / late / on time tag; null until fully paid.
  InstallmentPaidTiming? get paidTiming {
    final paid = paidDate;
    if (!isPaid || paid == null) return null;
    final diff = daysBetweenDateOnly(paid, dueDate);
    if (diff < 0) return InstallmentPaidTiming.early;
    if (diff > 0) return InstallmentPaidTiming.late;
    return InstallmentPaidTiming.onTime;
  }

  /// Days late (positive) or early (negative); null when not paid.
  int? get paidDayDifference {
    final paid = paidDate;
    if (!isPaid || paid == null) return null;
    return daysBetweenDateOnly(paid, dueDate);
  }

  factory Installment.fromMap(Map<String, dynamic> map) {
    return Installment(
      id: map['id'] as String,
      planId: map['plan_id'] as String,
      seq: (map['seq'] as num?)?.toInt() ?? 0,
      dueDate: parseDateOnly(map['due_date']) ?? DateTime.utc(1970),
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      paidAmount: (map['paid_amount'] as num?)?.toDouble() ?? 0,
      paidDate: parseDateOnly(map['paid_date']),
    );
  }
}

/// One `installment_plans` row plus its schedule.
class EmiPlan {
  const EmiPlan({
    required this.id,
    required this.saleId,
    required this.customerId,
    required this.totalPrice,
    required this.downPayment,
    this.downPaymentMethodId,
    this.downPaymentMethodName,
    required this.financedAmount,
    required this.months,
    required this.firstDueDate,
    required this.status,
    required this.createdAt,
    this.installments = const [],
  });

  final String id;
  final String saleId;
  final String customerId;
  final double totalPrice;
  final double downPayment;
  final String? downPaymentMethodId;
  final String? downPaymentMethodName;
  final double financedAmount;
  final int months;
  final DateTime firstDueDate;
  final String status;
  final DateTime createdAt;
  final List<Installment> installments;

  bool get isActive => status == 'active';
  bool get isCancelled => status == 'cancelled';

  double get paidTowardPlan =>
      installments.fold<double>(0, (sum, i) => sum + i.paidAmount);
  double get remainingBalance {
    final left = financedAmount - paidTowardPlan;
    return left < 0 ? 0 : left;
  }

  double get totalReceived => downPayment + paidTowardPlan;
  bool get isFullyPaid => isActive && remainingBalance <= 0.005;

  Installment? get nextUnpaid {
    final unpaid = installments.where((i) => !i.isPaid).toList()
      ..sort((a, b) {
        final byDate = a.dueDate.compareTo(b.dueDate);
        return byDate != 0 ? byDate : a.seq.compareTo(b.seq);
      });
    return unpaid.isEmpty ? null : unpaid.first;
  }

  factory EmiPlan.fromMap(
    Map<String, dynamic> map, {
    String? downPaymentMethodName,
  }) {
    final raw = map['installments'];
    final schedule = raw is List
        ? raw
              .whereType<Map>()
              .map((e) => Installment.fromMap(Map<String, dynamic>.from(e)))
              .toList()
        : <Installment>[];
    schedule.sort((a, b) {
      final bySeq = a.seq.compareTo(b.seq);
      return bySeq != 0 ? bySeq : a.dueDate.compareTo(b.dueDate);
    });
    return EmiPlan(
      id: map['id'] as String,
      saleId: map['sale_id'] as String,
      customerId: map['customer_id'] as String,
      totalPrice: (map['total_price'] as num?)?.toDouble() ?? 0,
      downPayment: (map['down_payment'] as num?)?.toDouble() ?? 0,
      downPaymentMethodId: map['down_payment_method_id'] as String?,
      downPaymentMethodName: downPaymentMethodName,
      financedAmount: (map['financed_amount'] as num?)?.toDouble() ?? 0,
      months: (map['months'] as num?)?.toInt() ?? 0,
      firstDueDate: parseDateOnly(map['first_due_date']) ?? DateTime.utc(1970),
      status: (map['status'] as String?) ?? 'active',
      createdAt: DateTime.parse(map['created_at'] as String),
      installments: schedule,
    );
  }
}

/// Full admin customer record (`customers` + current balance).
class CustomerRecord {
  const CustomerRecord({
    required this.id,
    required this.name,
    this.cnic,
    this.phone,
    this.address,
    this.email,
    this.notes,
    this.openingBalance = 0,
    this.balance = 0,
    this.nextReminderDate,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String? cnic;
  final String? phone;
  final String? address;
  final String? email;
  final String? notes;
  final double openingBalance;
  final double balance;
  final DateTime? nextReminderDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory CustomerRecord.fromMap(Map<String, dynamic> map) {
    return CustomerRecord(
      id: map['id'] as String,
      name: (map['name'] as String?) ?? '',
      cnic: map['cnic'] as String?,
      phone: map['phone'] as String?,
      address: map['address'] as String?,
      email: map['email'] as String?,
      notes: map['notes'] as String?,
      openingBalance: (map['opening_balance'] as num?)?.toDouble() ?? 0,
      balance: (map['balance'] as num?)?.toDouble() ?? 0,
      nextReminderDate: parseDateOnly(map['next_reminder_date']),
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      updatedAt:
          DateTime.tryParse((map['updated_at'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }
}

/// Compact saved-customer item returned by `customer_picker()`.
class CustomerPickerItem {
  const CustomerPickerItem({
    required this.id,
    required this.name,
    this.phone,
    this.cnic,
  });

  final String id;
  final String name;
  final String? phone;
  final String? cnic;

  factory CustomerPickerItem.fromMap(Map<String, dynamic> map) {
    return CustomerPickerItem(
      id: map['id'] as String,
      name: (map['name'] as String?) ?? '',
      phone: map['phone'] as String?,
      cnic: map['cnic'] as String?,
    );
  }
}

/// Customer profile: all linked sales, payments, phones and EMI plans.
class CustomerProfileData {
  const CustomerProfileData({
    required this.customer,
    required this.sales,
    required this.payments,
    required this.plans,
    this.phonesBought = const [],
    this.phonesSold = const [],
  });

  final CustomerRecord customer;
  double get balance => customer.balance;
  final List<CustomerSaleRecord> sales;
  final List<CustomerPaymentRecord> payments;
  final List<EmiPlan> plans;
  final List<CustomerPhoneEvent> phonesBought;
  final List<CustomerPhoneEvent> phonesSold;

  double get totalBusiness {
    var total = 0.0;
    for (final s in sales) {
      if (!s.voided) total += s.total;
    }
    return total;
  }
}

class CustomerSaleRecord {
  const CustomerSaleRecord({
    required this.id,
    required this.createdAt,
    required this.total,
    required this.voided,
    required this.onCredit,
    required this.paymentMethodName,
    this.soldByName = '',
    this.note,
    this.lines = const [],
    this.nextReminderDate,
    this.reminderNote,
    this.downPayment = 0,
    this.reminderLogs = const [],
  });

  final String id;
  final DateTime createdAt;
  final double total;
  final bool voided;
  final bool onCredit;
  final String paymentMethodName;
  final String soldByName;
  final String? note;
  final List<SaleLine> lines;
  final DateTime? nextReminderDate;
  final String? reminderNote;
  final double downPayment;
  final List<ReminderLogEntry> reminderLogs;

  int get itemCount => lines.fold(0, (sum, l) => sum + l.qty);
}

class CustomerPaymentRecord {
  const CustomerPaymentRecord({
    required this.id,
    required this.createdAt,
    this.paidDate,
    required this.amount,
    required this.paymentMethodName,
    this.note,
  });

  final String id;
  final DateTime createdAt;
  final DateTime? paidDate;
  final double amount;
  final String paymentMethodName;
  final String? note;
}

/// A phone bought from or sold to a customer, for the customer profile.
class CustomerPhoneEvent {
  const CustomerPhoneEvent({
    required this.productId,
    required this.productName,
    this.imei,
    this.imei2,
    required this.date,
    required this.amount,
    this.saleId,
    this.voided = false,
  });

  final String productId;
  final String productName;
  final String? imei;
  final String? imei2;
  final DateTime date;
  final double amount;
  final String? saleId;
  final bool voided;
}

enum PhoneEventKind { purchase, sale }

/// One event on a phone's complete timeline.
class PhoneHistoryEvent {
  const PhoneHistoryEvent({
    required this.id,
    required this.kind,
    required this.date,
    required this.amount,
    this.purchaseKind,
    this.sellerName,
    this.buyerName,
    this.customerId,
    this.saleId,
    this.voided = false,
    this.unitCost,
    this.qty = 1,
    this.paymentMethodName,
    this.soldByName,
    this.note,
    this.plan,
  });

  final String id;
  final PhoneEventKind kind;
  final DateTime date;
  final double amount;
  final String? purchaseKind;
  final String? sellerName;
  final String? buyerName;
  final String? customerId;
  final String? saleId;
  final bool voided;
  final double? unitCost;
  final int qty;
  final String? paymentMethodName;
  final String? soldByName;
  final String? note;
  final EmiPlan? plan;

  bool get isPurchase => kind == PhoneEventKind.purchase;
  bool get isSale => kind == PhoneEventKind.sale;
  double? get profit => unitCost == null ? null : (amount - unitCost!) * qty;
}

class PhoneHistory {
  const PhoneHistory({required this.product, required this.events});

  final Product product;
  final List<PhoneHistoryEvent> events;

  int get timesBought => events.where((e) => e.isPurchase).length;
  int get timesSold => events.where((e) => e.isSale && !e.voided).length;
  double get totalBought => events
      .where((e) => e.isPurchase)
      .fold<double>(0, (sum, e) => sum + e.amount);
  double get totalSold => events
      .where((e) => e.isSale && !e.voided)
      .fold<double>(0, (sum, e) => sum + e.amount);
  double get totalProfit => events
      .where((e) => e.isSale && !e.voided && e.profit != null)
      .fold<double>(0, (sum, e) => sum + e.profit!);
}

String _embeddedName(Object? embedded) {
  if (embedded is Map) return (embedded['name'] as String?) ?? '';
  if (embedded is List && embedded.isNotEmpty) {
    final first = embedded.first;
    if (first is Map) return (first['name'] as String?) ?? '';
  }
  return '';
}

List<SaleLine> _linesFrom(Object? raw) {
  if (raw is! List) return const [];
  return raw
      .whereType<Map>()
      .map((m) => SaleLine.fromMap(Map<String, dynamic>.from(m)))
      .toList();
}

class PaymentSplit {
  const PaymentSplit({
    required this.name,
    required this.total,
    required this.count,
  });

  final String name;
  final double total;
  final int count;

  factory PaymentSplit.fromMap(Map<String, dynamic> map) {
    return PaymentSplit(
      name: (map['name'] as String?) ?? '',
      total: (map['total'] as num?)?.toDouble() ?? 0,
      count: (map['count'] as num?)?.toInt() ?? 0,
    );
  }
}

class EmployeeSplit {
  const EmployeeSplit({
    required this.fullName,
    required this.total,
    required this.count,
  });

  final String fullName;
  final double total;
  final int count;

  factory EmployeeSplit.fromMap(Map<String, dynamic> map) {
    return EmployeeSplit(
      fullName: (map['full_name'] as String?) ?? '',
      total: (map['total'] as num?)?.toDouble() ?? 0,
      count: (map['count'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Result of the `dashboard_summary` RPC (today's numbers).
class DashboardSummary {
  const DashboardSummary({
    required this.totalSales,
    required this.saleCount,
    required this.profit,
    required this.lowStockCount,
    required this.byPayment,
    required this.byEmployee,
    this.udhaarOwed = 0,
  });

  final double totalSales;
  final int saleCount;
  final double profit;
  final int lowStockCount;
  final List<PaymentSplit> byPayment;
  final List<EmployeeSplit> byEmployee;
  final double udhaarOwed;

  factory DashboardSummary.fromMap(Map<String, dynamic> map) {
    List<Map<String, dynamic>> listOf(Object? raw) {
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    return DashboardSummary(
      totalSales: (map['total_sales'] as num?)?.toDouble() ?? 0,
      saleCount: (map['sale_count'] as num?)?.toInt() ?? 0,
      profit: (map['profit'] as num?)?.toDouble() ?? 0,
      lowStockCount: (map['low_stock_count'] as num?)?.toInt() ?? 0,
      byPayment: listOf(map['by_payment']).map(PaymentSplit.fromMap).toList(),
      byEmployee: listOf(
        map['by_employee'],
      ).map(EmployeeSplit.fromMap).toList(),
      udhaarOwed: (map['udhaar_owed'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// One entry in the Home live activity feed.
class ActivityEntry {
  const ActivityEntry({
    required this.id,
    required this.createdAt,
    required this.total,
    required this.voided,
    required this.employeeName,
    required this.paymentMethodName,
    required this.lines,
    this.customerName,
  });

  final String id;
  final DateTime createdAt;
  final double total;
  final bool voided;
  final String employeeName;
  final String paymentMethodName;
  final List<SaleLine> lines;
  final String? customerName;

  int get itemCount => lines.fold(0, (sum, l) => sum + l.qty);

  bool get soldBelowPrice =>
      lines.any((l) => l.listPrice != null && l.unitPrice < l.listPrice!);

  factory ActivityEntry.fromMap(Map<String, dynamic> map) {
    String nameOf(Object? embedded) {
      if (embedded is Map) return (embedded['full_name'] as String?) ?? '';
      if (embedded is List && embedded.isNotEmpty) {
        final first = embedded.first;
        if (first is Map) return (first['full_name'] as String?) ?? '';
      }
      return '';
    }

    String payName(Object? embedded) {
      if (embedded is Map) return (embedded['name'] as String?) ?? '';
      if (embedded is List && embedded.isNotEmpty) {
        final first = embedded.first;
        if (first is Map) return (first['name'] as String?) ?? '';
      }
      return '';
    }

    return ActivityEntry(
      id: map['id'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      total: (map['total'] as num?)?.toDouble() ?? 0,
      voided: (map['voided'] as bool?) ?? false,
      employeeName: nameOf(map['sold_by_profile']),
      paymentMethodName: payName(map['payment_methods']),
      lines: _linesFrom(map['sale_items']),
      customerName: map['customer_name'] as String?,
    );
  }
}

/// A row of `products`.
class Product {
  const Product({
    required this.id,
    required this.name,
    this.categoryId,
    required this.trackMode,
    this.brand,
    this.compatibleModels,
    this.condition = 'new',
    this.imei,
    this.imei2,
    required this.salePrice,
    required this.qty,
    required this.lowStockThreshold,
    this.shelfLocation,
    this.imagePath,
    this.thumbPath,
    this.notes,
    this.active = true,
    this.costPrice,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String? categoryId;
  final TrackMode trackMode;
  final String? brand;
  final String? compatibleModels;
  final String condition;
  final String? imei;
  final String? imei2;
  final double salePrice;
  final int qty;
  final int lowStockThreshold;
  final String? shelfLocation;
  final String? imagePath;
  final String? thumbPath;
  final String? notes;
  final bool active;

  /// Buying price (admin only; null/absent for employees).
  final double? costPrice;

  /// Last update (used for the Inventory "Recently updated" sort).
  final DateTime? updatedAt;

  bool get isUnit => trackMode == TrackMode.unit;
  bool get isOutOfStock => qty <= 0;
  bool get isLowStock => active && qty <= lowStockThreshold;

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as String,
      name: map['name'] as String,
      categoryId: map['category_id'] as String?,
      trackMode: (map['track_mode'] as String?) == 'unit'
          ? TrackMode.unit
          : TrackMode.quantity,
      brand: map['brand'] as String?,
      compatibleModels: map['compatible_models'] as String?,
      condition: (map['condition'] as String?) ?? 'new',
      imei: map['imei'] as String?,
      imei2: map['imei2'] as String?,
      salePrice: (map['sale_price'] as num?)?.toDouble() ?? 0,
      qty: (map['qty'] as num?)?.toInt() ?? 0,
      lowStockThreshold: (map['low_stock_threshold'] as num?)?.toInt() ?? 0,
      shelfLocation: map['shelf_location'] as String?,
      imagePath: map['image_path'] as String?,
      thumbPath: map['thumb_path'] as String?,
      notes: map['notes'] as String?,
      active: (map['active'] as bool?) ?? true,
      costPrice: _costPriceFrom(map['product_costs']),
      updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? ''),
    );
  }
}

double? _costPriceFrom(Object? embedded) {
  if (embedded is Map && embedded['cost_price'] != null) {
    return (embedded['cost_price'] as num).toDouble();
  }
  if (embedded is List && embedded.isNotEmpty) {
    final first = embedded.first;
    if (first is Map && first['cost_price'] != null) {
      return (first['cost_price'] as num).toDouble();
    }
  }
  return null;
}
