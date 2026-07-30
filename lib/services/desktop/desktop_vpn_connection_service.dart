import 'dart:async';

import '../../models/app_connection_state.dart';
import '../../models/vpn_runtime_status.dart';
import '../../models/vpn_server.dart';
import '../notification_service.dart';
import '../storage_service.dart';
import '../subscription_service.dart';
import '../vpn_connection_service_base.dart';
import 'windows_system_proxy.dart';
import 'xray_runtime.dart';

/// Windows counterpart to the Android `VpnConnectionService`, implementing
/// the same [VpnConnectionServiceBase] contract so every screen widget can
/// bind to either one unchanged. Kept fully independent from the Android
/// service (some logic is duplicated rather than shared) so nothing here
/// can affect the Android app.
///
/// Tunnels traffic by running the bundled xray-core as a subprocess and
/// pointing the Windows system proxy at its local SOCKS5 inbound — see
/// [XrayRuntime] and [WindowsSystemProxy] for why this is a system-proxy
/// fallback rather than a full TUN-based tunnel.
///
/// Known v1 limitation: live upload/download speed isn't reported (xray's
/// stats API isn't wired into the shared config), so the drawer's traffic
/// card will show 0 B/s while connected on desktop; cumulative totals still
/// reflect whatever was already recorded (e.g. from Android usage).
class DesktopVpnConnectionService extends VpnConnectionServiceBase {
  DesktopVpnConnectionService({
    required StorageService storage,
    required NotificationService notificationService,
  }) : _storage = storage,
       _notificationService = notificationService {
    _expireAt = _storage.subscriptionExpireAt;
  }

  final StorageService _storage;
  final NotificationService _notificationService;

  AppConnectionState _state = AppConnectionState.disconnected;
  @override
  AppConnectionState get state => _state;

  @override
  VpnRuntimeStatus get status => VpnRuntimeStatus(state: _state.name);

  List<VpnServer> _servers = [];
  @override
  List<VpnServer> get servers => List.unmodifiable(_servers);

  VpnServer? _selectedServer;
  @override
  VpnServer? get selectedServer => _selectedServer;

  bool _isLoadingServers = false;
  @override
  bool get isLoadingServers => _isLoadingServers;

  String? _lastError;
  @override
  String? get lastError => _lastError;

  DateTime? _expireAt;
  @override
  DateTime? get expireAt => _expireAt;

  @override
  int get totalUploadBytes => _storage.totalUploadBytes;
  @override
  int get totalDownloadBytes => _storage.totalDownloadBytes;

  Future<void>? _initialization;

  @override
  Future<void> initialize() {
    return _initialization ??= _doInitialize();
  }

  Future<void> _doInitialize() async {
    final subscriptionUrl = _storage.subscriptionUrl;
    if (subscriptionUrl != null && subscriptionUrl.isNotEmpty) {
      await refreshServers(subscriptionUrl);
    }
  }

  @override
  Future<void> saveSubscriptionUrlAndRefresh(String url) async {
    await initialize();
    await _storage.setSubscriptionUrl(url);
    await refreshServers(url);
  }

  @override
  Future<void> refreshServers([String? overrideUrl]) async {
    final url = overrideUrl ?? _storage.subscriptionUrl;
    if (url == null || url.isEmpty) return;

    _isLoadingServers = true;
    _lastError = null;
    notifyListeners();

    try {
      final fetched = await SubscriptionService.fetchServers(url);
      _servers = fetched.servers;
      _expireAt = fetched.expireAt;
      unawaited(_storage.setSubscriptionExpireAt(fetched.expireAt));

      final savedLink = _storage.selectedServerLink;
      if (savedLink != null) {
        _selectedServer = _servers.firstWhere(
          (s) => s.link == savedLink,
          orElse: () => _servers.first,
        );
      }

      unawaited(_pingAllServers());

      if (_selectedServer == null) {
        await _autoSelectFastest();
      }
    } catch (e) {
      _lastError = e.toString();
    } finally {
      _isLoadingServers = false;
      notifyListeners();
    }
  }

  Future<void> _pingAllServers() async {
    for (final server in _servers) {
      await pingServer(server);
    }
  }

  @override
  Future<void> pingServer(VpnServer server) async {
    final hostPort = XrayRuntime.hostPortFromLink(server.link);
    if (hostPort == null) {
      server.ping = -1;
    } else {
      server.ping = await XrayRuntime.tcpPing(hostPort.host, hostPort.port);
    }
    notifyListeners();
  }

  Future<void> _autoSelectFastest() async {
    if (_servers.isEmpty) return;
    await _pingAllServers();

    final reachable = _servers.where((s) => s.ping >= 0).toList()
      ..sort((a, b) => a.ping.compareTo(b.ping));

    selectServer(reachable.isNotEmpty ? reachable.first : _servers.first);
  }

  @override
  void selectServer(VpnServer server) {
    _selectedServer = server;
    unawaited(_storage.setSelectedServerLink(server.link));
    notifyListeners();
  }

  @override
  Future<bool> connect() async {
    final server = _selectedServer;
    if (server == null) {
      _lastError = 'Сервер не выбран';
      notifyListeners();
      return false;
    }

    _lastError = null;
    _state = AppConnectionState.connecting;
    notifyListeners();

    try {
      await XrayRuntime.instance.start(server.config);
      WindowsSystemProxy.enable(
        host: '127.0.0.1',
        port: XrayRuntime.socksPort,
      );

      _state = AppConnectionState.connected;

      final connectedAt = DateTime.now();
      await _storage.setConnectedSince(connectedAt);
      await _notificationService.scheduleConnectionReminders(connectedAt);

      notifyListeners();
      return true;
    } catch (e) {
      _state = AppConnectionState.disconnected;
      _lastError = 'Не удалось подключиться: $e';
      notifyListeners();
      return false;
    }
  }

  @override
  Future<void> reconnectOnNetworkChange() async {
    if (!_state.isConnected || _selectedServer == null) return;
    try {
      await XrayRuntime.instance.start(_selectedServer!.config);
    } catch (_) {
      _state = AppConnectionState.disconnected;
      WindowsSystemProxy.disable();
      notifyListeners();
    }
  }

  @override
  Future<void> disconnect() async {
    _state = AppConnectionState.disconnecting;
    notifyListeners();

    WindowsSystemProxy.disable();
    await XrayRuntime.instance.stop();

    await _storage.setConnectedSince(null);
    await _notificationService.cancelConnectionReminders();

    _state = AppConnectionState.disconnected;
    notifyListeners();
  }

  @override
  void dispose() {
    if (_state.isConnected) {
      WindowsSystemProxy.disable();
      unawaited(XrayRuntime.instance.stop());
    }
    super.dispose();
  }
}
