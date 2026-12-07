import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:myqr_getx/core/routes/app_routes.dart';
import 'package:myqr_getx/core/services/ad_service.dart';
import 'package:myqr_getx/features/emvco_generator/view/emvco_generator_view.dart';
import 'package:myqr_getx/features/institution_management/controller/institution_controller.dart';
import 'package:myqr_getx/features/institution_management/view/add_institution_bottom_sheet.dart';
import 'package:myqr_getx/features/merchant_qr/controller/merchant_qr_controller.dart';
import 'package:myqr_getx/features/merchant_qr/models/merchant_qr_tag26_payment_network_state.dart';
import 'package:myqr_getx/features/merchant_qr/widgets/merchant_qr_tag26_institution_id_field.dart';
import 'package:myqr_getx/shared/models/recipient_institution_ids.dart';
import 'package:myqr_getx/shared/repositories/institution_repository.dart';

class FakeInstitutionRepository implements InstitutionRepository {
  FakeInstitutionRepository({this.failWrites = false, this.failReads = false})
      : _rows = {
          for (final item in RecipientInstitutionIds.all) item.code: item.name,
        };

  final Map<String, String> _rows;
  final bool failWrites;
  final bool failReads;
  Completer<void>? writeGate;
  int addCalls = 0;
  int readCalls = 0;

  @override
  Future<List<RecipientInstitutionId>> getAllInstitutions() async {
    readCalls++;
    if (failReads) throw const InstitutionStorageException('read failed');
    final codes = _rows.keys.toList()..sort();
    return [
      for (final code in codes) RecipientInstitutionId(code: code, name: _rows[code]!),
    ];
  }

  @override
  Future<RecipientInstitutionId?> findByCode(String code) async {
    final name = _rows[code];
    return name == null ? null : RecipientInstitutionId(code: code, name: name);
  }

  @override
  Future<bool> institutionExists(String code) async => _rows.containsKey(code);

