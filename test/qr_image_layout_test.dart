import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:myqr_getx/core/services/ad_service.dart';
import 'package:myqr_getx/features/qr_image/controller/qr_image_controller.dart';
import 'package:myqr_getx/features/qr_image/view/qr_image_view.dart';
import 'package:qr_flutter/qr_flutter.dart' as qr;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const merchantPayload =
      '00020101021226580014A000000615000101065641230212MBBQR0000001520459995303458540510.005802MY5910ATTO MERCH6006DHAKA6304ABCD';
  const clientPayload =
      '0002010102125910CLIENTNAME6304ABCD';

  setUp(() {
    Get.testMode = true;
    Get.reset();
    Get.put<AdService>(AdService(), permanent: true);
  });

  tearDown(Get.reset);

  test('360dp viewport leaves the QR inside the screen', () {
    final side = QrImageMetrics.sideForViewport(360);
    final chrome = (QrImageMetrics.margin +
            QrImageMetrics.padding +
            QrImageMetrics.borderWidth) *
        2;
    expect(side, greaterThan(0));
    expect(side + chrome, lessThanOrEqualTo(360));
    expect(QrImageMetrics.logoSide(side) / side, lessThan(0.2));
  });

  for (final entry in {
    'merchant': merchantPayload,
    'client': clientPayload,
  }.entries) {
    testWidgets('${entry.key} QR image fits a 360dp screen', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Get.routing.args = entry.value;
      Get.put(QrImageController());

      await tester.pumpWidget(const GetMaterialApp(home: QrImageScreen()));
      await tester.pump();

      expect(tester.takeException(), isNull);

      final image = tester.widget<qr.QrImageView>(find.byType(qr.QrImageView));
      final expectedSide = QrImageMetrics.sideForViewport(360);
      final renderedSide = image.size ?? 0;
      expect(Get.find<QrImageController>().qrString, entry.value);
      expect(image.errorCorrectionLevel, qr.QrErrorCorrectLevel.H);
      expect(renderedSide, expectedSide);
      expect(renderedSide, lessThanOrEqualTo(360));
      expect(tester.getSize(find.byType(qr.QrImageView)).width, expectedSide);

      final logo = image.embeddedImageStyle?.size?.width ?? 0;
      expect(logo, QrImageMetrics.logoSide(expectedSide));
      expect(logo, lessThan(renderedSide * 0.2));
    });
  }
}
