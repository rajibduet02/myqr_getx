import 'package:flutter/material.dart';

import '../../core/constants/attoqr_assets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_styles.dart';
import 'attoqr_icon.dart';

/// Search input for selection lists and searchable dropdowns.
class AppSearchField extends StatelessWidget {
  const AppSearchField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: AppSpacing.inputHeight),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: TextField(
        controller: controller,
        cursorColor: AppColors.primary,
        style: AppStyles.formTextStyle,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: AppStyles.formTextStyle.copyWith(
            color: AppColors.textSecondary,
          ),
          prefixIcon: const Padding(
            padding: EdgeInsets.all(12),
            child: AttoQrIcon(AttoQrAssets.search, tone: AttoQrIconTone.orange),
          ),
          filled: true,
          fillColor: Colors.transparent,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
        ),
        onChanged: onChanged,
      ),
    );
  }
}

/// Empty state shown when a search query matches no items.
class AppSearchNoResults extends StatelessWidget {
  const AppSearchNoResults({super.key});

  static const message = 'No matching items found.';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: AppStyles.formTextStyle.copyWith(color: AppColors.textSecondary),
      ),
    );
  }
}
