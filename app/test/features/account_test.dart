import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/core/models.dart';
import 'package:shopstock/core/theme.dart';
import 'package:shopstock/features/auth/account_screen.dart';
import 'package:shopstock/features/auth/auth_controller.dart';
import 'package:shopstock/features/auth/auth_providers.dart';
import 'package:shopstock/l10n/gen/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _ProfileNotifier extends AuthProfileNotifier {
  @override
  AppProfile? build() => const AppProfile(
    id: 'e1',
    fullName: 'Ali Khan',
    role: UserRole.employee,
    active: true,
    username: 'ali',
  );
}

class _FakeAuth extends AuthController {
  _FakeAuth({this.passwordResult}) : super(_client);

  static final SupabaseClient _client = SupabaseClient(
    'https://example.supabase.co',
    'test-anon-key',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );

  final PasswordChangeError? passwordResult;
  final List<String> passwords = [];
  int signOutCalls = 0;

  @override
  Future<PasswordChangeError?> changePassword(String newPassword) async {
    passwords.add(newPassword);
    return passwordResult;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }
}

Widget _wrap(_FakeAuth auth) => ProviderScope(
  overrides: [
    authControllerProvider.overrideWithValue(auth),
    authProfileProvider.overrideWith(_ProfileNotifier.new),
  ],
  child: MaterialApp(
    theme: ShopTheme.light(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: const AccountScreen(),
  ),
);

void main() {
  testWidgets('account screen shows profile, change password and logout', (
    tester,
  ) async {
    final auth = _FakeAuth();
    await tester.pumpWidget(_wrap(auth));
    await tester.pumpAndSettle();

    expect(find.text('Ali Khan'), findsOneWidget);
    expect(find.text('@ali'), findsOneWidget);
    expect(find.text('Employee'), findsOneWidget);
    expect(find.text('Change password'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Log out'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Log out'));
    await tester.pumpAndSettle();
    expect(auth.signOutCalls, 1);
  });

  testWidgets('change password checks mismatch, length and success', (
    tester,
  ) async {
    final auth = _FakeAuth();
    await tester.pumpWidget(_wrap(auth));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(ListTile));
    await tester.pumpAndSettle();

    final newField = find.widgetWithText(TextField, 'New password');
    final confirmField = find.widgetWithText(
      TextField,
      'Type new password again',
    );
    final save = find.widgetWithText(FilledButton, 'Change password');

    await tester.enterText(newField, '123');
    await tester.enterText(confirmField, '123');
    await tester.tap(save);
    await tester.pump();
    expect(
      find.text('Password must be at least 6 characters.'),
      findsOneWidget,
    );
    expect(auth.passwords, isEmpty);

    await tester.enterText(newField, 'secret1');
    await tester.enterText(confirmField, 'secret2');
    await tester.tap(save);
    await tester.pump();
    expect(find.text('Those passwords do not match.'), findsOneWidget);
    expect(auth.passwords, isEmpty);

    await tester.enterText(confirmField, 'secret1');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(auth.passwords, ['secret1']);
    expect(find.text('Password changed.'), findsOneWidget);
  });

  testWidgets('change password shows server failure in plain words', (
    tester,
  ) async {
    final auth = _FakeAuth(passwordResult: PasswordChangeError.problem);
    await tester.pumpWidget(_wrap(auth));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(ListTile));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'New password'),
      'secret1',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Type new password again'),
      'secret1',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
    await tester.pumpAndSettle();

    expect(
      find.text('Could not change your password. Please try again.'),
      findsOneWidget,
    );
  });
}
