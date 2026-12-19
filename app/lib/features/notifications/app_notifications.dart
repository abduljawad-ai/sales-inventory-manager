import 'notifications_platform_stub.dart'
    if (dart.library.io) 'notifications_platform_io.dart' as platform;

/// Small facade over Android FCM/local notifications and the Windows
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

  static Future<void> syncSession({
    required String? userId,
    required bool isAdmin,
  }) {
    return platform.syncNotificationSession(
      userId: userId,
      isAdmin: isAdmin,
    );
  }

  static Future<void> clearToken() => platform.clearNotificationToken();

  static Future<void> showLocal({
    required String title,
    required String body,
    String? route,
  }) {
    return platform.showLocalAlert(title: title, body: body, route: route);
  }
}
