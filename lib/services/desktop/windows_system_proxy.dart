import 'dart:ffi';

import 'package:win32_registry/win32_registry.dart';

/// Toggles the Windows system-wide proxy (the same "Internet Settings" the
/// OS proxy control panel and most apps/browsers read) to point at the
/// local xray-core SOCKS5 inbound, and back off again on disconnect.
///
/// This is the "fall back to a system-wide proxy" path rather than a full
/// TUN-based tunnel: simpler and needs no elevated privileges or bundled
/// driver, at the cost of only covering proxy-aware applications rather
/// than every packet on the machine.
class WindowsSystemProxy {
  WindowsSystemProxy._();

  static const _keyPath =
      r'Software\Microsoft\Windows\CurrentVersion\Internet Settings';

  static void enable({required String host, required int port}) {
    final key = CURRENT_USER.create(_keyPath);
    try {
      key.setValue('ProxyServer', RegistryValue.string('socks=$host:$port'));
      key.setValue('ProxyOverride', const RegistryValue.string('<local>'));
      key.setValue('ProxyEnable', const RegistryValue.dword(1));
    } finally {
      key.close();
    }
    _notifySettingsChanged();
  }

  static void disable() {
    final key = CURRENT_USER.create(_keyPath);
    try {
      key.setValue('ProxyEnable', const RegistryValue.dword(0));
    } finally {
      key.close();
    }
    _notifySettingsChanged();
  }

  /// `win32`'s modern, metadata-generated bindings dropped the legacy
  /// WinINet surface, so `InternetSetOptionW` is bound by hand here — this
  /// is the standard call every proxy-switcher tool uses to make Windows
  /// and already-running apps pick up a registry proxy change immediately,
  /// instead of only on next login.
  static void _notifySettingsChanged() {
    const internetOptionSettingsChanged = 39;
    const internetOptionRefresh = 37;

    final wininet = DynamicLibrary.open('wininet.dll');
    final internetSetOption = wininet
        .lookupFunction<
          Int32 Function(IntPtr, Uint32, Pointer<Void>, Uint32),
          int Function(int, int, Pointer<Void>, int)
        >('InternetSetOptionW');

    internetSetOption(0, internetOptionSettingsChanged, nullptr, 0);
    internetSetOption(0, internetOptionRefresh, nullptr, 0);
  }
}
