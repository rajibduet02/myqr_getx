import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../../core/constants/attoqr_assets.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/ad_banner_widget.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_gradient_button.dart';
import '../../../shared/widgets/app_icon_container.dart';
import '../../../shared/widgets/app_secondary_button.dart';
import '../../../shared/widgets/attoqr_icon.dart';
import '../binding/generate_binding.dart';
import '../controller/generate_controller.dart';

class GenerateView extends GetView<GenerateController> {
  const GenerateView({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<GenerateController>()) {
      GenerateBinding().dependencies();
    }

    return Scaffold(
      primary: false,
      backgroundColor: Colors.transparent,
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.md,
            AppSpacing.screenPadding,
            AppSpacing.xxl,
          ),
          children: [
            AppCard(
              child: Column(
                children: [
                  SvgPicture.asset(
                    AttoQrAssets.generateIllustration,
                    width: 160,
                    height: 160,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Generate QR Codes',
                    style: AppTypography.title,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Create EMVCo merchant or client QR codes, or generate other everyday QR types.',
                    style: AppTypography.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              onTap: () => Get.toNamed(AppRoutes.emvcoGenerator),
              child: Row(
                children: [
                  const AppIconContainer(
                    child: AttoQrIcon(
                      AttoQrAssets.merchant,
                      tone: AttoQrIconTone.orange,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('EMVCo QR', style: AppTypography.titleSmall),
                        const SizedBox(height: 4),
                        Text(
                          'Merchant and client payment QR',
                          style: AppTypography.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const AttoQrIcon(
                    AttoQrAssets.chevronRight,
                    tone: AttoQrIconTone.navy,
                    size: 20,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              onTap: () => Get.toNamed(AppRoutes.otherQr),
              child: Row(
                children: [
                  const AppIconContainer(
                    child: AttoQrIcon(
                      AttoQrAssets.grid,
                      tone: AttoQrIconTone.orange,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Other QR', style: AppTypography.titleSmall),
                        const SizedBox(height: 4),
                        Text(
                          'URL, text, email, SMS, Wi-Fi and more',
                          style: AppTypography.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const AttoQrIcon(
                    AttoQrAssets.chevronRight,
                    tone: AttoQrIconTone.navy,
                    size: 20,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppGradientButton(
              label: 'Open EMVCo Generator',
              onPressed: () => Get.toNamed(AppRoutes.emvcoGenerator),
              icon: const AttoQrIcon(
                AttoQrAssets.generate,
                tone: AttoQrIconTone.white,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppSecondaryButton(
              label: 'Open Other QR',
              onPressed: () => Get.toNamed(AppRoutes.otherQr),
              icon: const AttoQrIcon(
                AttoQrAssets.grid,
                tone: AttoQrIconTone.navy,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const AdBannerWidget(placement: AdPlacement.generateTab),
          ],
        ),
      ),
    );
  }
}
