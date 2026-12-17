import 'package:flutter/material.dart';

/// AttoQR Material 3 brand palette and surface tokens.
///
/// Header/content values are tuned to the redesign reference mock.
class AppColors {
  AppColors._();

  /// Brand orange used for accents, selected tabs, icons.
  static const primary = Color(0xFFFF5A1F);
  static const primaryLight = Color(0xFFFF8A00);
  static const primaryDark = Color(0xFFFF4500);

  /// Header gradient stops sampled from the reference mock.
  static const gradientStart = Color(0xFFFF8A00);
  static const gradientMid = Color(0xFFFF5A1F);
  static const gradientEnd = Color(0xFFFF4500);

  static const textPrimary = Color(0xFF10172F);
  static const textSecondary = Color(0xFF667085);

  static const charcoal = textPrimary;
  static const charcoalDark = Color(0xFF0B1020);
  static const charcoalLight = textSecondary;

  static const white = Colors.white;

  /// Cool content surface behind cards (reference body ~#F3F4F9).
  static const background = Color(0xFFF5F6FA);

  /// Soft peach used sparingly behind chrome / empty scaffolds.
  static const peach = Color(0xFFFFF8F5);

  static const card = Color(0xFFFFFFFF);
  static const iconContainer = Color(0xFFFFECE3);
  static const inputBackground = Color(0xFFF5F6FA);
  static const border = Color(0xFFD9DDE7);
  static const metaChip = Color(0xFFEEF0F6);
  static const surfaceTint = Color(0x14FF5A1F);

  static const success = Color(0xFF12B76A);
  static const successSoft = Color(0xFFECFDF3);
  static const error = Color(0xFFD92D20);
  static const errorSoft = Color(0xFFFEF3F2);
  static const warning = Color(0xFFF79009);
  static const warningSoft = Color(0xFFFFFAEB);
  static const info = Color(0xFF1570EF);
  static const infoSoft = Color(0xFFEFF8FF);

  static const disabled = Color(0xFFB0B7C3);
  static const disabledBackground = Color(0xFFF2F4F7);

  static const MaterialColor primarySwatch = MaterialColor(
    0xFFFF5A1F,
    {
      50: Color(0xFFFFF4ED),
      100: Color(0xFFFFECE3),
      200: Color(0xFFFFD0BC),
      300: Color(0xFFFFB08F),
      400: Color(0xFFFF8A55),
      500: Color(0xFFFF5A1F),
      600: Color(0xFFFF4500),
      700: Color(0xFFE63600),
      800: Color(0xFFCC2F00),
      900: Color(0xFFA32600),
    },
  );
}
