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
        builder: (context, child) => ListenableBuilder(
          listenable: router.routerDelegate,
          builder: (context, _) {
            final path = router.routerDelegate.currentConfiguration.uri.path;
            final width = MediaQuery.sizeOf(context).width;
            final scale = path == '/login' ? 0.85 : (width >= 1024 ? 1.2 : 1.0);
            return UiZoom(
              scale: scale,
              child: AppConnectivityFrame(
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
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

/// Scales the whole UI like browser zoom (Ctrl +/-): the app lays out in a
/// virtual viewport of `size / scale` and is then painted at `scale`.
class UiZoom extends StatelessWidget {
  const UiZoom({super.key, required this.scale, required this.child});

  final double scale;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (scale == 1) return child;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth / scale;
        final height = constraints.maxHeight / scale;
        final media = MediaQuery.of(context);
        return ClipRect(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: width,
            maxWidth: width,
            minHeight: height,
            maxHeight: height,
            child: Transform.scale(
              scale: scale,
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                height: height,
                child: MediaQuery(
                  data: media.copyWith(size: Size(width, height)),
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
