import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_connection_state.dart';
import '../../services/vpn_connection_service_base.dart';
import '../../theme/app_colors.dart';
import '../../utils/page_transitions.dart';
import '../../widgets/gradient_background.dart';
import '../drawer/app_drawer.dart';
import '../servers/server_list_screen.dart';
import 'widgets/kolpak_painter.dart';
import 'widgets/power_button.dart';
import 'widgets/status_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with TickerProviderStateMixin {
  late final AnimationController _uiFade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    value: 1,
  );
  late final AnimationController _domeSlide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  late final AnimationController _domeOpacity = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  late final AnimationController _pulseScale = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 125),
  );

  bool _showDome = false;
  bool _isAnimating = false;

  static const double _domeTravel = 520;

  @override
  void dispose() {
    _uiFade.dispose();
    _domeSlide.dispose();
    _domeOpacity.dispose();
    _pulseScale.dispose();
    super.dispose();
  }

  Future<void> _handleTap(VpnConnectionServiceBase vpnService) async {
    if (_isAnimating || vpnService.state.isBusy) return;

    if (vpnService.state.isConnected) {
      await _playDisconnectAnimation(vpnService);
    } else {
      await _playConnectAnimation(vpnService);
    }
  }

  Future<void> _playConnectAnimation(VpnConnectionServiceBase vpnService) async {
    setState(() => _isAnimating = true);

    // Kick off the real connection in parallel with the cosmetic animation.
    unawaited(vpnService.connect());

    await _uiFade.reverse();

    setState(() => _showDome = true);
    _domeOpacity.value = 1;
    _domeSlide.value = 0;
    await _domeSlide.forward();

    await _pulseScale.forward();
    await _pulseScale.reverse();

    await Future.wait([
      _domeOpacity.reverse(),
      _uiFade.forward(),
    ]);

    if (!mounted) return;
    setState(() {
      _showDome = false;
      _isAnimating = false;
    });
  }

  Future<void> _playDisconnectAnimation(
    VpnConnectionServiceBase vpnService,
  ) async {
    setState(() => _isAnimating = true);

    unawaited(vpnService.disconnect());

    await _uiFade.reverse();

    setState(() => _showDome = true);
    _domeSlide.value = 1;
    _domeOpacity.value = 0;
    await _domeOpacity.forward();

    await _domeSlide.reverse();

    setState(() => _showDome = false);
    await _uiFade.forward();

    if (!mounted) return;
    setState(() => _isAnimating = false);
  }

  void _openServerList() {
    Navigator.of(context).push(appPageRoute(const ServerListScreen()));
  }

  String _statusText(AppConnectionState state) {
    switch (state) {
      case AppConnectionState.connected:
        return 'Вы под колпаком';
      case AppConnectionState.connecting:
        return 'Подключение...';
      case AppConnectionState.disconnecting:
        return 'Отключение...';
      case AppConnectionState.disconnected:
        return 'Вы Уязвимы';
    }
  }

  Color _statusColor(AppConnectionState state) {
    switch (state) {
      case AppConnectionState.connected:
        return AppColors.accent;
      case AppConnectionState.connecting:
      case AppConnectionState.disconnecting:
        return AppColors.connectingYellow;
      case AppConnectionState.disconnected:
        return AppColors.disconnectedGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final vpnService = context.watch<VpnConnectionServiceBase>();
    final state = vpnService.state;

    return Scaffold(
      drawer: const AppDrawer(),
      body: GradientBackground(
        showGlow: true,
        child: SafeArea(
          child: Stack(
            children: [
              FadeTransition(
                opacity: _uiFade,
                child: Builder(
                  builder: (context) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.menu,
                              color: AppColors.textPrimary),
                          onPressed: () => Scaffold.of(context).openDrawer(),
                        ),
                        const Expanded(
                          child: Text(
                            'Уведомления',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),
                ),
              ),
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 280,
                      height: 280,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          AnimatedBuilder(
                            animation: Listenable.merge(
                                [_pulseScale]),
                            builder: (context, child) => Transform.scale(
                              scale: 1 + (_pulseScale.value * 0.06),
                              child: child,
                            ),
                            child: PowerButton(
                              isConnected: state.isConnected,
                              enabled: !_isAnimating && !state.isBusy,
                              onTap: () => _handleTap(vpnService),
                            ),
                          ),
                          if (_showDome)
                            AnimatedBuilder(
                              animation: Listenable.merge(
                                  [_domeSlide, _domeOpacity]),
                              builder: (context, child) {
                                final dy =
                                    (_domeSlide.value - 1) * _domeTravel;
                                return Opacity(
                                  opacity: _domeOpacity.value,
                                  child: Transform.translate(
                                    offset: Offset(0, dy),
                                    child: child,
                                  ),
                                );
                              },
                              child: const Kolpak(size: 260),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    FadeTransition(
                      opacity: _uiFade,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.15),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        child: Text(
                          _statusText(state),
                          key: ValueKey(state),
                          style: TextStyle(
                            color: _statusColor(state),
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: FadeTransition(
                  opacity: _uiFade,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
                    child: StatusCard(
                      server: vpnService.selectedServer,
                      expireAt: vpnService.expireAt,
                      onTap: _openServerList,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
