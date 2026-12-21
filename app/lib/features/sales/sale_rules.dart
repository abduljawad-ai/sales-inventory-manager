import '../../core/formatters.dart';
import '../../core/models.dart';

enum SaleCustomerKind { saved, freeText, unknown }

SaleCustomerKind saleCustomerKind({String? customerId, String? customerName}) {
  if ((customerId ?? '').trim().isNotEmpty) return SaleCustomerKind.saved;
  if ((customerName ?? '').trim().isNotEmpty) return SaleCustomerKind.freeText;
  return SaleCustomerKind.unknown;
}

bool canEditSaleCustomer({
  required bool isAdmin,
  required String? currentUserId,
  required String? soldById,
  required bool onCredit,
  required bool voided,
}) {
  if (voided) return false;
  if (isAdmin) return true;
  if (onCredit) return false;
  return currentUserId != null && soldById != null && currentUserId == soldById;
}

List<CustomerRecord> filterCustomers(List<CustomerRecord> all, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return all;
  final qCnic = normalizeCnic(query);
  return all.where((c) {
    return c.name.toLowerCase().contains(q) ||
        (c.phone ?? '').toLowerCase().contains(q) ||
        (c.address ?? '').toLowerCase().contains(q) ||
        (c.cnic ?? '').toLowerCase().contains(q) ||
        (qCnic.isNotEmpty && normalizeCnic(c.cnic).contains(qCnic)) ||
        (c.email ?? '').toLowerCase().contains(q);
  }).toList();
}

List<CustomerPickerItem> filterCustomerPicker(
  List<CustomerPickerItem> all,
  String query,
) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return all;
  final qCnic = normalizeCnic(query);
  return all
      .where(
        (c) =>
            c.name.toLowerCase().contains(q) ||
            (c.phone ?? '').toLowerCase().contains(q) ||
            (qCnic.isNotEmpty && normalizeCnic(c.cnic).contains(qCnic)),
      )
      .toList();
}

class EmiPreviewItem {
  const EmiPreviewItem({
    required this.seq,
    required this.dueDate,
    required this.amount,
  });

  final int seq;
  final DateTime dueDate;
  final double amount;
}

class EmiPreview {
  const EmiPreview({
    required this.total,
    required this.downPayment,
    required this.financed,
    required this.months,
    required this.monthly,
    required this.items,
  });

  final double total;
  final double downPayment;
  final double financed;
  final int months;
  final double monthly;
  final List<EmiPreviewItem> items;

  double get lastAmount => items.isEmpty ? 0 : items.last.amount;
}

/// Client-side preview of the schedule built by `record_sale`.
EmiPreview buildEmiPreview({
  required double total,
  required double downPayment,
  required int months,
  required DateTime firstDueDate,
}) {
  final financed = total - downPayment;
  if (months <= 0 || financed <= 0) {
    return EmiPreview(
      total: total,
      downPayment: downPayment,
      financed: financed < 0 ? 0 : financed,
      months: months < 0 ? 0 : months,
      monthly: 0,
      items: const [],
    );
  }
  final monthly = ((financed / months) * 100).round() / 100;
  final items = <EmiPreviewItem>[];
  for (var i = 1; i <= months; i++) {
    final amount = i < months
        ? monthly
        : ((financed - monthly * (months - 1)) * 100).round() / 100;
    items.add(
      EmiPreviewItem(
        seq: i,
        dueDate: addMonthsClamped(firstDueDate, i - 1),
        amount: amount,
      ),
    );
  }
  return EmiPreview(
    total: total,
    downPayment: downPayment,
    financed: financed,
    months: months,
    monthly: monthly,
    items: items,
  );
}

enum UdhaarDueFilter { all, overdue, dueToday, upcoming, noDate }

bool matchesUdhaarDueFilter(
  UdhaarCustomer customer,
  UdhaarDueFilter filter,
  DateTime today,
) {
  final due = customer.effectiveDueDate;
  switch (filter) {
    case UdhaarDueFilter.all:
      return true;
    case UdhaarDueFilter.noDate:
      return due == null;
    case UdhaarDueFilter.overdue:
      return due != null && daysBetweenDateOnly(due, today) < 0;
    case UdhaarDueFilter.dueToday:
      return due != null && daysBetweenDateOnly(due, today) == 0;
    case UdhaarDueFilter.upcoming:
      return due != null && daysBetweenDateOnly(due, today) > 0;
  }
}

List<UdhaarCustomer> sortUdhaarByDue(List<UdhaarCustomer> list) {
  final copy = [...list];
  copy.sort((a, b) {
    final da = a.effectiveDueDate;
    final db = b.effectiveDueDate;
    if (da == null && db == null) return b.balance.compareTo(a.balance);
    if (da == null) return 1;
    if (db == null) return -1;
    final byDate = da.compareTo(db);
    if (byDate != 0) return byDate;
    return b.balance.compareTo(a.balance);
  });
  return copy;
}

enum DueUrgency { none, overdue, today, tomorrow, upcoming }

DueUrgency classifyDue(DateTime? due, DateTime today) {
  if (due == null) return DueUrgency.none;
  final diff = daysBetweenDateOnly(due, today);
  if (diff < 0) return DueUrgency.overdue;
  if (diff == 0) return DueUrgency.today;
  if (diff == 1) return DueUrgency.tomorrow;
  return DueUrgency.upcoming;
}

/// Display name for a sale customer: saved name, typed name or Unknown.
String saleCustomerName({
  required String? customerName,
  required String unknownLabel,
}) {
  final trimmed = (customerName ?? '').trim();
  if (trimmed.isEmpty) return unknownLabel;
  return trimmed;
}
