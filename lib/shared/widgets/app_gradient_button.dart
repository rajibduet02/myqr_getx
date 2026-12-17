import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_gradients.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

class AppGradientButton extends StatelessWidget {
  const AppGradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expanded = true,
    this.height = AppSpacing.buttonHeight,
    this.loading = false,
    this.enabled = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final Widget? icon;
  final bool expanded;
  final double height;
  final bool loading;
  final bool enabled;

  bool get _isEnabled => enabled && !loading && onPressed != null;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      children: [
        if (loading)
          const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: AppColors.white,
            ),
          )
        else ...[
          if (icon != null) ...[
            icon!,
            const SizedBox(width: 10),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.button,
            ),
          ),
        ],
      ],
    );

    return Opacity(
      opacity: _isEnabled ? 1 : 0.55,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isEnabled ? onPressed : null,
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          child: Ink(
            height: height,
            width: expanded ? double.infinity : null,
            decoration: BoxDecoration(
              gradient: _isEnabled ? AppGradients.brand : null,
              color: _isEnabled ? null : AppColors.disabledBackground,
              borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
              boxShadow: _isEnabled ? AppShadows.button : null,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}
