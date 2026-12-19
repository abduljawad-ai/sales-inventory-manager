// Web / non-IO stub. Everything is a safe no-op so web preview and widget
// tests compile without platform plugins.
Future<void> bootstrapPlatform() async {}

Future<void> initNotifications({
  required void Function(String route) onOpenRoute,
  required String openLabel,
  required String quitLabel,
}) async {}

Future<void> syncNotificationSession({
  required String? userId,
  required bool isAdmin,
}) async {}

Future<void> clearNotificationToken() async {}

Future<void> showLocalAlert({
  required String title,
  required String body,
  String? route,
}) async {}
