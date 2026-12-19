import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/core/connectivity_provider.dart';
import 'package:shopstock/core/theme.dart';
import 'package:shopstock/l10n/gen/app_localizations.dart';
import 'package:shopstock/shared/widgets/connection_status_indicator.dart';

Widget _wrap(ConnectionStatus status) => MaterialApp(
  theme: ShopTheme.light(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: Center(child: ConnectionStatusSignal(status: status)),
  ),
);

void main() {
  const labels = {
    ConnectionStatus.connected: 'Connected',
    ConnectionStatus.connecting: 'Connecting…',
    ConnectionStatus.disconnected: 'No internet',
  };

  for (final entry in labels.entries) {
    testWidgets('draws ${entry.key.name} signal with tooltip', (tester) async {
      await tester.pumpWidget(_wrap(entry.key));

      expect(find.byTooltip(entry.value), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ConnectionStatusSignal),
          matching: find.byType(CustomPaint),
        ),
        findsOneWidget,
      );

      // Let the signal animation advance without errors.
      await tester.pump(const Duration(milliseconds: 350));
    });
  }

  testWidgets('switches animation when status changes', (tester) async {
    await tester.pumpWidget(_wrap(ConnectionStatus.connected));
    expect(find.byTooltip('Connected'), findsOneWidget);

    await tester.pumpWidget(_wrap(ConnectionStatus.disconnected));
    expect(find.byTooltip('No internet'), findsOneWidget);

    await tester.pumpWidget(_wrap(ConnectionStatus.connecting));
    expect(find.byTooltip('Connecting…'), findsOneWidget);
  });
}
