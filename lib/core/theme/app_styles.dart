import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

class AppStyles {
  AppStyles._();

  static const normalText = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 15,
    fontFamily: AppTypography.fontFamily,
    fontWeight: FontWeight.w400,
    height: 1.35,
  );

  static const formTextStyle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 15,
    fontFamily: AppTypography.fontFamily,
    fontWeight: FontWeight.w400,
    height: 1.35,
  );

  static const appBarText = TextStyle(
    color: AppColors.white,
    fontSize: 18,
    fontFamily: AppTypography.fontFamily,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  static const buttonText = TextStyle(
    color: AppColors.white,
    fontSize: 15,
    fontFamily: AppTypography.fontFamily,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  static const mediumText = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 18,
    fontFamily: AppTypography.fontFamily,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );

  static const hyperLinkText = TextStyle(
    color: AppColors.primary,
    fontSize: 16,
    fontFamily: AppTypography.fontFamily,
    fontWeight: FontWeight.w600,
    decoration: TextDecoration.underline,
  );

  static const secondaryText = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 13,
    fontFamily: AppTypography.fontFamily,
    fontWeight: FontWeight.w400,
    height: 1.35,
  );

  static const captionText = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 12,
    fontFamily: AppTypography.fontFamily,
    fontWeight: FontWeight.w400,
  );

  static final primaryButtonStyle = ButtonStyle(
    foregroundColor: WidgetStateProperty.all<Color>(AppColors.white),
    backgroundColor: WidgetStateProperty.resolveWith<Color>(
      (states) {
        if (states.contains(WidgetState.disabled)) {
          return AppColors.disabledBackground;
        }
        return AppColors.primary;
      },
    ),
    overlayColor: WidgetStateProperty.all<Color>(
      AppColors.white.withValues(alpha: 0.12),
    ),
    elevation: WidgetStateProperty.all<double>(0),
    minimumSize: WidgetStateProperty.all(
      const Size(48, AppSpacing.buttonHeight),
    ),
    padding: WidgetStateProperty.all(
      const EdgeInsets.symmetric(horizontal: 16),
    ),
    shape: WidgetStateProperty.all<RoundedRectangleBorder>(
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
      ),
    ),
  );

  static final secondaryButtonStyle = ButtonStyle(
    foregroundColor: WidgetStateProperty.resolveWith<Color>(
      (states) {
        if (states.contains(WidgetState.disabled)) {
          return AppColors.disabled;
        }
        return AppColors.textPrimary;
      },
    ),
    backgroundColor: WidgetStateProperty.resolveWith<Color>(
      (states) {
        if (states.contains(WidgetState.disabled)) {
          return AppColors.disabledBackground;
        }
        return AppColors.card;
      },
    ),
    overlayColor: WidgetStateProperty.all<Color>(
      AppColors.primary.withValues(alpha: 0.08),
    ),
    elevation: WidgetStateProperty.all<double>(0),
    minimumSize: WidgetStateProperty.all(
      const Size(48, AppSpacing.buttonHeight),
    ),
    padding: WidgetStateProperty.all(
      const EdgeInsets.symmetric(horizontal: 16),
    ),
    side: WidgetStateProperty.all(
      const BorderSide(color: AppColors.border),
    ),
    shape: WidgetStateProperty.all<RoundedRectangleBorder>(
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
      ),
    ),
  );

  static final greenButtonStyle = primaryButtonStyle;
  static final orangeButtonStyle = secondaryButtonStyle;
}
