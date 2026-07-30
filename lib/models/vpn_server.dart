class VpnServer {
  VpnServer({
    required this.remark,
    required this.link,
    required this.config,
    this.countryFlag = '🌐',
    this.ping = -1,
  });

  final String remark;
  final String link;
  final String config;
  final String countryFlag;
  int ping;

  Map<String, dynamic> toJson() => {
        'remark': remark,
        'link': link,
        'countryFlag': countryFlag,
      };

  static String pingLabel(int ping) {
    if (ping < 0) return '-- мс';
    return '$ping мс';
  }
}
