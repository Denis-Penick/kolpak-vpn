import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';

class PowerButton extends StatefulWidget {
  const PowerButton({
    super.key,
    required this.isConnected,
    required this.enabled,
    required this.onTap,
  });

  final bool isConnected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  State<PowerButton> createState() => _PowerButtonState();
}

class _PowerButtonState extends State<PowerButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant PowerButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isConnected != widget.isConnected) _syncPulse();
  }

  void _syncPulse() {
    if (widget.isConnected) {
      _pulseController.repeat(reverse: true);
    } else {
      _pulseController.stop();
      _pulseController.value = 0;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color =
        widget.isConnected ? AppColors.accent : AppColors.disconnectedGrey;

    return GestureDetector(
      onTap: widget.enabled ? widget.onTap : null,
      onTapDown: widget.enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: widget.enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: widget.enabled ? () => setState(() => _pressed = false) : null,
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            final pulse = _pulseController.value;
            // Kept deliberately tight: a wide blur/spread here would wash
            // over the ring below and read as one soft glowing blob instead
            // of a crisp solid ring with a subtle halo behind it.
            final glowOpacity = widget.isConnected ? 0.30 + pulse * 0.20 : 0.0;
            final glowRadius = 14 + pulse * 8;

            return Container(
              width: 220,
              height: 220,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: widget.isConnected
                    ? [
                        BoxShadow(
                          color: color.withValues(alpha: glowOpacity),
                          blurRadius: glowRadius,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
              child: child,
            );
          },
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.cardBackground,
              border: Border.all(color: color.withValues(alpha: 1), width: 4),
            ),
            child: Icon(
              Icons.power_settings_new_rounded,
              color: color,
              size: 72,
            ),
          ),
        ),
      ),
    );
  }
}
