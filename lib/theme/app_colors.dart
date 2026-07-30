import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color backgroundTop = Color(0xFF0B0B0F);
  static const Color backgroundBottom = Color(0xFF1A1228);

  static const Color accent = Color(0xFF7C5CFF);

  static const Color cardBackground = Color(0xFF14121C);
  static const Color cardBorder = Color(0x267C5CFF); // rgba(124,92,255,0.15)

  static const Color textPrimary = Color(0xFFF2F1F7);
  static const Color textSecondary = Color(0xFF9C97AD);

  static const Color disconnectedGrey = Color(0xFF7A7887);
  static const Color connectingYellow = Color(0xFFE0C34C);
  static const Color error = Color(0xFFFF6B6B);

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [backgroundTop, backgroundBottom],
  );

  static RadialGradient powerButtonGlow({required bool connected}) {
    final glowColor = connected ? accent : disconnectedGrey;
    return RadialGradient(
      colors: [
        glowColor.withValues(alpha: connected ? 0.35 : 0.12),
        glowColor.withValues(alpha: 0.0),
      ],
    );
  }
}
