import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/core/models.dart';
import 'package:shopstock/core/theme.dart';
import 'package:shopstock/l10n/gen/app_localizations.dart';
import 'package:shopstock/shared/widgets/account_menu_button.dart';

const _profile = AppProfile(
  id: 'e1',
  fullName: 'Ali Khan',
  role: UserRole.employee,
  active: true,
  username: 'ali',
);

Widget _wrap(Widget child) => MaterialApp(
  theme: ShopTheme.light(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('avatar menu exposes account settings and logout', (
    tester,
  ) async {
    var accountTaps = 0;
    var logoutTaps = 0;
    await tester.pumpWidget(
      _wrap(
        AccountMenuButton(
          profile: _profile,
          avatarOnly: true,
          onAccount: () => accountTaps++,
          onLogout: () => logoutTaps++,
        ),
      ),
    );

    expect(find.byTooltip('Account menu'), findsOneWidget);
    await tester.tap(find.byTooltip('Account menu'));
    await tester.pumpAndSettle();

    expect(find.text('Account settings'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);

    await tester.tap(find.text('Account settings'));
    await tester.pumpAndSettle();
    expect(accountTaps, 1);

    await tester.tap(find.byTooltip('Account menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(logoutTaps, 1);
  });

  testWidgets('expanded account menu shows name, role and username', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        SizedBox(
          width: 200,
          child: AccountMenuButton(
            profile: _profile,
            onAccount: () {},
            onLogout: () {},
          ),
        ),
      ),
    );

    expect(find.text('Ali Khan'), findsOneWidget);
    expect(find.text('Counter'), findsOneWidget);
    expect(find.byTooltip('Account menu'), findsOneWidget);

    await tester.tap(find.byTooltip('Account menu'));
    await tester.pumpAndSettle();
    expect(find.text('@ali · Counter'), findsOneWidget);
  });
}
