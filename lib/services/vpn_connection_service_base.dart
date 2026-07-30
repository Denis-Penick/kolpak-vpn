import 'package:flutter/foundation.dart';

import '../models/app_connection_state.dart';
import '../models/vpn_runtime_status.dart';
import '../models/vpn_server.dart';

/// Contract shared by the Android tunnel backend (flutter_v2ray) and the
/// desktop backend (a managed xray-core subprocess), so every screen widget
/// can bind to whichever concrete service `main.dart` provides for the
/// current platform without any per-platform UI code.
abstract class VpnConnectionServiceBase extends ChangeNotifier {
  AppConnectionState get state;
  VpnRuntimeStatus get status;

  List<VpnServer> get servers;
  VpnServer? get selectedServer;
  bool get isLoadingServers;
  String? get lastError;
  DateTime? get expireAt;

  int get totalUploadBytes;
  int get totalDownloadBytes;

  Future<void> initialize();
  Future<void> saveSubscriptionUrlAndRefresh(String url);
  Future<void> refreshServers([String? overrideUrl]);
  Future<void> pingServer(VpnServer server);
  void selectServer(VpnServer server);
  Future<bool> connect();
  Future<void> disconnect();
  Future<void> reconnectOnNetworkChange();
}
