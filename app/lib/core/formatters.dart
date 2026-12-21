import 'package:intl/intl.dart';

/// Money is shown as `Rs 3,500` — thousands separators, decimals only when non-zero.
String formatMoney(num amount, {String symbol = 'Rs'}) {
  final negative = amount < 0;
  final abs = amount.abs();
  final isWhole = abs == abs.roundToDouble();
  final number = isWhole
      ? NumberFormat('#,##0', 'en_US').format(abs.round())
      : NumberFormat('#,##0.00', 'en_US').format(abs);
  return '${negative ? '−' : ''}$symbol $number';
}

/// Shop timezone default from the plan: Asia/Karachi (UTC+5, no daylight saving).
/// The real setting lives in `shop_settings.timezone` and is applied when settings load.
const Duration kShopUtcOffset = Duration(hours: 5);

DateTime toShopTime(DateTime utc) => utc.toUtc().add(kShopUtcOffset);

String formatShopTime(DateTime utc) =>
    DateFormat('h:mm a', 'en_US').format(toShopTime(utc));

String formatShopDate(DateTime utc) =>
    DateFormat('d MMM yyyy', 'en_US').format(toShopTime(utc));

String formatShopDateTime(DateTime utc) =>
    DateFormat('d MMM, h:mm a', 'en_US').format(toShopTime(utc));

/// Returns [from, to) in UTC for "today" in shop time (midnight to midnight).
({DateTime from, DateTime to}) shopDayRange(DateTime nowLocalInShopTz) {
  final local = nowLocalInShopTz.toUtc().add(kShopUtcOffset);
  final startLocal = DateTime.utc(local.year, local.month, local.day);
  final from = startLocal.subtract(kShopUtcOffset);
  return (from: from, to: from.add(const Duration(days: 1)));
}

/// Today's date in shop time, stored as a date-only UTC value.
DateTime shopToday() {
  final local = toShopTime(DateTime.now());
  return DateTime.utc(local.year, local.month, local.day);
}

/// Parses a Postgres `date` value (`YYYY-MM-DD`) into a date-only UTC value.
DateTime? parseDateOnly(Object? raw) {
  if (raw == null) return null;
  if (raw is DateTime) {
    return DateTime.utc(raw.year, raw.month, raw.day);
  }
  final text = raw.toString().trim();
  if (text.isEmpty) return null;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(text);
  if (match != null) {
    return DateTime.utc(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }
  final parsed = DateTime.tryParse(text);
  if (parsed == null) return null;
  return DateTime.utc(parsed.year, parsed.month, parsed.day);
}

/// Same normalization as SQL `normalize_cnic`: uppercase with no spaces/dashes.
String normalizeCnic(String? input) =>
    (input ?? '').replaceAll(RegExp(r'[\s-]+'), '').toUpperCase();

String isoDateOnly(DateTime date) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${date.year.toString().padLeft(4, '0')}-${two(date.month)}-${two(date.day)}';
}

String formatDateOnly(DateTime? date) {
  if (date == null) return '—';
  return DateFormat('d MMM yyyy', 'en_US').format(date);
}

/// Whole-day difference between two date-only values (`a - b`).
int daysBetweenDateOnly(DateTime a, DateTime b) {
  final da = DateTime.utc(a.year, a.month, a.day);
  final db = DateTime.utc(b.year, b.month, b.day);
  return da.difference(db).inDays;
}

/// Adds calendar months, clamping to the last day like Postgres date math.
DateTime addMonthsClamped(DateTime date, int months) {
  final total = (date.year * 12 + (date.month - 1)) + months;
  final year = total ~/ 12;
  final month = total % 12 + 1;
  final lastDay = DateTime.utc(year, month + 1, 0).day;
  final day = date.day > lastDay ? lastDay : date.day;
  return DateTime.utc(year, month, day);
}

/// Parses a number typed into a form, accepting thousands commas and rejecting
/// empty or non-finite values like Infinity/NaN.
double? parseNumberInput(String raw) {
  final cleaned = raw.trim().replaceAll(',', '');
  if (cleaned.isEmpty) return null;
  final value = double.tryParse(cleaned);
  if (value == null || !value.isFinite) return null;
  return value;
}
