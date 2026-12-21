import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/core/models.dart';
import 'package:shopstock/core/router.dart';
import 'package:shopstock/features/auth/auth_controller.dart';
import 'package:shopstock/l10n/gen/app_localizations.dart';

AppProfile _profile(UserRole role) => AppProfile(
  id: 'u1',
  fullName: role == UserRole.admin ? 'Owner' : 'Cashier',
  role: role,
  active: true,
);

void main() {
  group('adminDestinations', () {
    test('has the 10 fixed sidebar destinations in order', () {
      final l10n = lookupAppLocalizations(const Locale('en'));
      final destinations = adminDestinations(l10n);
      expect(destinations.map((d) => d.label).toList(), [
        'Dashboard',
        'Sales',
        'Inventory',
        'Phones',
        'Installments',
        'Udhaar',
        'Customers',
        'Reports',
        'More',
        'Settings',
      ]);
    });
  });

  group('appRedirect', () {
    final admin = _profile(UserRole.admin);
    final employee = _profile(UserRole.employee);

    test('admin starts at /home, employee at /sell', () {
      expect(
        appRedirect(status: AuthStatus.signedIn, profile: admin, loc: '/'),
        '/home',
      );
      expect(
        appRedirect(status: AuthStatus.signedIn, profile: employee, loc: '/'),
        '/sell',
      );
    });

    test('employee is redirected away from every admin area', () {
      for (final loc in [
        '/home',
        '/sales',
        '/sales/new',
        '/stock',
        '/stock/product/p1',
        '/phones',
        '/phones/p1',
        '/installments',
        '/installments/pl1',
        '/udhaar',
        '/udhaar/c1',
        '/customers',
        '/customers/c1',
        '/reports',
        '/more',
        '/more/team',
        '/settings',
      ]) {
        expect(
          appRedirect(status: AuthStatus.signedIn, profile: employee, loc: loc),
          '/sell',
          reason: loc,
        );
      }
    });

    test('admin is redirected from employee area to /home', () {
      for (final loc in ['/sell', '/new-sale', '/stock-lookup', '/my-sales']) {
        expect(
          appRedirect(status: AuthStatus.signedIn, profile: admin, loc: loc),
          '/home',
          reason: loc,
        );
      }
    });

    test('admin can open every new admin section', () {
      for (final loc in [
        '/home',
        '/sales',
        '/stock',
        '/phones',
        '/phones/p1',
        '/installments',
        '/installments/pl1',
        '/udhaar',
        '/customers',
        '/customers/c1',
        '/reports',
        '/more',
        '/more/team',
        '/settings',
      ]) {
        expect(
          appRedirect(status: AuthStatus.signedIn, profile: admin, loc: loc),
          isNull,
          reason: loc,
        );
      }
    });

    test('signed-out states keep login and splash guards', () {
      expect(
        appRedirect(
          status: AuthStatus.signedOut,
          profile: null,
          loc: '/phones',
        ),
        '/login',
      );
      expect(
        appRedirect(status: AuthStatus.unknown, profile: null, loc: '/login'),
        '/',
      );
      expect(
        appRedirect(
          status: AuthStatus.turnedOff,
          profile: null,
          loc: '/login',
        ),
        '/turned-off',
      );
    });
  });
}
