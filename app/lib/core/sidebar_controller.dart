import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers whether the desktop left menu is collapsed to its compact rail.
class SidebarController extends ChangeNotifier {
  static const _key = 'sidebar_collapsed';

  bool _collapsed = false;

  bool get collapsed => _collapsed;

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _collapsed = prefs.getBool(_key) ?? false;
    } catch (_) {
      // Prefs unavailable — stay expanded.
    }
  }

  Future<void> toggle() =>
      setCollapsed(!_collapsed);

  Future<void> setCollapsed(bool value) async {
    if (_collapsed == value) return;
    _collapsed = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key, _collapsed);
    } catch (_) {
      // Toggle still works for this run.
    }
  }
}

final sidebarControllerProvider = Provider<SidebarController>(
  (ref) => SidebarController(),
);
