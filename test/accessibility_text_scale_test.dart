import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:myqr_getx/core/services/ad_service.dart';
import 'package:myqr_getx/features/qr_image/controller/qr_image_controller.dart';
import 'package:myqr_getx/features/qr_image/view/qr_image_view.dart';
import 'package:myqr_getx/features/scan/widgets/emvco_validation_glass_panel.dart';
import 'package:myqr_getx/shared/emvco/emvco_qr_validation_result.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.testMode = true;
    Get.reset();
    Get.put<AdService>(AdService(), permanent: true);
  });

  tearDown(Get.reset);

  testWidgets('QR image screen keeps the share button', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Get.routing.args = '0002016304ABCD';
    Get.put(QrImageController());

    await tester.pumpWidget(const GetMaterialApp(home: QrImageScreen()));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('SHARE'), findsOneWidget);
    expect(find.text('QR Image'), findsOneWidget);
  });

  testWidgets('incomplete payment status is not labeled Valid QR', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: EmvcoValidationGlassPanel(
            status: EmvcoValidationStatus.incompletePayment,
          ),
        ),
      ),
    );

    expect(find.text('Valid QR'), findsNothing);
    expect(find.text('Valid payment QR'), findsNothing);
    expect(find.textContaining('payment fields incomplete'), findsOneWidget);
  });
}
