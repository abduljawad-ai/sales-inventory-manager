import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/account_screen.dart';
import '../features/auth/auth_controller.dart';
import '../features/auth/auth_providers.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/turned_off_screen.dart';
import '../features/customers/customer_profile_screen.dart';
import '../features/customers/customers_screen.dart';
import '../features/phones/phone_history_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/inventory/product_detail_screen.dart';
import '../features/inventory/product_form_screen.dart';
import '../features/inventory/stock_screen.dart';
import '../features/sales/my_sales_screen.dart';
import '../features/sales/sale_detail_screen.dart';
import '../features/sales/sales_screen.dart';
import '../features/sales/sell_screen.dart';
import '../features/settings/export_screen.dart';
import '../features/settings/more_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/team/team_screen.dart';
import '../features/udhaar/udhaar_customer_screen.dart';
import '../features/udhaar/udhaar_screen.dart';
import '../l10n/gen/app_localizations.dart';
import '../shared/widgets/app_shell.dart';
import 'splash_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authControllerProvider);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: auth,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final status = auth.status;

      switch (status) {
        case AuthStatus.unknown:
          return loc == '/' ? null : '/';
        case AuthStatus.turnedOff:
          return loc == '/turned-off' ? null : '/turned-off';
        case AuthStatus.signedOut:
          return loc == '/login' ? null : '/login';
        case AuthStatus.signedIn:
          break;
      }

      final profile = auth.profile;
      if (profile == null) return '/';

      final isAdmin = profile.isAdmin;
      if (loc == '/' || loc == '/login' || loc == '/turned-off') {
        return isAdmin ? '/home' : '/sell';
      }

      final adminPaths = {'/home', '/stock', '/sales', '/udhaar', '/more'};
      final employeePaths = {'/sell', '/my-sales', '/account'};
      final inAdminArea =
          adminPaths.contains(loc) ||
          loc.startsWith('/stock/') ||
          loc.startsWith('/sales/') ||
          loc.startsWith('/udhaar/') ||
          loc.startsWith('/more/');
      final inEmployeeArea =
          employeePaths.contains(loc) || loc.startsWith('/my-sales/');
      if (isAdmin && inEmployeeArea) return '/home';
      if (!isAdmin && inAdminArea) return '/sell';
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/turned-off',
        builder: (context, state) => const TurnedOffScreen(),
      ),
      GoRoute(
        path: '/account-settings',
        builder: (context, state) => const AccountScreen(showBack: true),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          final l10n = AppLocalizations.of(context);
          return AppShell(
            navigationShell: navigationShell,
            location: state.uri.path,
            destinations: [
              AppDestination(
                label: l10n.navHome,
                icon: Icons.home_outlined,
                selectedIcon: Icons.home,
              ),
              AppDestination(
                label: l10n.navStock,
                icon: Icons.inventory_2_outlined,
                selectedIcon: Icons.inventory_2,
              ),
              AppDestination(
                label: l10n.navSales,
                icon: Icons.receipt_long_outlined,
                selectedIcon: Icons.receipt_long,
              ),
              AppDestination(
                label: l10n.navUdhaar,
                icon: Icons.account_balance_wallet_outlined,
                selectedIcon: Icons.account_balance_wallet,
              ),
              AppDestination(
                label: l10n.navMore,
                icon: Icons.tune,
                selectedIcon: Icons.tune,
              ),
            ],
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/stock',
                builder: (context, state) {
                  final lowStock = state.uri.queryParameters['lowStock'] == '1';
                  return StockScreen(
                    key: ValueKey('stock-$lowStock'),
                    initialLowStock: lowStock,
                  );
                },
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (context, state) => const ProductFormScreen(),
                  ),
                  GoRoute(
                    path: 'product/:id',
                    builder: (context, state) => ProductDetailScreen(
                      productId: state.pathParameters['id']!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (context, state) => ProductFormScreen(
                          productId: state.pathParameters['id']!,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/sales',
                builder: (context, state) => const SalesScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (context, state) => SaleDetailScreen(
                      saleId: state.pathParameters['id']!,
                      admin: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/udhaar',
                builder: (context, state) => const UdhaarScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (context, state) => UdhaarCustomerScreen(
                      customerId: state.pathParameters['id']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/more',
                builder: (context, state) => const MoreScreen(),
                routes: [
                  GoRoute(
                    path: 'customers',
                    builder: (context, state) => const CustomersScreen(),
                    routes: [
                      GoRoute(
                        path: ':id',
                        builder: (context, state) => CustomerProfileScreen(
                          customerId: state.pathParameters['id']!,
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'phones',
                    builder: (context, state) => const PhoneHistoryScreen(),
                    routes: [
                      GoRoute(
                        path: ':productId',
                        builder: (context, state) => PhoneHistoryScreen(
                          productId: state.pathParameters['productId'],
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'team',
                    builder: (context, state) => const TeamScreen(),
                  ),
                  GoRoute(
                    path: 'settings',
                    builder: (context, state) => const SettingsScreen(),
                  ),
                  GoRoute(
                    path: 'export',
                    builder: (context, state) => const ExportScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          final l10n = AppLocalizations.of(context);
          return AppShell(
            navigationShell: navigationShell,
            location: state.uri.path,
            destinations: [
              AppDestination(
                label: l10n.navSell,
                icon: Icons.point_of_sale_outlined,
                selectedIcon: Icons.point_of_sale,
              ),
              AppDestination(
                label: l10n.navMySales,
                icon: Icons.receipt_outlined,
                selectedIcon: Icons.receipt,
              ),
              AppDestination(
                label: l10n.accountTitle,
                icon: Icons.person_outline,
                selectedIcon: Icons.person,
              ),
            ],
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/sell',
                builder: (context, state) => const SellScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/my-sales',
                builder: (context, state) => const MySalesScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (context, state) =>
                        SaleDetailScreen(saleId: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/account',
                builder: (context, state) => const AccountScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
