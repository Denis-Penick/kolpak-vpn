enum AppConnectionState {
  disconnected,
  connecting,
  connected,
  disconnecting,
}

extension AppConnectionStateX on AppConnectionState {
  bool get isConnected => this == AppConnectionState.connected;
  bool get isBusy =>
      this == AppConnectionState.connecting ||
      this == AppConnectionState.disconnecting;
}
