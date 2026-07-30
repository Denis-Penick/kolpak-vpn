import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/vpn_server.dart';
import '../../services/vpn_connection_service_base.dart';
import '../../theme/app_colors.dart';
import '../../widgets/gradient_background.dart';

class ServerListScreen extends StatelessWidget {
  const ServerListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vpnService = context.watch<VpnConnectionServiceBase>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Серверы'),
      ),
      body: GradientBackground(
        child: SafeArea(
          child: RefreshIndicator(
            color: AppColors.accent,
            backgroundColor: AppColors.cardBackground,
            onRefresh: () => vpnService.refreshServers(),
            child: vpnService.servers.isEmpty
                ? ListView(
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.6,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (vpnService.isLoadingServers) ...[
                                const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: AppColors.accent,
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],
                              Text(
                                vpnService.isLoadingServers
                                    ? 'Загрузка серверов...'
                                    : (vpnService.lastError ??
                                        'Список серверов пуст'),
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: vpnService.servers.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final server = vpnService.servers[index];
                      final isSelected =
                          vpnService.selectedServer?.link == server.link;
                      return _StaggeredEntrance(
                        index: index,
                        child: _ServerTile(
                          server: server,
                          isSelected: isSelected,
                          onTap: () {
                            vpnService.selectServer(server);
                            Navigator.of(context).pop();
                          },
                        ),
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}

/// Fades and slides each list item up into place, staggered a little by
/// index, the first time it appears on screen.
class _StaggeredEntrance extends StatelessWidget {
  const _StaggeredEntrance({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final delay = (index * 40).clamp(0, 320).toInt();
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 260 + delay),
      curve: Curves.easeOut,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * 14),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class _ServerTile extends StatefulWidget {
  const _ServerTile({
    required this.server,
    required this.isSelected,
    required this.onTap,
  });

  final VpnServer server;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_ServerTile> createState() => _ServerTileState();
}

class _ServerTileState extends State<_ServerTile> {
  bool _isPinging = false;

  Future<void> _ping() async {
    if (_isPinging) return;
    setState(() => _isPinging = true);
    await context.read<VpnConnectionServiceBase>().pingServer(widget.server);
    if (mounted) setState(() => _isPinging = false);
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: widget.onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: widget.isSelected ? AppColors.accent : AppColors.cardBorder,
            width: widget.isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Text(widget.server.countryFlag, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                widget.server.remark,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              VpnServer.pingLabel(widget.server.ping),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            SizedBox(
              width: 36,
              height: 36,
              child: _isPinging
                  ? const Padding(
                      padding: EdgeInsets.all(10),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.accent,
                      ),
                    )
                  : IconButton(
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.network_ping,
                        color: AppColors.textSecondary,
                        size: 18,
                      ),
                      tooltip: 'Проверить пинг',
                      onPressed: _ping,
                    ),
            ),
            if (widget.isSelected) ...[
              const SizedBox(width: 4),
              const Icon(Icons.check_circle, color: AppColors.accent, size: 18),
            ],
          ],
        ),
      ),
    );
  }
}
