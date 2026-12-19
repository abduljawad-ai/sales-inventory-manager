import 'dart:io';

bool get supportsStartWithWindows => Platform.isWindows;

const _runKey = r'HKCU\Software\Microsoft\Windows\CurrentVersion\Run';
const _valueName = 'ShopStock';

Future<bool> isStartWithWindows() async {
  if (!Platform.isWindows) return false;
  try {
    final result = await Process.run(
      'reg',
      ['query', _runKey, '/v', _valueName],
    );
    if (result.exitCode != 0) return false;
    return (result.stdout as String).toLowerCase().contains('shopstock');
  } catch (_) {
    return false;
  }
}

Future<bool> setStartWithWindows(bool enabled) async {
  if (!Platform.isWindows) return false;
  try {
    final exe = Platform.resolvedExecutable;
    final result = enabled
        ? await Process.run('reg', [
            'add',
            _runKey,
            '/v',
            _valueName,
            '/t',
            'REG_SZ',
            '/d',
            '"$exe"',
            '/f',
          ])
        : await Process.run('reg', [
            'delete',
            _runKey,
            '/v',
            _valueName,
            '/f',
          ]);
    return result.exitCode == 0;
  } catch (_) {
    return false;
  }
}
