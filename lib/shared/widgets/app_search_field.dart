import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_styles.dart';

/// Search input for selection lists.
///
/// Must stay visually identical to the search field in the Tag 26
/// institution pickers (`MerchantQrTag26SheetTheme.fieldDecoration` /
/// `inputDecoration` with a `search_rounded` prefix icon).
class AppSearchField extends StatelessWidget {
  const AppSearchField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onChanged,
  });

  static const _fieldFill = Color(0xFFF7F8FA);
  static const _fieldBorder = Color(0xFFE3E6EA);
  static const _placeholder = Color(0xFF9AA3AD);
  static const _fieldRadius = 14.0;

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _fieldFill,
        borderRadius: BorderRadius.circular(_fieldRadius),
        border: Border.all(color: _fieldBorder, width: 1),
      ),
      child: TextField(
        controller: controller,
        cursorColor: AppColors.primary,
        style: AppStyles.formTextStyle,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: AppStyles.formTextStyle.copyWith(color: _placeholder),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: AppColors.primary.withValues(alpha: 0.75),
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
        style: AppStyles.formTextStyle.copyWith(color: const Color(0xFF7A828A)),
      ),
    );
  }
}
