import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/features/sales/sales_providers.dart';
import 'package:shopstock/l10n/gen/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  test('insufficient stock error becomes a plain-words line', () {
    final err = PostgrestException(
      message: 'insufficient stock for Samsung A12 panel',
    );
    expect(
      saleErrorMessage(err, l10n),
      'Not enough stock for Samsung A12 panel.',
    );
  });

  test('inactive product error becomes product unavailable', () {
    final err = PostgrestException(message: 'product not found or inactive');
    expect(saleErrorMessage(err, l10n), 'This product is no longer available.');
  });

  test('empty sale error becomes cart empty message', () {
    final err = PostgrestException(message: 'sale needs at least one item');
    expect(
      saleErrorMessage(err, l10n),
      'Please add something to the cart first.',
    );
  });

  test('network error becomes no internet message', () {
    final err = Exception('SocketException: Failed host lookup');
    expect(
      saleErrorMessage(err, l10n),
      'No internet. Please try again when connected.',
    );
  });
}
