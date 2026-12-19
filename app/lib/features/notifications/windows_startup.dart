import 'windows_startup_stub.dart'
    if (dart.library.io) 'windows_startup_io.dart' as impl;

Future<bool> isStartWithWindows() => impl.isStartWithWindows();

Future<bool> setStartWithWindows(bool enabled) =>
    impl.setStartWithWindows(enabled);

bool get supportsStartWithWindows => impl.supportsStartWithWindows;
