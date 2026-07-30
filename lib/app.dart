import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/home/home_screen.dart';
import 'screens/onboarding/onboarding_flow.dart';
import 'services/connectivity_service.dart';
import 'services/desktop/desktop_vpn_connection_service.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';
import 'services/vpn_connection_service.dart';
import 'services/vpn_connection_service_base.dart';
import 'theme/app_theme.dart';
import 'utils/constants.dart';

class KolpakApp extends StatefulWidget {
  const KolpakApp({
    super.key,
    required this.storage,
    required this.notificationService,
  });

  final StorageService storage;
  final NotificationService notificationService;

  @override
  State<KolpakApp> createState() => _KolpakAppState();
}

class _KolpakAppState extends State<KolpakApp> {
  late final VpnConnectionServiceBase _vpnService;
  late final ConnectivityService _connectivityService;
  late bool _onboardingCompleted;

  @override
  void initState() {
    super.initState();
    _onboardingCompleted = widget.storage.onboardingCompleted;

    _vpnService = Platform.isWindows
        ? DesktopVpnConnectionService(
            storage: widget.storage,
            notificationService: widget.notificationService,
          )
        : VpnConnectionService(
            storage: widget.storage,
            notificationService: widget.notificationService,
          );
    unawaited(_vpnService.initialize());

    _connectivityService = ConnectivityService(
      onNetworkChanged: _vpnService.reconnectOnNetworkChange,
    );
    _connectivityService.start();
  }

  @override
  void dispose() {
    _connectivityService.dispose();
    _vpnService.dispose();
    super.dispose();
  }

  void _completeOnboarding() {
    setState(() => _onboardingCompleted = true);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<StorageService>.value(value: widget.storage),
        ChangeNotifierProvider<VpnConnectionServiceBase>.value(
          value: _vpnService,
        ),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        home: _onboardingCompleted
            ? const HomeScreen()
            : OnboardingFlow(onCompleted: _completeOnboarding),
      ),
    );
  }
}
