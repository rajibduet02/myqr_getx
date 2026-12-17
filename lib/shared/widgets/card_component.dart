import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import 'app_card.dart';

class CardComponent extends StatelessWidget {
  final Color? color;
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  const CardComponent({
    super.key,
    this.color,
    required this.child,
    this.onTap,
    this.padding,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: margin ?? const EdgeInsets.only(bottom: 8, top: 8),
      padding: padding ?? EdgeInsets.zero,
      color: color ?? Colors.white,
      borderRadius: AppSpacing.cardRadius,
      onTap: onTap,
      child: child,
    );
  }
}
