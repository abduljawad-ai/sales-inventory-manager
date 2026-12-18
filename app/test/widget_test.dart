import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/core/theme.dart';
import 'package:shopstock/features/auth/auth_controller.dart';
import 'package:shopstock/features/auth/auth_providers.dart';
import 'package:shopstock/features/auth/login_screen.dart';
import 'package:shopstock/l10n/gen/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuth extends AuthController {
  _FakeAuth()
      : super(
          SupabaseClient(
            'https://example.supabase.co',
            'test-anon-key',
            authOptions: const AuthClientOptions(autoRefreshToken: false),
          ),
        );

  @override
  AuthStatus get status => AuthStatus.signedOut;

  @override
  Future<SignInError?> signIn({
    required String username,
    required String password,
    required bool rememberMe,
  }) async {
    if (username.trim().isEmpty || password.isEmpty) {
      return SignInError.missingFields;
    }
    return SignInError.wrongDetails;
  }
}

Widget _app() => ProviderScope(
      overrides: [authControllerProvider.overrideWithValue(_FakeAuth())],
      child: MaterialApp(
        theme: ShopTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const LoginScreen(),
      ),
    );

void main() {
  testWidgets('login screen renders fields and remember-me on by default',
      (tester) async {
    await tester.pumpWidget(_app());

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Username'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Password'), findsOneWidget);
    expect(find.text('Remember me'), findsOneWidget);

    final checkbox = tester.widget<Checkbox>(find.byType(Checkbox));
    expect(checkbox.value, isTrue);
    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
  });

  testWidgets('empty submit shows plain-words message', (tester) async {
    await tester.pumpWidget(_app());

    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Please type your username and password.'), findsOneWidget);
  });

  testWidgets('wrong details shows plain-words message', (tester) async {
    await tester.pumpWidget(_app());

    await tester.enterText(
      find.widgetWithText(TextField, 'Username'),
      'ali',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Password'),
      'secret',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('That username or password is not right.'), findsOneWidget);
  });

  testWidgets('password can be shown and hidden', (tester) async {
    await tester.pumpWidget(_app());

    expect(find.byTooltip('Show password'), findsOneWidget);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(find.byTooltip('Hide password'), findsOneWidget);
  });
}
