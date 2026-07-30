import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_v2ray/flutter_v2ray.dart';

import '../models/app_connection_state.dart';
import '../models/vpn_runtime_status.dart';
import '../models/vpn_server.dart';
import 'notification_service.dart';
import 'storage_service.dart';
import 'subscription_service.dart';
import 'vpn_connection_service_base.dart';

class VpnConnectionService extends ChangeNotifier
    implements VpnConnectionServiceBase {
  VpnConnectionService({
    required StorageService storage,
    required NotificationService notificationService,
  })  : _storage = storage,
        _notificationService = notificationService {
    _flutterV2ray = FlutterV2ray(onStatusChanged: _onStatusChanged);
    _expireAt = _storage.subscriptionExpireAt;
  }

  final StorageService _storage;
  final NotificationService _notificationService;
  late final FlutterV2ray _flutterV2ray;

  AppConnectionState _state = AppConnectionState.disconnected;
  @override
  AppConnectionState get state => _state;

  V2RayStatus _status = V2RayStatus();
  @override
  VpnRuntimeStatus get status => VpnRuntimeStatus(
        state: _status.state,
        uploadSpeed: _status.uploadSpeed,
        downloadSpeed: _status.downloadSpeed,
        upload: _status.upload,
        download: _status.download,
      );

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

  Future<void>? _initialization;

  @override
  int get totalUploadBytes =>
      _storage.totalUploadBytes + (_state.isConnected ? _status.upload : 0);
  @override
  int get totalDownloadBytes =>
      _storage.totalDownloadBytes +
      (_state.isConnected ? _status.download : 0);

  @override
  Future<void> initialize() {
    return _initialization ??= _doInitialize();
  }

  Future<void> _doInitialize() async {
    await _flutterV2ray.initializeV2Ray();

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
    try {
      final delay = await _flutterV2ray.getServerDelay(config: server.config);
      server.ping = delay;
    } catch (_) {
      server.ping = -1;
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
      final granted = await _flutterV2ray.requestPermission();
      if (!granted) {
        _state = AppConnectionState.disconnected;
        _lastError = 'Нет разрешения на VPN-подключение';
        notifyListeners();
        return false;
      }

      await _flutterV2ray.startV2Ray(
        remark: server.remark,
        config: server.config,
        notificationDisconnectButtonName: 'ОТКЛЮЧИТЬ',
      );

      final connectedAt = DateTime.now();
      await _storage.setConnectedSince(connectedAt);
      await _notificationService.scheduleConnectionReminders(connectedAt);

      return true;
    } catch (e) {
      _state = AppConnectionState.disconnected;
      _lastError = 'Не удалось подключиться';
      notifyListeners();
      return false;
    }
  }

  /// Re-establishes the tunnel on the current network without touching the
  /// connected-since timestamp or the scheduled reminders, so a Wi-Fi/mobile
  /// data switch doesn't reset the user's "connected for N hours" streak.
  @override
  Future<void> reconnectOnNetworkChange() async {
    if (!_state.isConnected || _selectedServer == null) return;

    await _flutterV2ray.stopV2Ray();
    try {
      await _flutterV2ray.startV2Ray(
        remark: _selectedServer!.remark,
        config: _selectedServer!.config,
        notificationDisconnectButtonName: 'ОТКЛЮЧИТЬ',
      );
    } catch (_) {
      _state = AppConnectionState.disconnected;
      notifyListeners();
    }
  }

  @override
  Future<void> disconnect() async {
    _state = AppConnectionState.disconnecting;
    notifyListeners();

    await _storage.addTraffic(
      uploadBytes: _status.upload,
      downloadBytes: _status.download,
    );

    await _flutterV2ray.stopV2Ray();
    await _storage.setConnectedSince(null);
    await _notificationService.cancelConnectionReminders();
  }

  void _onStatusChanged(V2RayStatus status) {
    _status = status;
    final upperState = status.state.toUpperCase();

    if (upperState.contains('DISCONNECT')) {
      _state = AppConnectionState.disconnected;
    } else if (upperState == 'CONNECTED') {
      _state = AppConnectionState.connected;
    } else {
      _state = AppConnectionState.connecting;
    }

    notifyListeners();
  }
}
