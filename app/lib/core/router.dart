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
import '../features/phones/buy_phone_screen.dart';
import '../features/phones/phone_form_screen.dart';
import '../features/phones/phone_history_screen.dart';
import '../features/phones/phones_screen.dart';
import '../features/reports/reports_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/inventory/product_detail_screen.dart';
import '../features/inventory/product_form_screen.dart';
import '../features/inventory/stock_lookup_screen.dart';
import '../features/inventory/stock_screen.dart';
import '../features/installments/installments_screen.dart';
import '../features/installments/plan_detail_screen.dart';
import '../features/sales/my_sales_screen.dart';
import '../features/sales/sale_detail_screen.dart';
import '../features/sales/sales_screen.dart';
import '../features/sales/checkout_sheet.dart';
import '../features/sales/sell_screen.dart';
import '../features/settings/export_screen.dart';
import '../features/settings/more_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/team/team_screen.dart';
import '../features/udhaar/udhaar_customer_screen.dart';
import '../features/udhaar/udhaar_screen.dart';
import '../features/udhaar/udhar_lookup_screen.dart';
import '../l10n/gen/app_localizations.dart';
import 'models.dart';
import '../shared/widgets/app_shell.dart';
import 'splash_screen.dart';

/// Where an app route should go for the current auth state and location.
/// Pure so it can be unit-tested without a live Supabase session.
String? appRedirect({
  required AuthStatus status,
  required AppProfile? profile,
  required String loc,
}) {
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

  if (profile == null) return '/';

  final isAdmin = profile.isAdmin;
  if (loc == '/' || loc == '/login' || loc == '/turned-off') {
    return isAdmin ? '/home' : '/sell';
  }

  const adminPaths = {
    '/home',
    '/stock',
    '/sales',
    '/phones',
    '/installments',
    '/udhaar',
    '/customers',
    '/reports',
    '/more',
    '/settings',
  };
  const employeePaths = {
    '/sell',
    '/new-sale',
    '/stock-lookup',
    '/my-sales',
    '/udhar-lookup',
    '/account',
  };
  final inAdminArea =
      adminPaths.contains(loc) ||
      loc.startsWith('/stock/') ||
      loc.startsWith('/sales/') ||
      loc.startsWith('/phones/') ||
      loc.startsWith('/installments/') ||
      loc.startsWith('/udhaar/') ||
      loc.startsWith('/customers/') ||
      loc.startsWith('/more/');
  final inEmployeeArea =
      employeePaths.contains(loc) || loc.startsWith('/my-sales/');
  if (isAdmin && inEmployeeArea) return '/home';
  if (!isAdmin && inAdminArea) return '/sell';
  return null;
}

/// Admin sidebar destinations in their fixed order (10 items).
List<AppDestination> adminDestinations(AppLocalizations l10n) => [
  AppDestination(
    label: l10n.navDashboard,
    icon: Icons.space_dashboard_outlined,
    selectedIcon: Icons.space_dashboard,
  ),
  AppDestination(
    label: l10n.navSales,
    icon: Icons.trending_up_outlined,
    selectedIcon: Icons.trending_up,
  ),
  AppDestination(
    label: l10n.navInventory,
    icon: Icons.inventory_2_outlined,
    selectedIcon: Icons.inventory_2,
  ),
  AppDestination(
    label: l10n.navPhones,
    icon: Icons.phone_iphone_outlined,
    selectedIcon: Icons.phone_iphone,
  ),
  AppDestination(
    label: l10n.navInstallments,
    icon: Icons.event_repeat_outlined,
    selectedIcon: Icons.event_repeat,
  ),
  AppDestination(
    label: l10n.navUdhaar,
    icon: Icons.account_balance_wallet_outlined,
    selectedIcon: Icons.account_balance_wallet,
  ),
  AppDestination(
    label: l10n.navCustomers,
    icon: Icons.people_outline,
    selectedIcon: Icons.people,
  ),
  AppDestination(
    label: l10n.navReports,
    icon: Icons.description_outlined,
    selectedIcon: Icons.description,
  ),
  AppDestination(
    label: l10n.navMore,
    icon: Icons.more_horiz,
    selectedIcon: Icons.more_horiz,
  ),
  AppDestination(
    label: l10n.navSettings,
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings,
  ),
];

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authControllerProvider);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: auth,
    redirect: (context, state) {
      return appRedirect(
        status: auth.status,
        profile: auth.profile,
        loc: state.matchedLocation,
      );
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
      GoRoute(path: '/employees', redirect: (context, state) => '/more/team'),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          final l10n = AppLocalizations.of(context);
          return AppShell(
            navigationShell: navigationShell,
            location: state.uri.path,
            destinations: adminDestinations(l10n),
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
                path: '/sales',
                builder: (context, state) => const SalesScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (context, state) => const NewSaleScreen(),
                  ),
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
                path: '/phones',
                builder: (context, state) => const PhonesScreen(),
                routes: [
                  GoRoute(
                    path: 'add',
                    builder: (context, state) => const PhoneFormScreen(),
                  ),
                  GoRoute(
                    path: 'buy',
                    builder: (context, state) => const BuyPhoneScreen(),
                  ),
                  GoRoute(
                    path: ':productId',
                    builder: (context, state) => PhoneHistoryScreen(
                      productId: state.pathParameters['productId'],
                    ),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (context, state) => PhoneFormScreen(
                          productId: state.pathParameters['productId'],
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
                path: '/installments',
                builder: (context, state) => const InstallmentsScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (context, state) => PlanDetailScreen(
                      planId: state.pathParameters['id']!,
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
                path: '/customers',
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
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/reports',
                builder: (context, state) => const ReportsScreen(),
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
                    path: 'team',
                    builder: (context, state) => const TeamScreen(),
                  ),
                  GoRoute(
                    path: 'export',
                    builder: (context, state) => const ExportScreen(),
                  ),
                  GoRoute(
                    path: 'settings',
                    redirect: (context, state) => '/settings',
                  ),
                  GoRoute(
                    path: 'customers',
                    redirect: (context, state) => '/customers',
                  ),
                  GoRoute(
                    path: 'customers/:id',
                    redirect: (context, state) =>
                        '/customers/${state.pathParameters['id']}',
                  ),
                  GoRoute(
                    path: 'phones',
                    redirect: (context, state) => '/phones',
                  ),
                  GoRoute(
                    path: 'phones/:productId',
                    redirect: (context, state) =>
                        '/phones/${state.pathParameters['productId']}',
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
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
                label: l10n.navMyShift,
                icon: Icons.point_of_sale,
                selectedIcon: Icons.point_of_sale,
              ),
              AppDestination(
                label: l10n.navNewSale,
                icon: Icons.shopping_cart_outlined,
                selectedIcon: Icons.shopping_cart,
              ),
              AppDestination(
                label: l10n.navStockLookup,
                icon: Icons.inventory_2_outlined,
                selectedIcon: Icons.inventory_2,
              ),
              AppDestination(
                label: l10n.navMySales,
                icon: Icons.receipt_long_outlined,
                selectedIcon: Icons.receipt_long,
              ),
              AppDestination(
                label: l10n.navUdharLookup,
                icon: Icons.account_balance_wallet_outlined,
                selectedIcon: Icons.account_balance_wallet,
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
                path: '/new-sale',
                builder: (context, state) => const NewSaleScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/stock-lookup',
                builder: (context, state) => const StockLookupScreen(),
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
                path: '/udhar-lookup',
                builder: (context, state) => const UdharLookupScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/account',
        builder: (context, state) => const AccountScreen(),
      ),
    ],
  );
});
