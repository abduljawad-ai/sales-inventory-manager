// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'ShopStock';

  @override
  String get loginTitle => 'Welcome back';

  @override
  String get loginSubtitle => 'Sign in to see your shop.';

  @override
  String get usernameLabel => 'Username';

  @override
  String get passwordLabel => 'Password';

  @override
  String get rememberMe => 'Remember me';

  @override
  String get signIn => 'Sign in';

  @override
  String get signingIn => 'Signing in…';

  @override
  String get loginMissingFields => 'Please type your username and password.';

  @override
  String get loginWrongDetails => 'That username or password is not right.';

  @override
  String get loginNoInternet => 'No internet. Please try again when connected.';

  @override
  String get loginProblem => 'Could not sign in. Please try again.';

  @override
  String get accountTurnedOff => 'This account is turned off. Ask the owner.';

  @override
  String get logout => 'Log out';

  @override
  String get navHome => 'Home';

  @override
  String get navStock => 'Stock';

  @override
  String get navSales => 'Sales';

  @override
  String get navMore => 'More';

  @override
  String get navSell => 'Sell';

  @override
  String get navMySales => 'My sales';

  @override
  String get homeEmpty => 'Today\'s numbers will appear here.';

  @override
  String get stockEmpty => 'Your stock will appear here.';

  @override
  String get salesEmpty => 'Sales will appear here.';

  @override
  String get moreTitle => 'More';

  @override
  String get versionLabel => 'Version';

  @override
  String get offlineBanner => 'No internet. Showing saved items.';

  @override
  String get ownerLabel => 'Owner';

  @override
  String get employeeLabel => 'Employee';

  @override
  String get loading => 'Loading…';

  @override
  String get somethingWentWrong => 'Something went wrong. Please try again.';

  @override
  String get tryAgain => 'Try again';

  @override
  String get backToSignIn => 'Back to sign in';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get outOfStock => 'Out of stock';

  @override
  String get lowStock => 'Low stock';

  @override
  String get setupTitle => 'Setup needed';

  @override
  String get setupMessage =>
      'Start the app with SUPABASE_URL and SUPABASE_ANON_KEY. See the README.';
}
