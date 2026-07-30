import 'dart:convert';

import 'package:flutter_v2ray/flutter_v2ray.dart';
import 'package:http/http.dart' as http;

import '../models/vpn_server.dart';

class SubscriptionFetchException implements Exception {
  SubscriptionFetchException(this.message);
  final String message;

  @override
  String toString() => message;
}

class SubscriptionFetchResult {
  SubscriptionFetchResult({required this.servers, this.expireAt});

  final List<VpnServer> servers;
  final DateTime? expireAt;
}

class SubscriptionService {
  SubscriptionService._();

  static Future<SubscriptionFetchResult> fetchServers(
    String subscriptionUrl,
  ) async {
    final http.Response response;
    try {
      response = await http
          .get(Uri.parse(subscriptionUrl))
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw SubscriptionFetchException(
        'Не удалось загрузить список серверов',
      );
    }

    if (response.statusCode != 200) {
      throw SubscriptionFetchException(
        'Сервер подписки вернул ошибку (${response.statusCode})',
      );
    }

    final body = response.body.trim();
    final decoded = _decodeSubscriptionBody(body);

    final links = decoded
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    final servers = <VpnServer>[];
    for (final link in links) {
      final server = _parseLink(link);
      if (server != null) servers.add(server);
    }

    if (servers.isEmpty) {
      throw SubscriptionFetchException(
        'В подписке не найдено ни одного сервера',
      );
    }

    return SubscriptionFetchResult(
      servers: servers,
      expireAt: _parseExpiry(response.headers),
    );
  }

  /// Most subscription panels (3x-ui, Marzban, etc.) return account/expiry
  /// info via a `Subscription-Userinfo` header, e.g.
  /// `upload=0; download=0; total=107374182400; expire=1755202680`.
  static DateTime? _parseExpiry(Map<String, String> headers) {
    final userInfo = headers['subscription-userinfo'];
    if (userInfo == null) return null;

    final match = RegExp(r'expire\s*=\s*(\d+)').firstMatch(userInfo);
    if (match == null) return null;

    final seconds = int.tryParse(match.group(1)!);
    if (seconds == null || seconds <= 0) return null;

    return DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
  }

  static String _decodeSubscriptionBody(String body) {
    // Subscription bodies are usually base64 of newline-separated share
    // links. Fall back to treating the body as plain text if it isn't
    // valid base64 (some subscription servers already return plain text).
    try {
      final normalized = base64.normalize(body.replaceAll('\n', '').trim());
      return utf8.decode(base64.decode(normalized));
    } catch (_) {
      return body;
    }
  }

  static VpnServer? _parseLink(String link) {
    try {
      final parsed = FlutterV2ray.parseFromURL(link);
      final remark = parsed.remark.isNotEmpty ? parsed.remark : link;
      var config = parsed.getFullConfiguration();

      if (link.startsWith('trojan://')) {
        final uri = Uri.tryParse(link);
        if (uri != null) config = _patchTrojanReality(config, uri);
      }

      return VpnServer(
        remark: remark,
        link: link,
        config: config,
        countryFlag: _guessFlag(remark),
      );
    } catch (_) {
      return null;
    }
  }

  /// flutter_v2ray's TrojanURL parser never reads the `pbk`/`sid`/`spx`/`fp`
  /// query params from a trojan:// link (unlike its VlessURL parser, which
  /// wires these correctly), so the generated config's realitySettings ends
  /// up with no public key and xray-core silently rejects the TLS handshake
  /// — the server gets listed but never actually connects. Patch those
  /// fields in ourselves from the original link. gRPC/other transports are
  /// unaffected by this bug, so no other changes are needed for those.
  static String _patchTrojanReality(String configJson, Uri uri) {
    final Map<String, dynamic> config = jsonDecode(configJson);
    final outbounds = config['outbounds'] as List?;
    if (outbounds == null || outbounds.isEmpty) return configJson;

    final streamSettings =
        (outbounds.first as Map<String, dynamic>)['streamSettings']
            as Map<String, dynamic>?;
    if (streamSettings == null || streamSettings['security'] != 'reality') {
      return configJson;
    }

    final pbk = uri.queryParameters['pbk'];
    if (pbk == null || pbk.isEmpty) return configJson;

    final realitySettings =
        (streamSettings['realitySettings'] as Map<String, dynamic>?) ?? {};
    realitySettings['publicKey'] = pbk;
    realitySettings['shortId'] = uri.queryParameters['sid'] ?? '';
    realitySettings['spiderX'] = uri.queryParameters['spx'] ?? '';
    realitySettings['fingerprint'] =
        uri.queryParameters['fp'] ?? realitySettings['fingerprint'] ?? 'chrome';
    streamSettings['realitySettings'] = realitySettings;

    return jsonEncode(config);
  }

  static const Map<String, String> _countryNameToCode = {
    'GERMANY': 'DE',
    'NETHERLANDS': 'NL',
    'FINLAND': 'FI',
    'FRANCE': 'FR',
    'RUSSIA': 'RU',
    'UNITED STATES': 'US',
    'USA': 'US',
    'UNITED KINGDOM': 'GB',
    'TURKEY': 'TR',
    'POLAND': 'PL',
    'SWEDEN': 'SE',
    'JAPAN': 'JP',
    'SINGAPORE': 'SG',
    'CANADA': 'CA',
    'ESTONIA': 'EE',
    'LATVIA': 'LV',
    'SWITZERLAND': 'CH',
  };

  static String _guessFlag(String remark) {
    final upper = remark.toUpperCase();

    for (final entry in _countryNameToCode.entries) {
      if (upper.contains(entry.key)) {
        return _flagFromIsoCode(entry.value);
      }
    }

    final bracketMatch = RegExp(r'\[([A-Z]{2})\]').firstMatch(upper);
    if (bracketMatch != null) {
      return _flagFromIsoCode(bracketMatch.group(1)!);
    }

    final leadingCode = RegExp(r'^([A-Z]{2})\b').firstMatch(upper);
    if (leadingCode != null) {
      return _flagFromIsoCode(leadingCode.group(1)!);
    }

    return '🌐';
  }

  static String _flagFromIsoCode(String isoCode) {
    if (isoCode.length != 2) return '🌐';
    final base = 0x1F1E6;
    final codeUnits = isoCode.toUpperCase().codeUnits;
    final first = base + (codeUnits[0] - 'A'.codeUnitAt(0));
    final second = base + (codeUnits[1] - 'A'.codeUnitAt(0));
    return String.fromCharCode(first) + String.fromCharCode(second);
  }
}
