import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/core/connectivity_provider.dart';

Future<void> _flush() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StreamController<List<ConnectivityResult>> connectivity;
  late ProviderContainer container;
  late bool online;
  late bool throwProbe;
  late int probeCalls;
  Completer<bool>? pendingProbe;

  void buildContainer() {
    container = ProviderContainer(
      overrides: [
        connectivityProvider.overrideWith((ref) => connectivity.stream),
        connectionProbeProvider.overrideWithValue(() async {
          probeCalls++;
          if (throwProbe) throw Exception('boom');
          final pending = pendingProbe;
          if (pending != null) return pending.future;
          return online;
        }),
      ],
    );
    container.listen(
      connectionStatusProvider,
      (_, _) {},
      fireImmediately: true,
    );
  }

  setUp(() {
    connectivity = StreamController<List<ConnectivityResult>>();
    online = true;
    throwProbe = false;
    probeCalls = 0;
    pendingProbe = null;
    buildContainer();
  });

  tearDown(() async {
    container.dispose();
    await connectivity.close();
  });

  test('shows connecting first, then connected when server answers', () async {
    expect(
      container.read(connectionStatusProvider),
      ConnectionStatus.connecting,
    );

    connectivity.add(const [ConnectivityResult.wifi]);
    await _flush();

    expect(
      container.read(connectionStatusProvider),
      ConnectionStatus.connected,
    );
    expect(probeCalls, 1);
  });

  test(
    'goes red without internet, orange while reconnecting, green again',
    () async {
      connectivity.add(const [ConnectivityResult.wifi]);
      await _flush();
      expect(
        container.read(connectionStatusProvider),
        ConnectionStatus.connected,
      );

      connectivity.add(const [ConnectivityResult.none]);
      await _flush();
      expect(
        container.read(connectionStatusProvider),
        ConnectionStatus.disconnected,
      );

      pendingProbe = Completer<bool>();
      connectivity.add(const [ConnectivityResult.wifi]);
      await _flush();
      expect(
        container.read(connectionStatusProvider),
        ConnectionStatus.connecting,
      );

      pendingProbe!.complete(true);
      pendingProbe = null;
      await _flush();
      expect(
        container.read(connectionStatusProvider),
        ConnectionStatus.connected,
      );
    },
  );

  test('stays red when backend check fails, recovers on next check', () async {
    online = false;
    connectivity.add(const [ConnectivityResult.wifi]);
    await _flush();
    expect(
      container.read(connectionStatusProvider),
      ConnectionStatus.disconnected,
    );

    online = true;
    connectivity.add(const [ConnectivityResult.mobile]);
    await _flush();
    expect(
      container.read(connectionStatusProvider),
      ConnectionStatus.connected,
    );
  });

  test('ignores an old probe that finishes after internet drops', () async {
    pendingProbe = Completer<bool>();
    connectivity.add(const [ConnectivityResult.wifi]);
    await _flush();
    expect(
      container.read(connectionStatusProvider),
      ConnectionStatus.connecting,
    );

    connectivity.add(const [ConnectivityResult.none]);
    await _flush();
    expect(
      container.read(connectionStatusProvider),
      ConnectionStatus.disconnected,
    );

    pendingProbe!.complete(true);
    pendingProbe = null;
    await _flush();
    expect(
      container.read(connectionStatusProvider),
      ConnectionStatus.disconnected,
    );
  });

  test('probe exceptions count as disconnected', () async {
    throwProbe = true;
    connectivity.add(const [ConnectivityResult.wifi]);
    await _flush();
    expect(
      container.read(connectionStatusProvider),
      ConnectionStatus.disconnected,
    );
  });
}
