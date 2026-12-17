import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// Content panel under the gradient app bar.
///
/// Uses the cool off-white surface from the reference mock (not pure white),
/// so white cards stay visible on top.
class AppContentSheet extends StatelessWidget {
  const AppContentSheet({
    super.key,
    required this.child,
    this.topRadius = AppSpacing.bottomSheetRadius,
    this.backgroundColor = AppColors.background,
  });

  final Widget child;
  final double topRadius;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(topRadius),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
