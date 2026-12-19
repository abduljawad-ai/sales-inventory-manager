import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/env.dart';
import 'core/router.dart';
import 'core/sidebar_controller.dart';
import 'core/theme.dart';
import 'features/notifications/app_notifications.dart';
import 'core/theme_controller.dart';
import 'l10n/gen/app_localizations.dart';
import 'shared/widgets/app_connectivity.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!AppEnv.hasSupabase) {
    runApp(const _SetupMissingApp());
    return;
  }

  await AppNotifications.bootstrapPlatform();

  await Supabase.initialize(
    url: AppEnv.supabaseUrl,
    publishableKey: AppEnv.supabaseAnonKey,
  );

  final themeController = ThemeController();
  await themeController.init();
  final sidebarController = SidebarController();
  await sidebarController.init();

  runApp(
    ProviderScope(
      overrides: [
        themeControllerProvider.overrideWithValue(themeController),
        sidebarControllerProvider.overrideWithValue(sidebarController),
      ],
      child: const ShopStockApp(),
    ),
  );
}

class ShopStockApp extends ConsumerWidget {
  const ShopStockApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeController = ref.watch(themeControllerProvider);
    return ListenableBuilder(
      listenable: themeController,
      builder: (context, _) => MaterialApp.router(
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        debugShowCheckedModeBanner: false,
        theme: ShopTheme.light(),
        darkTheme: ShopTheme.dark(),
        themeMode: themeController.mode,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
        builder: (context, child) => AppConnectivityFrame(
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}

/// Shown when the build has no SUPABASE_URL / SUPABASE_ANON_KEY defines.
class _SetupMissingApp extends StatelessWidget {
  const _SetupMissingApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ShopTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) {
          final l10n = AppLocalizations.of(context);
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(ShopTokens.page),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.settings_outlined, size: 56),
                    const SizedBox(height: ShopTokens.lg),
                    Text(
                      l10n.setupTitle,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: ShopTokens.sm),
                    Text(
                      l10n.setupMessage,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