  @override
  Future<void> addInstitution({required String code, required String name}) async {
    addCalls++;
    final gate = writeGate;
    if (gate != null) await gate.future;
    if (failWrites) throw const InstitutionStorageException('write failed');
    if (!InstitutionRepository.isValidCode(code)) {
      throw const InvalidInstitutionCodeException();
    }
    if (name.trim().isEmpty) throw const InvalidInstitutionNameException();
    if (_rows.containsKey(code)) throw DuplicateInstitutionCodeException(code);
    _rows[code] = name.trim();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final toasts = <String>[];
  const toastChannel = MethodChannel('PonnamKarthik/fluttertoast');

  late FakeInstitutionRepository repository;

  InstitutionController registerController(FakeInstitutionRepository repo) {
    repository = repo;
    return Get.put<InstitutionController>(
      InstitutionController(repo),
      permanent: true,
    );
  }

  setUp(() {
    Get.testMode = true;
    Get.reset();
    Get.put<AdService>(AdService(), permanent: true);
    toasts.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(toastChannel, (call) async {
      if (call.method == 'showToast') {
        toasts.add((call.arguments as Map)['msg'] as String);
      }
      return true;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(toastChannel, null);
    Get.reset();
  });

  Future<void> setLargeSurface(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1080, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  // The test font renders wider than real fonts, so two existing fixed-width
  // rows (Merchant "Generate" button, debug "Disable Validation" item)
  // overflow. Only those layout overflow reports are ignored.
  void ignoreOverflowErrors() {
    final original = FlutterError.onError;
    FlutterError.onError = (details) {
      final isOverflow = details.exceptionAsString().contains('A RenderFlex overflowed');
      if (!isOverflow) original?.call(details);
    };
    addTearDown(() => FlutterError.onError = original);
  }

  Future<void> pumpGenerator(WidgetTester tester) async {
    ignoreOverflowErrors();
    await setLargeSurface(tester);
    await tester.pumpWidget(const GetMaterialApp(home: EmvcoGeneratorView()));
    await tester.pumpAndSettle();
  }

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
  }

  Future<void> openAddInstitutionSheet(WidgetTester tester) async {
    await openMenu(tester);
    await tester.tap(find.text('Add Institution'));
    await tester.pumpAndSettle();
  }

  Future<void> fillAndSave(WidgetTester tester, String code, String name) async {
    await tester.enterText(find.byKey(AddInstitutionBottomSheet.codeFieldKey), code);
    await tester.enterText(find.byKey(AddInstitutionBottomSheet.nameFieldKey), name);
    await tester.tap(find.byKey(AddInstitutionBottomSheet.saveButtonKey));
    await tester.pumpAndSettle();
  }

  String codeFieldText(WidgetTester tester) => tester
      .widget<TextField>(find.byKey(AddInstitutionBottomSheet.codeFieldKey))
      .controller!
      .text;

  String nameFieldText(WidgetTester tester) => tester
      .widget<TextField>(find.byKey(AddInstitutionBottomSheet.nameFieldKey))
      .controller!
      .text;

  group('EMVCo Generator menu', () {
    testWidgets('shows Add Institution directly below Generate CRC', (tester) async {
      registerController(FakeInstitutionRepository());
      await pumpGenerator(tester);
      await openMenu(tester);

      final keys = tester.getTopLeft(find.text('Generate Keys')).dy;
      final crc = tester.getTopLeft(find.text('Generate CRC')).dy;
      final add = tester.getTopLeft(find.text('Add Institution')).dy;
      expect(keys, lessThan(crc));
      expect(crc, lessThan(add));

      final items = tester
          .widgetList<PopupMenuItem<String>>(find.byWidgetPredicate((w) => w is PopupMenuItem<String>))
          .where((item) => item.value != null)
          .map((item) => item.value)
          .toList();
      expect(items, ['generate_keys', 'generate_crc', 'add_institution']);
    });

    testWidgets('Generate Keys still opens its sheet', (tester) async {
      registerController(FakeInstitutionRepository());
      await pumpGenerator(tester);
      await openMenu(tester);
      await tester.tap(find.text('Generate Keys'));
      await tester.pumpAndSettle();

      expect(find.text('Select the recipient institution details'), findsOneWidget);
      expect(find.text('Private Key'), findsOneWidget);
    });

    testWidgets('Generate CRC still navigates to its route', (tester) async {
      registerController(FakeInstitutionRepository());
      ignoreOverflowErrors();
      await setLargeSurface(tester);
      await tester.pumpWidget(
        GetMaterialApp(
          home: const EmvcoGeneratorView(),
          getPages: [
            GetPage(
              name: AppRoutes.generateCrc,
              page: () => const Scaffold(body: Text('CRC ROUTE')),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await openMenu(tester);
      await tester.tap(find.text('Generate CRC'));
      await tester.pumpAndSettle();

      expect(Get.currentRoute, AppRoutes.generateCrc);
      expect(find.text('CRC ROUTE'), findsOneWidget);
    });

    testWidgets('Add Institution opens the sheet with the expected fields', (tester) async {
      registerController(FakeInstitutionRepository());
      await pumpGenerator(tester);
      await openAddInstitutionSheet(tester);

      expect(find.text('Add Institution'), findsOneWidget);
      expect(find.text('Institution Code'), findsOneWidget);
      expect(find.text('Institution Name'), findsOneWidget);
      expect(find.text('Enter institution code'), findsOneWidget);
      expect(find.text('Enter institution name'), findsOneWidget);
      expect(find.text('Save Institution'), findsOneWidget);

      final codeField =
          tester.widget<TextField>(find.byKey(AddInstitutionBottomSheet.codeFieldKey));
      expect(codeField.keyboardType, TextInputType.number);
      expect(codeField.maxLength, 4);
    });
  });

  group('Add Institution sheet', () {
    testWidgets('validates the required fields in order', (tester) async {
      registerController(FakeInstitutionRepository());
      await pumpGenerator(tester);
      await openAddInstitutionSheet(tester);

      await fillAndSave(tester, '', 'Bank');
      expect(toasts.last, InstitutionMessages.emptyCode);

      await fillAndSave(tester, '12', 'Bank');
      expect(toasts.last, InstitutionMessages.invalidCode);

      await fillAndSave(tester, '1234', '   ');
      expect(toasts.last, InstitutionMessages.emptyName);

      expect(repository.addCalls, 0);
      expect(find.text('Save Institution'), findsOneWidget);
    });

    testWidgets('code field accepts digits only and at most 4 characters', (tester) async {
      registerController(FakeInstitutionRepository());
      await pumpGenerator(tester);
      await openAddInstitutionSheet(tester);

      await tester.enterText(find.byKey(AddInstitutionBottomSheet.codeFieldKey), '0a1b2-3 45');
      await tester.pump();
      expect(codeFieldText(tester), '0123');
    });

    testWidgets('saves, closes, shows success and refreshes the list', (tester) async {
      final controller = registerController(FakeInstitutionRepository());
      await pumpGenerator(tester);
      await openAddInstitutionSheet(tester);

      await fillAndSave(tester, '0123', '  New Bank PLC ');

      expect(toasts.last, InstitutionMessages.saved);
      expect(find.text('Save Institution'), findsNothing);
      expect(controller.findLoadedByCode('0123')?.name, 'New Bank PLC');
      expect(find.text('Merchant QR'), findsOneWidget);
    });

    testWidgets('duplicate code keeps the sheet open with entered values', (tester) async {
      registerController(FakeInstitutionRepository());
      await pumpGenerator(tester);
      await openAddInstitutionSheet(tester);

      await fillAndSave(tester, '0060', 'Another Bank');

      expect(toasts.last, InstitutionMessages.duplicateCode);
      expect(find.text('Save Institution'), findsOneWidget);
      expect(codeFieldText(tester), '0060');
      expect(nameFieldText(tester), 'Another Bank');
    });

    testWidgets('storage failure shows a generic message and keeps values', (tester) async {
      registerController(FakeInstitutionRepository(failWrites: true));
      await pumpGenerator(tester);
      await openAddInstitutionSheet(tester);

      await fillAndSave(tester, '4444', 'Failing Bank');

      expect(toasts.last, InstitutionMessages.saveFailed);
      expect(find.text('Save Institution'), findsOneWidget);
      expect(codeFieldText(tester), '4444');
      expect(nameFieldText(tester), 'Failing Bank');
    });

    testWidgets('prevents double submission while saving', (tester) async {
      registerController(FakeInstitutionRepository());
      repository.writeGate = Completer<void>();
      await pumpGenerator(tester);
      await openAddInstitutionSheet(tester);

      await tester.enterText(find.byKey(AddInstitutionBottomSheet.codeFieldKey), '2222');
      await tester.enterText(find.byKey(AddInstitutionBottomSheet.nameFieldKey), 'Slow Bank');
      await tester.tap(find.byKey(AddInstitutionBottomSheet.saveButtonKey));
      await tester.pump();
      await tester.tap(find.byKey(AddInstitutionBottomSheet.saveButtonKey), warnIfMissed: false);
      await tester.pump();

      expect(repository.addCalls, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      repository.writeGate!.complete();
      await tester.pumpAndSettle();
      expect(toasts.last, InstitutionMessages.saved);
      expect(repository.addCalls, 1);
    });

    testWidgets('does not reset Merchant QR form fields or switch tabs', (tester) async {
      registerController(FakeInstitutionRepository());
      await pumpGenerator(tester);

      final merchant = Get.find<MerchantQrController>();
      merchant.liControllers[59].text = 'MY SHOP';
      merchant.liControllers[60].text = 'DHAKA';

      await openAddInstitutionSheet(tester);
      await fillAndSave(tester, '3333', 'Form Safe Bank');

      expect(toasts.last, InstitutionMessages.saved);
      expect(identical(Get.find<MerchantQrController>(), merchant), isTrue);
      expect(merchant.liControllers[59].text, 'MY SHOP');
      expect(merchant.liControllers[60].text, 'DHAKA');
      expect(DefaultTabController.of(tester.element(find.byType(TabBarView))).index, 0);
    });
  });

  group('Merchant Tag 26 institution picker', () {
    Future<MerchantQrTag26PaymentNetworkState> pumpField(WidgetTester tester) async {
      await setLargeSurface(tester);
      final state = MerchantQrTag26PaymentNetworkState();
      addTearDown(state.dispose);
      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => MerchantQrTag26InstitutionIdField(
                selectedCode: state.selectedRecipientsInstitutionIdCode,
                onSelected: (code) => setState(() {
                  state.selectedRecipientsInstitutionIdCode = code;
                }),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return state;
    }

    testWidgets('lists a newly added institution and encodes its code', (tester) async {
      final controller = registerController(FakeInstitutionRepository());
      final state = await pumpField(tester);

      expect(await controller.addInstitution(code: '0123', name: 'Zeta Bank'), isNull);

      await tester.tap(find.text('Select institution'));
      await tester.pumpAndSettle();

      expect(find.text('Select Institution'), findsOneWidget);
      expect(find.text('Zeta Bank'), findsOneWidget);
      expect(find.text('BRAC Bank PLC'), findsOneWidget);

      await tester.tap(find.text('Zeta Bank'));
      await tester.pumpAndSettle();

      expect(find.text('Select Institution'), findsNothing);
      expect(state.recipientsInstitutionId.text, '0123');
      expect(find.text('Zeta Bank'), findsOneWidget);
      expect(find.text('0123'), findsOneWidget);

      state.recipientsInstitutionType.text = '01';
      state.recipientPan.text = '1234567890';
      expect(
        state.buildEncodedValue(),
        '0014bd.org.bb.npsb0102010204012303101234567890',
      );
    });

    testWidgets('refreshes from storage each time the picker opens', (tester) async {
      registerController(FakeInstitutionRepository());
      await pumpField(tester);
      final readsBefore = repository.readCalls;

      await tester.tap(find.text('Select institution'));
      await tester.pumpAndSettle();

      expect(repository.readCalls, greaterThan(readsBefore));
    });

    testWidgets('search filters by code and case-insensitive name', (tester) async {
      final controller = registerController(FakeInstitutionRepository());
      await pumpField(tester);
      await controller.addInstitution(code: '0999', name: 'Sample Microfinance');

      await tester.tap(find.text('Select institution'));
      await tester.pumpAndSettle();
      final search = find.widgetWithText(TextField, 'Search institution...');

      await tester.enterText(search, 'sample micro');
      await tester.pumpAndSettle();
      expect(find.text('Sample Microfinance'), findsOneWidget);
      expect(find.text('BRAC Bank PLC'), findsNothing);

      await tester.enterText(search, '0085');
      await tester.pumpAndSettle();
      expect(find.text('Dhaka Bank PLC'), findsOneWidget);
      expect(find.text('Sample Microfinance'), findsNothing);

      await tester.enterText(search, 'BRAC');
      await tester.pumpAndSettle();
      expect(find.text('BRAC Bank PLC'), findsOneWidget);
    });

    testWidgets('reopening resolves the stored name of a new institution', (tester) async {
      final controller = registerController(FakeInstitutionRepository());
      await controller.refreshInstitutions();
      await controller.addInstitution(code: '0456', name: 'Resolved Bank');

      final state = MerchantQrTag26PaymentNetworkState()
        ..selectedRecipientsInstitutionIdCode = '0456';
      addTearDown(state.dispose);
      await setLargeSurface(tester);
      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: MerchantQrTag26InstitutionIdField(
              selectedCode: state.selectedRecipientsInstitutionIdCode,
              onSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Resolved Bank'), findsOneWidget);
      expect(find.text('0456'), findsOneWidget);
    });

    testWidgets('falls back to the built-in list when storage is unavailable', (tester) async {
      registerController(FakeInstitutionRepository(failReads: true));
      await pumpField(tester);

      await tester.tap(find.text('Select institution'));
      await tester.pumpAndSettle();

      expect(find.text(InstitutionMessages.loadFailed), findsOneWidget);
      expect(find.text('BRAC Bank PLC'), findsOneWidget);
    });
  });
}
