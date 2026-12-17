import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'app_gradient_button.dart';
import 'attoqr_icon.dart';

/// Legacy gradient CTA — now backed by [AppGradientButton].
class GlossyButton extends StatelessWidget {
  final Color color1;
  final Color color2;
  final String buttonText;
  final IconData? tapIcon;
  final IconData? normalIcon;
  final VoidCallback? onTap;
  final String? svgIconName;

  const GlossyButton({
    super.key,
    this.color1 = AppColors.primaryLight,
    this.color2 = AppColors.primary,
    this.buttonText = 'Button Text',
    this.tapIcon,
    this.normalIcon,
    this.onTap,
    this.svgIconName,
  });

  @override
  Widget build(BuildContext context) {
    return AppGradientButton(
      label: buttonText,
      onPressed: onTap,
      expanded: false,
      icon: svgIconName != null
          ? AttoQrIcon(svgIconName!, tone: AttoQrIconTone.white)
          : (normalIcon == null
              ? null
              : Icon(normalIcon, color: AppColors.white, size: 22)),
    );
  }
}
