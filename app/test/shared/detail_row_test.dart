import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/core/theme.dart';
import 'package:shopstock/shared/widgets/detail_row.dart';

Widget _wrap({required double width}) => MaterialApp(
  theme: ShopTheme.light(),
  home: Scaffold(
    body: Center(
      child: SizedBox(
        width: width,
        child: const DetailRow(label: 'Customer', child: Text('Ali Raza')),
      ),
    ),
  ),
);

void main() {
  testWidgets('DetailRow stacks label above value on narrow phones', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(width: 300));

    expect(find.text('Customer'), findsOneWidget);
    expect(find.text('Ali Raza'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(DetailRow), matching: find.byType(Column)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(DetailRow), matching: find.byType(Row)),
      findsNothing,
    );
  });

  testWidgets('DetailRow uses one row from the stacking breakpoint up', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(width: 400));

    expect(find.text('Customer'), findsOneWidget);
    expect(find.text('Ali Raza'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(DetailRow), matching: find.byType(Row)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(DetailRow), matching: find.byType(Column)),
      findsNothing,
    );
  });

  testWidgets('DetailRow breakpoint matches the documented 340 width', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(width: 339));
    expect(
      find.descendant(of: find.byType(DetailRow), matching: find.byType(Column)),
      findsOneWidget,
    );

    await tester.pumpWidget(_wrap(width: 340));
    expect(
      find.descendant(of: find.byType(DetailRow), matching: find.byType(Row)),
      findsOneWidget,
    );
  });
}
