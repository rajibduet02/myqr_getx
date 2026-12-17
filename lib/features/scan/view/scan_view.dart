import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../../core/constants/attoqr_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_styles.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/glass_theme.dart';
import '../../../shared/widgets/ad_banner_widget.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_gradient_button.dart';
import '../../../shared/widgets/app_secondary_button.dart';
import '../../../shared/widgets/attoqr_icon.dart';
import '../../../shared/widgets/card_component.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/glass_fab.dart';
import '../binding/scan_binding.dart';
import '../controller/scan_controller.dart';
import '../widgets/emvco_validation_glass_panel.dart';

class ScanView extends GetView<ScanController> {
  const ScanView({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<ScanController>()) {
      ScanBinding().dependencies();
    }

    return Scaffold(
      primary: false,
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.md,
              AppSpacing.screenPadding,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: AppGradientButton(
                    label: 'Camera',
                    onPressed: controller.scanFromCamera,
                    icon: const AttoQrIcon(
                      AttoQrAssets.camera,
                      tone: AttoQrIconTone.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppSecondaryButton(
                    label: 'Gallery',
                    onPressed: controller.scanFromGallery,
                    icon: const AttoQrIcon(
                      AttoQrAssets.gallery,
                      tone: AttoQrIconTone.navy,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Obx(
            () {
              if (!controller.hasScannedEmvco) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  0,
                  AppSpacing.screenPadding,
                  AppSpacing.sm,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (!controller.isRaw.value)
                      Expanded(
                        child: GlassContainer(
                          strong: true,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          borderRadius: GlassTheme.borderRadiusSmall,
                          child: TextField(
                            controller: controller.searchController,
                            cursorColor: AppColors.primary,
                            style: AppStyles.normalText,
                            decoration: GlassTheme.searchDecoration(
                              labelText: 'Search Fields',
                              prefixIcon: const Padding(
                                padding: EdgeInsets.all(12),
                                child: AttoQrIcon(
                                  AttoQrAssets.search,
                                  tone: AttoQrIconTone.orange,
                                ),
                              ),
                              suffixIcon: controller.searchController.text.isNotEmpty
                                  ? IconButton(
                                      tooltip: 'Clear search',
                                      icon: const AttoQrIcon(
                                        AttoQrAssets.close,
                                        tone: AttoQrIconTone.orange,
                                      ),
                                      onPressed: controller.clearSearch,
                                    )
                                  : const SizedBox(width: 48, height: 48),
                            ),
                            onChanged: controller.searchList,
                          ),
                        ),
                      ),
                    GlassContainer(
                      margin: EdgeInsets.only(
                        left: controller.isRaw.value ? 0 : 8,
                      ),
                      strong: true,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      borderRadius: GlassTheme.borderRadiusSmall,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Raw Data', style: AppStyles.normalText),
                          Checkbox(
                            value: controller.isRaw.value,
                            onChanged: controller.toggleRaw,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const AdBannerWidget(placement: AdPlacement.scanTab),
          Obx(() => _buildResults(context)),
        ],
      ),
      floatingActionButton: Obx(
        () => controller.showFloatingAction.value
            ? GlassFab(
                tooltip: 'Back to main data',
                onPressed: controller.backToMainData,
                child: const AttoQrIcon(
                  AttoQrAssets.back,
                  tone: AttoQrIconTone.white,
                ),
              )
            : const SizedBox.shrink(),
      ),
    );
  }

  Widget _buildResults(BuildContext context) {
    if (controller.isValidEmvco.value) {
      if (controller.isRaw.value) {
        return Expanded(
          child: _buildEmvcoResultStack(
            context,
            scrollChild: Obx(
              () {
                final bottomPadding = _validationBottomPadding(context);
                return Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    0,
                    AppSpacing.screenPadding,
                    bottomPadding,
                  ),
                  child: GlassContainer(
                    strong: true,
                    padding: const EdgeInsets.all(12),
                    child: TextFormField(
                      maxLines: null,
                      expands: true,
                      keyboardType: TextInputType.multiline,
                      decoration: GlassTheme.inputDecoration(
                        hintText: 'Raw QR data',
                        prefixIcon: const Padding(
                          padding: EdgeInsets.all(12),
                          child: AttoQrIcon(
                            AttoQrAssets.scan,
                            tone: AttoQrIconTone.orange,
                          ),
                        ),
                        multiline: true,
                      ),
                      textAlign: TextAlign.center,
                      style: AppStyles.mediumText,
                      controller: controller.qrTextController,
                    ),
                  ),
                );
              },
            ),
          ),
        );
      }
      return Expanded(
        child: _buildEmvcoResultStack(
          context,
          scrollChild: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: GlassContainer(
              strong: true,
              padding: const EdgeInsets.all(4),
              child: Obx(
                () => ListView.builder(
                  padding: EdgeInsets.fromLTRB(
                    8,
                    8,
                    8,
                    _validationBottomPadding(context),
                  ),
                  itemCount: controller.fieldDetails.length,
                  itemBuilder: (context, index) => _fieldItem(context, index),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Obx(
      () {
        if (!controller.showNormalQr.value) {
          return Expanded(
            child: AppEmptyState(
              title: 'Scan a QR code',
              message:
                  'Use the camera or gallery to decode EMVCo payment QR codes and other QR content.',
              illustration: SvgPicture.asset(
                AttoQrAssets.scannerIllustration,
                width: 200,
                height: 200,
              ),
            ),
          );
        }
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    controller.contentType.value,
                    style: AppTypography.title,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  InkWell(
                    onTap: controller.launchContent,
                    child: TextFormField(
                      textAlign: TextAlign.start,
                      controller: controller.qrTextController,
                      readOnly: true,
                      maxLines: null,
                      style: AppStyles.hyperLinkText,
                      decoration: GlassTheme.inputDecoration(
                        labelText: 'QR Content',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  double _validationBottomPadding(BuildContext context) {
    if (!controller.shouldDisplayValidationPanel) {
      return 8;
    }
    return EmvcoValidationGlassPanel.scrollBottomPadding(context);
  }

  Widget _buildEmvcoResultStack(
    BuildContext context, {
    required Widget scrollChild,
  }) {
    return Obx(
      () {
        final showPanel = controller.shouldDisplayValidationPanel;

        return Stack(
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            Positioned.fill(child: scrollChild),
            if (showPanel)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: EmvcoValidationGlassPanel(
                  status: controller.emvcoValidationStatus.value!,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _fieldItem(BuildContext context, int index) {
    final field = controller.fieldDetails[index];
    return CardComponent(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${field.tag} - ${field.specification.Name.toUpperCase()}',
            style: AppStyles.mediumText,
          ),
          const SizedBox(height: 8),
          Text(field.value, style: AppTypography.bodyMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                'Format: ${field.specification.Format}',
                style: AppStyles.secondaryText,
              ),
              Text(
                'Length: ${field.specification.Length}',
                style: AppStyles.secondaryText,
              ),
              Text(
                'Presence: ${field.specification.Presence}',
                style: AppStyles.secondaryText,
              ),
            ],
          ),
          const Divider(height: 24),
          if (controller.shouldShowExtractButton(field))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppGradientButton(
                label: 'Extract',
                expanded: false,
                onPressed: () => controller.onExtractTap(field),
                icon: const AttoQrIcon(
                  AttoQrAssets.info,
                  tone: AttoQrIconTone.white,
                ),
              ),
            ),
          Text(
            'Comments: ${field.specification.Comments}',
            style: AppStyles.normalText,
          ),
        ],
      ),
    );
  }
}
