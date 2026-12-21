// Shared installment schedule math. Mirrors the SQL in `record_sale` and
// `edit_installment` (migration 0015) in integer cents so the client preview
// matches the server result exactly.

import '../../l10n/gen/app_localizations.dart';

enum InstallmentMathError {
  invalidInput,
  paidMonth,
  amountTooSmall,
  onlyUnpaid,
  tooHigh,
  belowPaid,
}

class InstallmentMathException implements Exception {
  const InstallmentMathException(this.code);

  final InstallmentMathError code;

  @override
  String toString() => 'InstallmentMathException(${code.name})';
}

/// Converts a rupee amount to integer cents (rounded to the nearest paisa).
int amountToCents(num amount) => (amount * 100).round();

/// Converts integer cents back to a rupee amount.
double centsToAmount(int cents) => cents / 100;

/// Equal split in cents with the remainder on the last month.
///
/// Server rule (`record_sale`): monthly = round(financed / months, 2) for the
/// first months-1 rows, last row = remainder. Rounding is half-up for positive
/// amounts, matching PostgreSQL `round(numeric)`.
List<int> equalSplitCents(int financedCents, int months) {
  if (months <= 0) {
    throw ArgumentError.value(months, 'months', 'must be at least 1');
  }
  if (financedCents < 0) {
    throw ArgumentError.value(financedCents, 'financedCents', 'must be >= 0');
  }
  final base = (financedCents * 2 + months) ~/ (months * 2);
  final result = List<int>.filled(months, base);
  result[months - 1] = financedCents - base * (months - 1);
  return result;
}

/// Rebalances all other unpaid months when one month's amount is edited.
///
/// Mirrors `edit_installment` v2:
/// - the edited month must still be unpaid;
/// - new amount must be greater than what is already paid (and > 0);
/// - other unpaid months share the remaining total evenly (base = total / n),
///   with the remainder on the last unpaid month (highest index order);
/// - every other unpaid month's new share must stay above what was paid.
List<int> rebalanceCents({
  required List<int> amountsCents,
  required List<int> paidCents,
  required int editedIndex,
  required int newAmountCents,
}) {
  if (amountsCents.isEmpty ||
      amountsCents.length != paidCents.length ||
      editedIndex < 0 ||
      editedIndex >= amountsCents.length) {
    throw const InstallmentMathException(InstallmentMathError.invalidInput);
  }
  final editedOld = amountsCents[editedIndex];
  final editedPaid = paidCents[editedIndex];

  // Fully paid months are locked.
  if (editedPaid >= editedOld) {
    throw const InstallmentMathException(InstallmentMathError.paidMonth);
  }
  if (newAmountCents <= editedPaid || newAmountCents <= 0) {
    throw const InstallmentMathException(InstallmentMathError.amountTooSmall);
  }

  // No change in the edited amount: server skips the rebalance.
  if (newAmountCents == editedOld) {
    return List<int>.from(amountsCents);
  }

  final otherIndexes = <int>[];
  var othersTotalOld = 0;
  for (var i = 0; i < amountsCents.length; i++) {
    if (i == editedIndex) continue;
    if (paidCents[i] < amountsCents[i]) {
      otherIndexes.add(i);
      othersTotalOld += amountsCents[i];
    }
  }
  if (otherIndexes.isEmpty) {
    throw const InstallmentMathException(InstallmentMathError.onlyUnpaid);
  }

  final totalOthers =
      othersTotalOld - (newAmountCents - editedOld);
  if (totalOthers < otherIndexes.length) {
    throw const InstallmentMathException(InstallmentMathError.tooHigh);
  }

  final base = totalOthers ~/ otherIndexes.length;
  final shares = List<int>.filled(otherIndexes.length, base);
  shares[shares.length - 1] =
      totalOthers - base * (otherIndexes.length - 1);

  for (var i = 0; i < otherIndexes.length; i++) {
    final idx = otherIndexes[i];
    if (shares[i] <= paidCents[idx]) {
      throw const InstallmentMathException(InstallmentMathError.belowPaid);
    }
  }

  final result = List<int>.from(amountsCents);
  result[editedIndex] = newAmountCents;
  for (var i = 0; i < otherIndexes.length; i++) {
    result[otherIndexes[i]] = shares[i];
  }
  return result;
}

/// Plain-English message for a shared installment math failure.
String installmentErrorMessage(
  InstallmentMathError error,
  AppLocalizations l10n,
) {
  return switch (error) {
    InstallmentMathError.invalidInput => l10n.installmentScheduleInvalid,
    InstallmentMathError.paidMonth => l10n.installmentPaidMonthLocked,
    InstallmentMathError.amountTooSmall => l10n.installmentAmountTooSmall,
    InstallmentMathError.onlyUnpaid => l10n.installmentOnlyUnpaid,
    InstallmentMathError.tooHigh => l10n.installmentTooHigh,
    InstallmentMathError.belowPaid => l10n.installmentBelowPaid,
  };
}
