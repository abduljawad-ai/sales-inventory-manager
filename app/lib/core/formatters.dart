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
