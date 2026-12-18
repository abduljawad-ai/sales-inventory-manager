import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/core/ids.dart';

void main() {
  test('generateClientRef returns unique UUID v4 strings', () {
    final a = generateClientRef();
    final b = generateClientRef();
    final uuidV4 = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    expect(uuidV4.hasMatch(a), isTrue);
    expect(uuidV4.hasMatch(b), isTrue);
    expect(a, isNot(equals(b)));
  });
}
