import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Watches for network changes (e.g. switching from Wi-Fi to mobile data)
/// and asks the caller to reconnect the VPN tunnel so it keeps working on
/// the new network.
class ConnectivityService {
  ConnectivityService({required this.onNetworkChanged});

  final void Function() onNetworkChanged;

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  List<ConnectivityResult> _lastResult = const [ConnectivityResult.none];
  Timer? _debounce;

  void start() {
    _subscription =
        Connectivity().onConnectivityChanged.listen(_handleChange);
  }

  void _handleChange(List<ConnectivityResult> result) {
    final wasConnected = _hasConnectivity(_lastResult);
    final isConnected = _hasConnectivity(result);
    final changed = !_sameResult(_lastResult, result);
    _lastResult = result;

    if (!changed) return;

    // Only react to a real network swap (still connected, but to a
    // different transport), not to the every-other-callback noise this
    // stream is known to emit.
    if (wasConnected && isConnected) {
      _debounce?.cancel();
      _debounce = Timer(const Duration(seconds: 1), onNetworkChanged);
    }
  }

  bool _hasConnectivity(List<ConnectivityResult> result) =>
      result.isNotEmpty && !result.every((r) => r == ConnectivityResult.none);

  bool _sameResult(List<ConnectivityResult> a, List<ConnectivityResult> b) {
    if (a.length != b.length) return false;
    for (final r in a) {
      if (!b.contains(r)) return false;
    }
    return true;
  }

  void dispose() {
    _debounce?.cancel();
    _subscription?.cancel();
  }
}
