import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// Manages the bundled xray-core subprocess that powers the Windows tunnel.
///
/// The installer places `xray.exe` next to the app's own executable, so it
/// runs directly off disk rather than being extracted from the Flutter asset
/// bundle on every launch.
class XrayRuntime {
  XrayRuntime._();
  static final XrayRuntime instance = XrayRuntime._();

  /// The local SOCKS5 inbound flutter_v2ray's own config generator always
  /// bakes in (see the `inbound` field in the shared parser package) — we
  /// reuse the exact same config produced for Android, so this is the port
  /// the desktop system proxy needs to point at too.
  static const int socksPort = 1080;

  Process? _process;
  bool get isRunning => _process != null;

  String get _xrayExecutablePath {
    final exeDir = p.dirname(Platform.resolvedExecutable);
    return p.join(exeDir, 'xray.exe');
  }

  Future<void> start(String configJson) async {
    await stop();

    final exePath = _xrayExecutablePath;
    if (!File(exePath).existsSync()) {
      throw XrayRuntimeException(
        'xray.exe не найден рядом с приложением ($exePath)',
      );
    }

    final configDir = await Directory.systemTemp.createTemp('kolpak_vpn_');
    final configFile = File(p.join(configDir.path, 'config.json'));
    await configFile.writeAsString(configJson);

    final process = await Process.start(
      exePath,
      ['run', '-c', configFile.path],
      mode: ProcessStartMode.normal,
    );
    _process = process;

    final startupError = StringBuffer();
    final errorSub = process.stderr
        .transform(utf8.decoder)
        .listen(startupError.write);
    final outSub = process.stdout
        .transform(utf8.decoder)
        .listen(startupError.write);

    // xray-core is a long-running process once its config is valid; if it
    // exits within this window it almost always means the config (or the
    // server itself) was rejected immediately.
    final exitedEarly = await process.exitCode
        .timeout(
          const Duration(milliseconds: 900),
          onTimeout: () => -1,
        )
        .then((code) => code != -1);

    await errorSub.cancel();
    await outSub.cancel();

    if (exitedEarly) {
      _process = null;
      throw XrayRuntimeException(
        startupError.isEmpty
            ? 'xray-core неожиданно завершился при запуске'
            : startupError.toString().trim(),
      );
    }
  }

  Future<void> stop() async {
    final process = _process;
    _process = null;
    if (process == null) return;
    process.kill();
    await process.exitCode.timeout(
      const Duration(seconds: 2),
      onTimeout: () => 0,
    );
  }

  /// Rough latency measurement: raw TCP connect time to the server's own
  /// host:port. Not a true protocol-level round trip (that would require
  /// spinning up a dedicated xray instance per server just to test it), but
  /// good enough to rank servers by reachability/speed.
  static Future<int> tcpPing(
    String host,
    int port, {
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final stopwatch = Stopwatch()..start();
    try {
      final socket = await Socket.connect(host, port, timeout: timeout);
      stopwatch.stop();
      socket.destroy();
      return stopwatch.elapsedMilliseconds;
    } catch (_) {
      return -1;
    }
  }

  /// Extracts `host`/`port` straight from a share link, without needing to
  /// touch the generated xray JSON config.
  static ({String host, int port})? hostPortFromLink(String link) {
    try {
      if (link.startsWith('vmess://')) {
        var raw = link.substring(8);
        if (raw.length % 4 > 0) raw += '=' * (4 - raw.length % 4);
        final json = jsonDecode(utf8.decode(base64Decode(raw)));
        final host = json['add'] as String?;
        final port = int.tryParse(json['port'].toString());
        if (host == null || port == null) return null;
        return (host: host, port: port);
      }

      final uri = Uri.tryParse(link);
      if (uri == null || uri.host.isEmpty || !uri.hasPort) return null;
      return (host: uri.host, port: uri.port);
    } catch (_) {
      return null;
    }
  }
}

class XrayRuntimeException implements Exception {
  XrayRuntimeException(this.message);
  final String message;

  @override
  String toString() => message;
}
