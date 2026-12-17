import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart' as qr;
import 'package:screenshot/screenshot.dart';

import '../../../core/constants/attoqr_assets.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_styles.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/ad_banner_widget.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/attoqr_icon.dart';
import '../../../shared/widgets/glass_app_bar.dart';
import '../../../shared/widgets/glass_fab.dart';
import '../../../shared/widgets/glass_scaffold.dart';
import '../../../shared/widgets/qr_result_actions.dart';
import '../controller/qr_image_controller.dart';

/// Layout constants for the shared QR image.
///
/// The side length is the viewport width minus the card margin, padding,
/// and border, so a 360dp phone does not overflow.
class QrImageMetrics {
  QrImageMetrics._();

  static const double margin = 16;
  static const double padding = 20;
  static const double borderWidth = 1;

  /// Logo side relative to the previous 45px logo on a 320px code.
  static const double logoFraction = 45 / 320;

  static double sideForViewport(double viewportWidth) {
    final chrome = (margin + padding + borderWidth) * 2;
    final side = viewportWidth - chrome;
    if (side <= 0) {
      return 0;
    }
    return side;
  }

  static double logoSide(double qrSide) => qrSide * logoFraction;
}

class QrImageScreen extends GetWidget<QrImageController> {
  const QrImageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      appBar: GlassAppBar.build(
        title: const Text('QR Image', style: AppStyles.appBarText),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final qrSide = QrImageMetrics.sideForViewport(constraints.maxWidth);
          final logoSide = QrImageMetrics.logoSide(qrSide);
          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (qrSide > 0)
                    AppCard(
                      margin: const EdgeInsets.all(QrImageMetrics.margin),
                      padding: const EdgeInsets.all(QrImageMetrics.padding),
                      child: Column(
                        children: [
                          Text(
                            'Your QR is ready',
                            style: AppTypography.title,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Share or save this QR code.',
                            style: AppTypography.bodySmall,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Screenshot(
                            controller: controller.screenshotController,
                            child: qr.QrImageView(
                              data: controller.qrString,
                              version: qr.QrVersions.auto,
                              size: qrSide,
                              gapless: false,
                              errorCorrectionLevel: qr.QrErrorCorrectLevel.H,
                              backgroundColor: Colors.white,
                              embeddedImage:
                                  const AssetImage('assets/images/logo.png'),
                              embeddedImageStyle: qr.QrEmbeddedImageStyle(
                                size: Size.square(logoSide),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: QrResultActions(
                      shareLabel: 'SHARE',
                      onShare: controller.shareScreenshot,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const AdBannerWidget(placement: AdPlacement.qrImage),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: GlassFab(
        tooltip: 'Back',
        onPressed: Get.back,
        child: const AttoQrIcon(
          AttoQrAssets.back,
          tone: AttoQrIconTone.white,
        ),
      ),
    );
  }
}
