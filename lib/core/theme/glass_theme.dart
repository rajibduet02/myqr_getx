import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_shadows.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Design-system surface tokens kept under the legacy [GlassTheme] name so
/// existing form/sheet call sites keep working after the Material 3 redesign.
class GlassTheme {
  GlassTheme._();

  static const double blur = 0;
  static const double blurLight = 0;
  static const double borderRadius = AppSpacing.cardRadius;
  static const double borderRadiusSmall = AppSpacing.inputRadius;

  static const double fillOpacity = 1;
  static const double fillOpacityStrong = 1;
  static const double appBarOpacity = 1;
  static const double buttonOpacity = 1;

  static Color get borderColor => AppColors.border;
  static Color get borderColorSubtle => AppColors.border;
  static Color get glassFill => AppColors.card;
  static Color get glassFillStrong => AppColors.card;

  static List<BoxShadow> get shadow => AppShadows.card;

  static InputDecoration searchDecoration({
    String? labelText,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: labelText,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: false,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      labelStyle: AppTypography.body.copyWith(color: AppColors.textSecondary),
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
    );
  }

  static InputDecoration inputDecoration({
    String? labelText,
    String? hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
    bool multiline = false,
    String? errorText,
  }) {
    final radius = BorderRadius.circular(
      multiline ? AppSpacing.cardRadius : AppSpacing.inputRadius,
    );
    final border = OutlineInputBorder(
      borderRadius: radius,
      borderSide: const BorderSide(color: AppColors.border),
    );
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      errorText: errorText,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.inputBackground,
      labelStyle: AppTypography.body.copyWith(color: AppColors.textSecondary),
      hintStyle: AppTypography.body.copyWith(color: AppColors.textSecondary),
      errorStyle: AppTypography.caption.copyWith(color: AppColors.error),
      contentPadding: EdgeInsets.symmetric(
        horizontal: 16,
        vertical: multiline ? 16 : 16,
      ),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }
}
