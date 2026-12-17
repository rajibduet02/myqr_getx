import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/attoqr_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_styles.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_gradient_button.dart';
import '../../../shared/widgets/app_peach_background.dart';
import '../../../shared/widgets/attoqr_icon.dart';
import '../../../shared/widgets/glass_app_bar.dart';
import '../controller/generate_crc_controller.dart';

class GenerateCrcView extends GetView<GenerateCrcController> {
  const GenerateCrcView({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const AppPeachBackground(),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: GlassAppBar.build(
            title: const Text('Generate CRC', style: AppStyles.appBarText),
            centerTitle: true,
          ),
          body: SafeArea(
            top: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    AppSpacing.lg,
                    AppSpacing.screenPadding,
                    AppSpacing.xxl,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - AppSpacing.xxl,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppCard(
                          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.iconContainer,
                                      borderRadius: BorderRadius.circular(
                                        AppSpacing.iconContainerRadius,
                                      ),
                                      border: Border.all(
                                        color: AppColors.primary.withValues(
                                          alpha: 0.35,
                                        ),
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: const AttoQrIcon(
                                      AttoQrAssets.calculator,
                                      tone: AttoQrIconTone.orange,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'EMVCo Payload',
                                          style: AppTypography.titleSmall.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'Paste the payload including Tag 63 and length (6304), without the CRC value.',
                                          style: AppTypography.bodySmall.copyWith(
                                            color: AppColors.textSecondary,
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              _PayloadInput(
                                controller: controller.payloadController,
                                onPaste: controller.pasteFromClipboard,
                                onClear: controller.clearInput,
                              ),
                              ValueListenableBuilder<TextEditingValue>(
                                valueListenable: controller.payloadController,
                                builder: (context, value, _) {
                                  final length = value.text
                                      .trim()
                                      .replaceAll(RegExp(r'\s+'), '')
                                      .length;
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: Align(
                                      alignment: Alignment.centerRight,
                                      child: Text(
                                        '$length characters',
                                        style: AppTypography.caption.copyWith(
                                          color: AppColors.textSecondary,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        AppGradientButton(
                          label: 'Generate CRC',
                          onPressed: controller.generateCrc,
                          icon: const AttoQrIcon(
                            AttoQrAssets.scan,
                            tone: AttoQrIconTone.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _PayloadInput extends StatelessWidget {
  const _PayloadInput({
    required this.controller,
    required this.onPaste,
    required this.onClear,
  });

  final TextEditingController controller;
  final VoidCallback onPaste;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 168),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Stack(
        children: [
          TextField(
            controller: controller,
            maxLines: 10,
            minLines: 7,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            cursorColor: AppColors.primary,
            style: AppTypography.body.copyWith(
              fontFamily: 'monospace',
              fontSize: 14,
              color: AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: '000201010211...6304',
              hintStyle: AppTypography.body.copyWith(
                color: AppColors.textSecondary,
                fontFamily: 'monospace',
                fontSize: 14,
              ),
              filled: true,
              fillColor: Colors.transparent,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.fromLTRB(16, 14, 16, 52),
            ),
          ),
          Positioned(
            right: 8,
            bottom: 8,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.textPrimary.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Paste from clipboard',
                    onPressed: onPaste,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: const AttoQrIcon(
                      AttoQrAssets.clipboard,
                      tone: AttoQrIconTone.orange,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 24,
                    color: AppColors.border,
                  ),
                  IconButton(
                    tooltip: 'Clear',
                    onPressed: onClear,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: const AttoQrIcon(
                      AttoQrAssets.close,
                      tone: AttoQrIconTone.orange,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
