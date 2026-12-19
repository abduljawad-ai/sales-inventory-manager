// ShopStock — local notifications, tray and background alerts.
//
// Imported through `app_notifications.dart` only on platforms with dart:io
// (Android + Windows). On web the stub module is used instead.

import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:local_notifier/local_notifier.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/env.dart';

void Function(String route)? _onOpenRoute;
String? _currentAdminId;
bool _initialized = false;
int _nextNotificationId = 1000;
StreamSubscription<RemoteMessage>? _foregroundSub;
StreamSubscription<RemoteMessage>? _openedSub;
StreamSubscription<String>? _tokenSub;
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
// Android: FCM + local notifications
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

@pragma('vm:entry-point')
Future<void> _fcmBackgroundHandler(RemoteMessage message) async {
  // Background notifications with a `notification` payload are shown by the
  // system automatically. Nothing else to do here.
}

Future<void> _initAndroid() async {
  if (!AppEnv.hasFirebase) return;
  try {
    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: AppEnv.firebaseApiKey,
        appId: AppEnv.firebaseAppId,
        messagingSenderId: AppEnv.firebaseSenderId,
        projectId: AppEnv.firebaseProjectId,
      ),
    );
    FirebaseMessaging.onBackgroundMessage(_fcmBackgroundHandler);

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

    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(alert: true, badge: true, sound: true);

    _foregroundSub?.cancel();
    _foregroundSub = FirebaseMessaging.onMessage.listen((message) async {
      final title = message.notification?.title ?? 'ShopStock';
      final body = message.notification?.body ?? '';
      if (body.isEmpty) return;
      await _showAndroidLocal(
        title: title,
        body: body,
        route: _routeForData(message.data),
      );
    });

    _openedSub?.cancel();
    _openedSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
      final route = _routeForData(message.data);
      if (route != null) _openRoute(route);
    });

    final initial = await messaging.getInitialMessage();
    if (initial != null) {
      final route = _routeForData(initial.data);
      if (route != null) {
        Future<void>.delayed(
          const Duration(milliseconds: 600),
          () => _openRoute(route),
        );
      }
    }
  } catch (_) {
    // Firebase not reachable/configured on this device: app keeps working.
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

String? _routeForData(Map<String, dynamic> data) {
  final type = data['type'];
  if (type == 'sale') {
    final id = data['sale_id'];
    if (id is String && id.isNotEmpty) return '/sales/$id';
    return '/sales';
  }
  if (type == 'low_stock') {
    final id = data['product_id'];
    if (id is String && id.isNotEmpty) return '/stock/product/$id';
    return '/stock?lowStock=1';
  }
  return null;
}

void _openRoute(String route) {
  _onOpenRoute?.call(route);
}

// ---------------------------------------------------------------------------
// Token sync (admin Android devices only)
// ---------------------------------------------------------------------------

Future<void> syncNotificationSession({
  required String? userId,
  required bool isAdmin,
}) async {
  if (!Platform.isAndroid || !AppEnv.hasFirebase) return;
  try {
    if (userId != null && isAdmin) {
      if (_currentAdminId == userId) return;
      final messaging = FirebaseMessaging.instance;
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _uploadToken(token, userId);
      }
      _currentAdminId = userId;
      _tokenSub?.cancel();
      // ignore: deprecated_member_use
      _tokenSub = messaging.onTokenRefresh.listen((newToken) async {
        final id = _currentAdminId;
        if (id != null) {
          try {
            await _uploadToken(newToken, id);
          } catch (_) {}
        }
      });
    } else if (_currentAdminId != null) {
      final userIdBefore = _currentAdminId!;
      _currentAdminId = null;
      await _tokenSub?.cancel();
      _tokenSub = null;
      try {
        // ignore: deprecated_member_use
        final token = await FirebaseMessaging.instance.getToken();
        if (token != null && token.isNotEmpty) {
          await _deleteToken(token, userIdBefore);
        }
      } catch (_) {}
    }
  } catch (_) {
    // No Google Play services / offline: skip silently.
  }
}

Future<void> clearNotificationToken() async {
  if (!Platform.isAndroid || !AppEnv.hasFirebase) return;
  final id = _currentAdminId;
  _currentAdminId = null;
  await _tokenSub?.cancel();
  _tokenSub = null;
  if (id == null) return;
  try {
    // ignore: deprecated_member_use
    final token = await FirebaseMessaging.instance.getToken();
    if (token != null && token.isNotEmpty) {
      await _deleteToken(token, id);
    }
  } catch (_) {}
}

Future<void> _uploadToken(String token, String userId) async {
  final client = Supabase.instance.client;
  await client.from('device_tokens').upsert({
    'token': token,
    'user_id': userId,
    'platform': 'android',
    'updated_at': DateTime.now().toUtc().toIso8601String(),
  }, onConflict: 'token');
}

Future<void> _deleteToken(String token, String userId) async {
  final client = Supabase.instance.client;
  await client
      .from('device_tokens')
      .delete()
      .eq('token', token)
      .eq('user_id', userId);
}

// ---------------------------------------------------------------------------
// Local (Windows) alerts triggered by live app events
// ---------------------------------------------------------------------------

Future<void> showLocalAlert({
  required String title,
  required String body,
  String? route,
}) async {
  if (!Platform.isWindows) return;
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
}
