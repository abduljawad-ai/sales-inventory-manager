import 'notifications_platform_stub.dart'
    if (dart.library.io) 'notifications_platform_io.dart' as platform;

/// Small facade over Android local notifications and the Windows
/// tray/toasts. On platforms without dart:io these calls do nothing.
class AppNotifications {
  const AppNotifications._();

  static Future<void> bootstrapPlatform() => platform.bootstrapPlatform();

  static Future<void> init({
    required void Function(String route) onOpenRoute,
    required String openLabel,
    required String quitLabel,
  }) {
    return platform.initNotifications(
      onOpenRoute: onOpenRoute,
      openLabel: openLabel,
      quitLabel: quitLabel,
    );
  }

  static Future<void> showLocal({
    required String title,
    required String body,
    String? route,
  }) {
    return platform.showLocalAlert(title: title, body: body, route: route);
  }
}
