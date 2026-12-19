import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/core/theme.dart';
import 'package:shopstock/l10n/gen/app_localizations.dart';
import 'package:shopstock/shared/widgets/view_toggle.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: ShopTheme.light(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('ViewToggle shows labels and reports list/grid taps', (
    tester,
  ) async {
    final changes = <bool>[];
    await tester.pumpWidget(
      _wrap(
        ViewToggle(
          grid: true,
          compact: false,
          onChanged: changes.add,
        ),
      ),
    );

    expect(find.byTooltip('List'), findsOneWidget);
    expect(find.byTooltip('Grid'), findsOneWidget);
    expect(find.text('List'), findsOneWidget);
    expect(find.text('Grid'), findsOneWidget);

    await tester.tap(find.byTooltip('List'));
    await tester.pump();
    await tester.tap(find.byTooltip('Grid'));
    await tester.pump();

    expect(changes, [false, true]);
  });

  testWidgets('compact ViewToggle keeps icon tooltips without visible labels', (
    tester,
  ) async {
    final changes = <bool>[];
    await tester.pumpWidget(
      _wrap(
        ViewToggle(
          grid: false,
          compact: true,
          onChanged: changes.add,
        ),
      ),
    );

    expect(find.byTooltip('List'), findsOneWidget);
    expect(find.byTooltip('Grid'), findsOneWidget);
    expect(find.text('List'), findsNothing);
    expect(find.text('Grid'), findsNothing);

    await tester.tap(find.byTooltip('Grid'));
    await tester.pump();
    expect(changes, [true]);
  });
}
