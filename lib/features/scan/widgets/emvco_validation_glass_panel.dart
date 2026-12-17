import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_styles.dart';
import '../../../shared/emvco/emvco_qr_validation_result.dart';

class EmvcoValidationGlassPanel extends StatelessWidget {
  const EmvcoValidationGlassPanel({
    super.key,
    required this.status,
  });

  final EmvcoValidationStatus status;

  static const double horizontalMargin = 16;
  static const double bottomMargin = 12;
  static const double contentVerticalPadding = 16;

  static double scrollBottomPadding(BuildContext context) {
    const contentHeight = 48.0;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    return contentVerticalPadding * 2 +
        contentHeight +
        bottomMargin +
        safeBottom +
        horizontalMargin;
  }

  @override
  Widget build(BuildContext context) {
    final (Color surfaceColor, Color accentColor, IconData icon) = switch (status) {
      EmvcoValidationStatus.valid => (
          AppColors.successSoft,
          AppColors.success,
          Icons.check_circle_rounded,
        ),
      EmvcoValidationStatus.incompletePayment => (
          AppColors.warningSoft,
          AppColors.warning,
          Icons.info_rounded,
        ),
      EmvcoValidationStatus.invalidCrc ||
      EmvcoValidationStatus.invalidSignature =>
        (
          AppColors.errorSoft,
          AppColors.error,
          Icons.cancel_rounded,
        ),
    };
    final label = switch (status) {
      EmvcoValidationStatus.valid => 'Valid payment QR',
      EmvcoValidationStatus.invalidCrc => 'Invalid CRC',
      EmvcoValidationStatus.invalidSignature => 'Invalid signature',
      EmvcoValidationStatus.incompletePayment =>
        'CRC valid, payment fields incomplete',
    };

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          horizontalMargin,
          0,
          horizontalMargin,
          bottomMargin,
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.97, end: 1).animate(animation),
                child: child,
              ),
            );
          },
          child: DecoratedBox(
            key: ValueKey(status),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
              color: surfaceColor,
              border: Border.all(
                color: accentColor.withValues(alpha: 0.35),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: contentVerticalPadding,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: accentColor, size: 26),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: AppStyles.mediumText.copyWith(
                        color: accentColor,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}