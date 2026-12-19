import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Live network reachability from the device. Online when there is at least
/// one working connection type (wifi/mobile/ethernet/other).
final connectivityProvider =
    StreamProvider<List<ConnectivityResult>>((ref) async* {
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
