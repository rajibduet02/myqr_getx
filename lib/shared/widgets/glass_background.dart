import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/constants/attoqr_assets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_gradients.dart';

class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppGradients.softPeach),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.55,
              child: SvgPicture.asset(
                AttoQrAssets.backgroundPeach,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
              ),
            ),
          ),
          _blob(
            top: -80,
            right: -60,
            size: 220,
            color: AppColors.primary.withValues(alpha: 0.10),
          ),
          _blob(
            bottom: 40,
            left: -40,
            size: 180,
            color: AppColors.primaryLight.withValues(alpha: 0.08),
          ),
        ],
      ),
    );
  }

  Widget _blob({
    double? top,
    double? bottom,
    double? left,
    double? right,
    required double size,
    required Color color,
  }) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            boxShadow: [
              BoxShadow(
                color: color,
                blurRadius: 50,
                spreadRadius: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
