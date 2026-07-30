/// Platform-agnostic snapshot of the running tunnel's traffic stats, shared
/// by the Android (flutter_v2ray) and desktop (xray subprocess) backends so
/// the same UI can bind to either without knowing which platform it's on.
class VpnRuntimeStatus {
  const VpnRuntimeStatus({
    this.state = 'DISCONNECTED',
    this.uploadSpeed = 0,
    this.downloadSpeed = 0,
    this.upload = 0,
    this.download = 0,
  });

  final String state;
  final int uploadSpeed;
  final int downloadSpeed;
  final int upload;
  final int download;
}
