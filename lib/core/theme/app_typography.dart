import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Inter-based typography scale for AttoQR.
class AppTypography {
  AppTypography._();

  static const String fontFamily = 'Inter';

  static TextStyle _base({
    double size = 15,
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.textPrimary,
    double height = 1.35,
    double? letterSpacing,
    TextDecoration? decoration,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      decoration: decoration,
    );
  }

  static final display = _base(size: 28, weight: FontWeight.w700, height: 1.2);
  static final headline = _base(size: 22, weight: FontWeight.w700, height: 1.25);
  static final title = _base(size: 18, weight: FontWeight.w600, height: 1.3);
  static final titleSmall = _base(size: 16, weight: FontWeight.w600);
  static final body = _base(size: 15, weight: FontWeight.w400);
  static final bodyMedium = _base(size: 15, weight: FontWeight.w500);
  static final bodySmall = _base(
    size: 13,
    weight: FontWeight.w400,
    color: AppColors.textSecondary,
  );
  static final label = _base(
    size: 13,
    weight: FontWeight.w500,
    color: AppColors.textSecondary,
  );
  static final button = _base(
    size: 15,
    weight: FontWeight.w600,
    color: AppColors.white,
    height: 1.2,
  );
  static final appBar = _base(
    size: 18,
    weight: FontWeight.w600,
    color: AppColors.white,
    height: 1.2,
  );
  static final caption = _base(
    size: 12,
    weight: FontWeight.w400,
    color: AppColors.textSecondary,
  );
  static final link = _base(
    size: 16,
    weight: FontWeight.w600,
    color: AppColors.primary,
    decoration: TextDecoration.underline,
  );

  static TextTheme textTheme() {
    return TextTheme(
      displayLarge: display,
      displayMedium: display.copyWith(fontSize: 24),
      headlineLarge: headline,
      headlineMedium: title,
      headlineSmall: titleSmall,
      titleLarge: title,
      titleMedium: titleSmall,
      titleSmall: bodyMedium,
      bodyLarge: body,
      bodyMedium: body,
      bodySmall: bodySmall,
      labelLarge: button.copyWith(color: AppColors.textPrimary),
      labelMedium: label,
      labelSmall: caption,
    );
  }
}
