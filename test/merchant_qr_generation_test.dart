import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:myqr_getx/core/services/ad_service.dart';
import 'package:myqr_getx/features/merchant_qr/controller/merchant_qr_controller.dart';
import 'package:myqr_getx/shared/emvco/emvco_crc.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MerchantQrController controller;

  setUp(() {
    Get.testMode = true;
    Get.reset();
    Get.put<AdService>(AdService());
    controller = MerchantQrController();
    controller.onInit();
  });

  tearDown(() {
    controller.onClose();
    Get.reset();
  });

  void fillRequired() {
    controller.liControllers[2].text = '0004TEST';
    controller.liControllers[52].text = '5411';
    controller.liControllers[53].text = '840';
    controller.liControllers[58].text = 'US';
    controller.liControllers[59].text = 'ATTO SHOP';
    controller.liControllers[60].text = 'DHAKA';
  }

  test('missing merchant fields block generation', () {
    expect(controller.validateMerchantQrBeforeGeneration(), isNotNull);
  });

  test('invalid merchant category code blocks generation', () {
    fillRequired();
    controller.liControllers[52].text = '54';

    expect(controller.validateMerchantQrBeforeGeneration(), contains('52'));
  });

  test('dynamic QR without an amount blocks generation', () {
    fillRequired();
    controller.setInitiationMethod('12');

    expect(controller.validateMerchantQrBeforeGeneration(), contains('54'));
  });

  test('a complete merchant form still appends CRC-16/CCITT-FALSE', () {
    fillRequired();
    controller.setInitiationMethod('11');

    expect(controller.validateMerchantQrBeforeGeneration(), isNull);

    final qr = controller.buildFinalQr();
    final dataForCrc = qr.substring(0, qr.length - 4);
    final storedCrc = qr.substring(qr.length - 4);

    expect(dataForCrc.endsWith('6304'), isTrue);
    expect(storedCrc, controller.generateCrc(dataForCrc));
    expect(storedCrc, EmvcoCrc.calculate(dataForCrc));
    expect(qr.contains('52045411'), isTrue);
    expect(qr.contains('5909ATTO SHOP'), isTrue);
  });
}
