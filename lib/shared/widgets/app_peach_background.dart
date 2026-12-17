import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Soft peach page background with faint circular accents (CRC / form screens).
class AppPeachBackground extends StatelessWidget {
  const AppPeachBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.peach),
        Positioned(
          left: -60,
          bottom: 40,
          child: _softCircle(180, AppColors.primary.withValues(alpha: 0.07)),
        ),
        Positioned(
          right: -40,
          bottom: 120,
          child: _softCircle(140, AppColors.primaryLight.withValues(alpha: 0.08)),
        ),
        Positioned(
          right: 40,
          bottom: -30,
          child: _softCircle(120, AppColors.primary.withValues(alpha: 0.05)),
        ),
      ],
    );
  }

  Widget _softCircle(double size, Color color) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          boxShadow: [
            BoxShadow(
              color: color,
              blurRadius: 40,
              spreadRadius: 12,
            ),
          ],
        ),
      ),
    );
  }
}
