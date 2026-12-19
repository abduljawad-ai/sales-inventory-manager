import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/core/formatters.dart';

void main() {
  group('formatMoney', () {
    test('whole amounts have no decimals and use thousands separators', () {
      expect(formatMoney(3500), 'Rs 3,500');
      expect(formatMoney(0), 'Rs 0');
      expect(formatMoney(1250000), 'Rs 1,250,000');
    });

    test('decimals only appear when non-zero', () {
      expect(formatMoney(3500.50), 'Rs 3,500.50');
      expect(formatMoney(12.05), 'Rs 12.05');
      expect(formatMoney(3500.00), 'Rs 3,500');
    });

    test('negative amounts keep the minus sign', () {
      expect(formatMoney(-120), '−Rs 120');
    });

    test('custom symbol', () {
      expect(formatMoney(99, symbol: '\$'), '\$ 99');
    });
  });

  group('number input', () {
    test('parses plain and comma-grouped numbers', () {
      expect(parseNumberInput('4500'), 4500);
      expect(parseNumberInput(' 4,500.50 '), 4500.5);
      expect(parseNumberInput('0.25'), 0.25);
      expect(parseNumberInput('-12'), -12);
    });

    test('rejects empty, invalid and non-finite values', () {
      expect(parseNumberInput(''), isNull);
      expect(parseNumberInput('   '), isNull);
      expect(parseNumberInput('abc'), isNull);
      expect(parseNumberInput('Infinity'), isNull);
      expect(parseNumberInput('-Infinity'), isNull);
      expect(parseNumberInput('NaN'), isNull);
      expect(parseNumberInput('1e999'), isNull);
    });
  });

  group('shop time', () {
    test('toShopTime applies Asia/Karachi offset (UTC+5)', () {
      final utc = DateTime.utc(2026, 12, 18, 10, 30);
      final shop = toShopTime(utc);
      expect(shop.hour, 15);
      expect(shop.minute, 30);
    });

    test('formatShopTime formats 12-hour time', () {
      expect(formatShopTime(DateTime.utc(2026, 12, 18, 10, 42)), '3:42 PM');
    });

    test('shopDayRange returns shop-local midnight to midnight in UTC', () {
      // 8:00 PM UTC on Dec 18 is 1:00 AM on Dec 19 in Pakistan.
      final range = shopDayRange(DateTime.utc(2026, 12, 18, 20));
      expect(range.from, DateTime.utc(2026, 12, 18, 19));
      expect(range.to, DateTime.utc(2026, 12, 19, 19));
    });
  });
}
