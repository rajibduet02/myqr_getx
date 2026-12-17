import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

class AppIconContainer extends StatelessWidget {
  const AppIconContainer({
    super.key,
    required this.child,
    this.size = AppSpacing.iconContainerSize,
    this.backgroundColor = AppColors.iconContainer,
    this.borderRadius = AppSpacing.iconContainerRadius,
    this.gradient,
    this.padding = const EdgeInsets.all(12),
  });

  final Widget child;
  final double size;
  final Color backgroundColor;
  final double borderRadius;
  final Gradient? gradient;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? backgroundColor : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}
