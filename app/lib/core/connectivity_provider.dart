import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'supabase_provider.dart';

/// Live network reachability from the device. Online when there is at least
/// one working connection type (wifi/mobile/ethernet/other).
final connectivityProvider = StreamProvider<List<ConnectivityResult>>((
  ref,
) async* {
  final connectivity = Connectivity();
  try {
    yield await connectivity.checkConnectivity();
  } catch (_) {
    yield const [ConnectivityResult.other];
  }
  try {
    yield* connectivity.onConnectivityChanged;
  } catch (_) {
    // Platform cannot report changes; keep the initial value.
  }
});

/// True only when the device reports no connection at all.
bool isOfflineResults(List<ConnectivityResult>? results) {
  if (results == null || results.isEmpty) return false;
  return results.every((r) => r == ConnectivityResult.none);
}

/// What the Wi-Fi signal in the shell shows:
/// - [connected]: device online and Supabase answered (live sync works).
/// - [connecting]: checking after launch, network change or reconnect.
/// - [disconnected]: no internet or Supabase unreachable (not syncing).
enum ConnectionStatus { connected, connecting, disconnected }

/// Small server check used as proof that the device has internet and the shop
/// backend is reachable. Overridden in tests.
typedef ConnectionProbe = Future<bool> Function();

final connectionProbeProvider = Provider<ConnectionProbe>((ref) {
  final client = ref.watch(supabaseProvider);
  return () async {
    try {
      await client
          .from('shop_settings')
          .select('id')
          .limit(1)
          .timeout(const Duration(seconds: 4));
      return true;
    } catch (_) {
      return false;
    }
  };
});

/// Live connection status for the Wi-Fi signal indicator.
final connectionStatusProvider =
    NotifierProvider.autoDispose<ConnectionStatusController, ConnectionStatus>(
      ConnectionStatusController.new,
    );

class ConnectionStatusController extends Notifier<ConnectionStatus> {
  static const _probeEvery = Duration(seconds: 12);

  Timer? _timer;
  AppLifecycleListener? _lifecycle;
  ConnectionProbe? _probe;
  bool _hasNetwork = false;
  bool _checking = false;
  bool _disposed = false;
  int _generation = 0;

  @override
  ConnectionStatus build() {
    _disposed = false;
    _checking = false;
    _hasNetwork = false;
    _generation = 0;
    _timer?.cancel();
    _timer = null;
    _lifecycle?.dispose();
    _lifecycle = null;
    _probe = ref.watch(connectionProbeProvider);

    ref.listen<AsyncValue<List<ConnectivityResult>>>(connectivityProvider, (
      _,
      next,
    ) {
      _onConnectivity(next);
    });
    _lifecycle = AppLifecycleListener(onResume: _recheckOnResume);
    ref.onDispose(() {
      _disposed = true;
      _timer?.cancel();
      _timer = null;
      _lifecycle?.dispose();
      _lifecycle = null;
    });

    final value = ref.read(connectivityProvider).value;
    if (value == null) {
      // Still asking the platform; show "connecting" until we know.
      return ConnectionStatus.connecting;
    }
    if (isOfflineResults(value)) {
      _hasNetwork = false;
      return ConnectionStatus.disconnected;
    }

    _hasNetwork = true;
    _startTimer();
    unawaited(_check());
    return ConnectionStatus.connecting;
  }

  void _onConnectivity(AsyncValue<List<ConnectivityResult>> next) {
    if (_disposed) return;
    final value = next.value;
    if (value == null) return;
    if (isOfflineResults(value)) {
      _hasNetwork = false;
      _generation++;
      _timer?.cancel();
      _timer = null;
      if (state != ConnectionStatus.disconnected) {
        state = ConnectionStatus.disconnected;
      }
      return;
    }

    final wasOnline = _hasNetwork;
    _hasNetwork = true;
    if (!wasOnline) _generation++;
    _startTimer();
    if (!wasOnline) {
      state = ConnectionStatus.connecting;
    }
    unawaited(_check());
  }

  void _startTimer() {
    _timer ??= Timer.periodic(_probeEvery, (_) {
      if (_hasNetwork && !_checking) unawaited(_check());
    });
  }

  Future<void> _check() async {
    if (_disposed || !_hasNetwork || _checking) return;
    final probe = _probe;
    if (probe == null) return;
    _checking = true;
    final generation = _generation;
    var stale = false;
    try {
      final ok = await probe();
      stale = _disposed || !_hasNetwork || generation != _generation;
      if (stale) return;
      state = ok ? ConnectionStatus.connected : ConnectionStatus.disconnected;
    } catch (_) {
      stale = _disposed || !_hasNetwork || generation != _generation;
      if (!stale) state = ConnectionStatus.disconnected;
    } finally {
      _checking = false;
      if (stale && !_disposed && _hasNetwork) unawaited(_check());
    }
  }

  void _recheckOnResume() {
    if (_disposed) return;
    final value = ref.read(connectivityProvider).value;
    if (value != null && isOfflineResults(value)) {
      _hasNetwork = false;
      _generation++;
      _timer?.cancel();
      _timer = null;
      if (state != ConnectionStatus.disconnected) {
        state = ConnectionStatus.disconnected;
      }
      return;
    }
    if (!_hasNetwork) {
      _hasNetwork = true;
      _startTimer();
      state = ConnectionStatus.connecting;
    }
    unawaited(_check());
  }
}
