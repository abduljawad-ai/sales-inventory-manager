import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopstock/core/sidebar_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('sidebar starts expanded and remembers collapse choice', () async {
    final controller = SidebarController();
    await controller.init();
    expect(controller.collapsed, isFalse);

    await controller.toggle();
    expect(controller.collapsed, isTrue);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('sidebar_collapsed'), isTrue);

    final restored = SidebarController();
    await restored.init();
    expect(restored.collapsed, isTrue);

    await restored.setCollapsed(false);
    expect(restored.collapsed, isFalse);
    expect(prefs.getBool('sidebar_collapsed'), isFalse);
  });
}
