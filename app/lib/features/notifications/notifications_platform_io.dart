// ShopStock — local alerts, tray and Android notifications.
//
// Imported through `app_notifications.dart` only on platforms with dart:io
// (Android + Windows). On web the stub module is used instead.

import 'dart:async';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:local_notifier/local_notifier.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

void Function(String route)? _onOpenRoute;
bool _initialized = false;
int _nextNotificationId = 1000;
bool _trayReady = false;

// ---------------------------------------------------------------------------
// Platform startup (before runApp)
// ---------------------------------------------------------------------------

Future<void> bootstrapPlatform() async {
  if (!Platform.isWindows) return;
  try {
    await windowManager.ensureInitialized();
  } catch (_) {
    // Window manager is optional; the app still runs without it.
  }
}

// ---------------------------------------------------------------------------
// Init
// ---------------------------------------------------------------------------

Future<void> initNotifications({
  required void Function(String route) onOpenRoute,
  required String openLabel,
  required String quitLabel,
}) async {
  _onOpenRoute = onOpenRoute;
  if (_initialized) return;
  _initialized = true;
  if (Platform.isWindows) {
    await _initWindows(openLabel, quitLabel);
  } else if (Platform.isAndroid) {
    await _initAndroid();
  }
}

// ---------------------------------------------------------------------------
// Windows: tray + toast
// ---------------------------------------------------------------------------

final _winListener = _WindowsShellListener();

Future<void> _initWindows(String openLabel, String quitLabel) async {
  try {
    windowManager.addListener(_winListener);
    await windowManager.setPreventClose(true);
  } catch (_) {}
  try {
    await localNotifier.setup(
      appName: 'ShopStock',
      shortcutPolicy: ShortcutPolicy.requireCreate,
    );
  } catch (_) {}
  try {
    await trayManager.setIcon('assets/icons/tray_icon.ico');
    await trayManager.setToolTip('ShopStock');
    final menu = Menu(
      items: [
        MenuItem(
          key: 'open',
          label: openLabel,
          onClick: (_) => _showMainWindow(),
        ),
        MenuItem.separator(),
        MenuItem(
          key: 'quit',
          label: quitLabel,
          onClick: (_) => _quitApp(),
        ),
      ],
    );
    await trayManager.setContextMenu(menu);
    trayManager.addListener(_winListener);
    _trayReady = true;
  } catch (_) {}
}

Future<void> _showMainWindow() async {
  try {
    await windowManager.show();
    await windowManager.focus();
  } catch (_) {}
}

Future<void> _quitApp() async {
  try {
    if (_trayReady) await trayManager.destroy();
  } catch (_) {}
  try {
    await windowManager.setPreventClose(false);
    await windowManager.destroy();
  } catch (_) {}
}

class _WindowsShellListener with WindowListener, TrayListener {
  @override
  void onWindowClose() {
    // Closing the window keeps the app in the tray so alerts still arrive.
    unawaited(windowManager.hide());
  }

  @override
  void onTrayIconMouseDown() {
    unawaited(_showMainWindow());
  }

  @override
  void onTrayIconRightMouseDown() {
    unawaited(trayManager.popUpContextMenu());
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    if (menuItem.key == 'open') unawaited(_showMainWindow());
    if (menuItem.key == 'quit') unawaited(_quitApp());
  }
}

// ---------------------------------------------------------------------------
// Android: local notifications
// ---------------------------------------------------------------------------

final FlutterLocalNotificationsPlugin _local =
    FlutterLocalNotificationsPlugin();

const _alertsChannel = AndroidNotificationChannel(
  'shopstock_alerts',
  'ShopStock alerts',
  description: 'New sales and low stock alerts',
  importance: Importance.high,
);

const _alertsChannelId = 'shopstock_alerts';

Future<void> _initAndroid() async {
  try {
    await _local.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (response) {
        final route = response.payload;
        if (route != null && route.isNotEmpty) _openRoute(route);
      },
    );
    final android = _local.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(_alertsChannel);
    await android?.requestNotificationsPermission();
  } catch (_) {
    // Notifications unavailable/denied: the app keeps working.
  }
}

Future<void> _showAndroidLocal({
  required String title,
  required String body,
  String? route,
}) async {
  try {
    await _local.show(
      _nextNotificationId++,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _alertsChannelId,
          'ShopStock alerts',
          channelDescription: 'New sales and low stock alerts',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: route ?? '',
    );
  } catch (_) {}
}

void _openRoute(String route) {
  _onOpenRoute?.call(route);
}

// ---------------------------------------------------------------------------
// Local alerts triggered by live Supabase events (Android + Windows)
// ---------------------------------------------------------------------------

Future<void> showLocalAlert({
  required String title,
  required String body,
  String? route,
}) async {
  if (Platform.isWindows) {
    try {
      final notification = LocalNotification(
        identifier: 'shopstock-${DateTime.now().microsecondsSinceEpoch}',
        title: title,
        body: body,
      );
      notification.onClick = () {
        if (route != null && route.isNotEmpty) _openRoute(route);
        unawaited(_showMainWindow());
      };
      await localNotifier.notify(notification);
    } catch (_) {}
  } else if (Platform.isAndroid) {
    await _showAndroidLocal(title: title, body: body, route: route);
  }
}
