import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:myqr_getx/core/services/ad_service.dart';
import 'package:myqr_getx/features/scan/controller/scan_controller.dart';
import 'package:myqr_getx/shared/models/emv_field.dart';
import 'package:myqr_getx/shared/models/emv_spec.dart';
import 'package:myqr_getx/shared/repositories/emvco_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const nested = '0003ABC0103XYZ';

  group('merchant account template 26-51', () {
    test('repository names tag 01 as payment network specific', () {
      final fields = EmvcoRepository().extractEmvcoInformation(nested, '26-51');
      final guid = fields.firstWhere((field) => field.tag == '00');
      final network = fields.firstWhere((field) => field.tag == '01');

      expect(guid.specification.Name, 'Globally Unique Identifier');
      expect(network.specification.Name, 'Payment network specific');
      expect(network.value, 'XYZ');
    });

    test('unreserved template still names tag 01 as context specific data', () {
      final fields = EmvcoRepository().extractEmvcoInformation(nested, '80-99');
      final network = fields.firstWhere((field) => field.tag == '01');

      expect(network.specification.Name, 'Context Specific Data');
    });

    test('scan extract of tag 26 uses the merchant account template', () {
      Get.testMode = true;
      Get.reset();
      Get.put<AdService>(AdService());
      final controller = ScanController();
      addTearDown(() {
        controller.onClose();
        Get.reset();
      });

      const spec = EMVSpec(
        Id: '26',
        Name: 'account',
        Format: 'ANS',
        Length: '99',
        Presence: 'O',
        Comments: '',
      );
      controller.onExtractTap(emvFileds('26', '14', nested, spec));

      final network =
          controller.fieldDetails.firstWhere((field) => field.tag == '01');
      expect(network.specification.Name, 'Payment network specific');
    });

    test('scan extract of tag 80 keeps the unreserved template', () {
      Get.testMode = true;
      Get.reset();
      Get.put<AdService>(AdService());
      final controller = ScanController();
      addTearDown(() {
        controller.onClose();
        Get.reset();
      });

      const spec = EMVSpec(
        Id: '80',
        Name: 'unreserved',
        Format: 'ANS',
        Length: '99',
        Presence: 'O',
        Comments: '',
      );
      controller.onExtractTap(emvFileds('80', '14', nested, spec));

      final network =
          controller.fieldDetails.firstWhere((field) => field.tag == '01');
      expect(network.specification.Name, 'Context Specific Data');
    });
  });
}
