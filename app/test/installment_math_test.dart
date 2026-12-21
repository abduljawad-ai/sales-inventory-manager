import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/features/sales/installment_math.dart';

void main() {
  group('equalSplitCents', () {
    test('splits 10,000 over 3 with the remainder on the last month', () {
      expect(equalSplitCents(1000000, 3), [333333, 333333, 333334]);
    });

    test('splits 15,000 over 5 evenly', () {
      expect(equalSplitCents(1500000, 5), [300000, 300000, 300000, 300000, 300000]);
    });

    test('rounds the base like SQL round() for odd paisa', () {
      expect(equalSplitCents(1000001, 3), [333334, 333334, 333333]);
    });

    test('one month is the whole amount', () {
      expect(equalSplitCents(12345, 1), [12345]);
    });

    test('rejects invalid arguments', () {
      expect(() => equalSplitCents(100, 0), throwsArgumentError);
      expect(() => equalSplitCents(-1, 3), throwsArgumentError);
    });
  });

  group('rebalanceCents', () {
    test('15,000 over 5, edit month 1 to 6,000 gives 2,250 others', () {
      final result = rebalanceCents(
        amountsCents: [300000, 300000, 300000, 300000, 300000],
        paidCents: [0, 0, 0, 0, 0],
        editedIndex: 0,
        newAmountCents: 600000,
      );
      expect(result, [600000, 225000, 225000, 225000, 225000]);
      expect(result.fold<int>(0, (a, b) => a + b), 1500000);
    });

    test('10,000 over 3, edit month 1 to 4,000 gives 3,000 others', () {
      final result = rebalanceCents(
        amountsCents: [333333, 333333, 333334],
        paidCents: [0, 0, 0],
        editedIndex: 0,
        newAmountCents: 400000,
      );
      expect(result, [400000, 300000, 300000]);
    });

    test('puts rebalance remainder on the last unpaid month', () {
      final result = rebalanceCents(
        amountsCents: [10000, 10000, 10000, 10000],
        paidCents: [0, 0, 0, 0],
        editedIndex: 0,
        newAmountCents: 9999,
      );
      expect(result, [9999, 10000, 10000, 10001]);
    });

    test('fully paid other months are not changed', () {
      final result = rebalanceCents(
        amountsCents: [10000, 10000, 10000],
        paidCents: [10000, 0, 0],
        editedIndex: 1,
        newAmountCents: 15000,
      );
      expect(result, [10000, 15000, 5000]);
      expect(result.fold<int>(0, (a, b) => a + b), 30000);
    });

    test('skips rebalance when the amount is unchanged', () {
      final result = rebalanceCents(
        amountsCents: [100, 300, 500],
        paidCents: [0, 0, 0],
        editedIndex: 0,
        newAmountCents: 100,
      );
      expect(result, [100, 300, 500]);
    });

    test('only unpaid month left cannot be edited', () {
      expect(
        () => rebalanceCents(
          amountsCents: [1000, 1000],
          paidCents: [1000, 0],
          editedIndex: 1,
          newAmountCents: 1500,
        ),
        throwsA(
          isA<InstallmentMathException>().having(
            (e) => e.code,
            'code',
            InstallmentMathError.onlyUnpaid,
          ),
        ),
      );
    });

    test('amount too high for the plan', () {
      expect(
        () => rebalanceCents(
          amountsCents: [1000, 1000, 1000],
          paidCents: [0, 0, 0],
          editedIndex: 0,
          newAmountCents: 5000,
        ),
        throwsA(
          isA<InstallmentMathException>().having(
            (e) => e.code,
            'code',
            InstallmentMathError.tooHigh,
          ),
        ),
      );
    });

    test('rebalance cannot push another month to or below what was paid', () {
      expect(
        () => rebalanceCents(
          amountsCents: [10000, 10000, 10000],
          paidCents: [0, 9500, 9500],
          editedIndex: 0,
          newAmountCents: 20000,
        ),
        throwsA(
          isA<InstallmentMathException>().having(
            (e) => e.code,
            'code',
            InstallmentMathError.belowPaid,
          ),
        ),
      );
    });

    test('paid month cannot be changed', () {
      expect(
        () => rebalanceCents(
          amountsCents: [1000, 1000],
          paidCents: [1000, 0],
          editedIndex: 0,
          newAmountCents: 1200,
        ),
        throwsA(
          isA<InstallmentMathException>().having(
            (e) => e.code,
            'code',
            InstallmentMathError.paidMonth,
          ),
        ),
      );
    });

    test('new amount must be above what is already paid', () {
      expect(
        () => rebalanceCents(
          amountsCents: [1000, 1000],
          paidCents: [500, 0],
          editedIndex: 0,
          newAmountCents: 400,
        ),
        throwsA(
          isA<InstallmentMathException>().having(
            (e) => e.code,
            'code',
            InstallmentMathError.amountTooSmall,
          ),
        ),
      );
    });

    test('rejects mismatched lists and bad index', () {
      expect(
        () => rebalanceCents(
          amountsCents: [1, 2],
          paidCents: [0],
          editedIndex: 0,
          newAmountCents: 2,
        ),
        throwsA(
          isA<InstallmentMathException>().having(
            (e) => e.code,
            'code',
            InstallmentMathError.invalidInput,
          ),
        ),
      );
      expect(
        () => rebalanceCents(
          amountsCents: [1, 2],
          paidCents: [0, 0],
          editedIndex: 5,
          newAmountCents: 2,
        ),
        throwsA(
          isA<InstallmentMathException>().having(
            (e) => e.code,
            'code',
            InstallmentMathError.invalidInput,
          ),
        ),
      );
    });
  });
}
