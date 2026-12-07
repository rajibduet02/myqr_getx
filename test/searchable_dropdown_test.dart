import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:myqr_getx/core/services/ad_service.dart';
import 'package:myqr_getx/features/client_qr/controller/client_qr_controller.dart';
import 'package:myqr_getx/features/client_qr/view/client_qr_view.dart';
import 'package:myqr_getx/features/emvco_generator/view/generate_keys_bottom_sheet.dart';
import 'package:myqr_getx/features/merchant_qr/controller/merchant_qr_controller.dart';
import 'package:myqr_getx/features/merchant_qr/view/merchant_qr_merchant_channel_bottom_sheet.dart';
import 'package:myqr_getx/features/merchant_qr/view/merchant_qr_view.dart';
import 'package:myqr_getx/features/merchant_qr/widgets/merchant_qr_tag26_institution_type_field.dart';
import 'package:myqr_getx/features/other_qr/controller/other_qr_controller.dart';
import 'package:myqr_getx/features/other_qr/view/other_qr_view.dart';
import 'package:myqr_getx/shared/models/emv_spec.dart';
import 'package:myqr_getx/shared/utils/search_query.dart';
import 'package:myqr_getx/shared/widgets/app_dropdown.dart';
import 'package:myqr_getx/shared/widgets/app_search_field.dart';

const _items = <String, String>{
  '02': 'RESERVED BY VISA',
  '04': 'RESERVED BY MASTERCARD',
  '26': 'RESERVED FOR ADDITIONAL PAYMENT NETWORK',
  '52': 'Merchant Category Code',
};

String _label(String id) => '$id-${_items[id]}';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const toastChannel = MethodChannel('PonnamKarthik/fluttertoast');

  setUp(() {
    Get.testMode = true;
    Get.reset();
    Get.put<AdService>(AdService(), permanent: true);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(toastChannel, (_) async => true);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(toastChannel, null);
    Get.reset();
  });

  Future<void> setPhoneSurface(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Finder dropdownByHint(String hint) => find.ancestor(
    of: find.text(hint),
    matching: find.byType(AppDropdown<String>),
  );

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  // The test font renders wider than real fonts, so existing fixed-width rows
  // (e.g. the 180px "Generate" button) overflow. Only those reports are ignored.
  void ignoreOverflowErrors() {
    final original = FlutterError.onError;
    FlutterError.onError = (details) {
      if (!details.exceptionAsString().contains('A RenderFlex overflowed')) {
        original?.call(details);
      }
    };
    addTearDown(() => FlutterError.onError = original);
  }

  List<String> visiblePopupTexts(WidgetTester tester) {
    final list = find.byType(ListView).last;
    return tester
        .widgetList<Text>(
          find.descendant(of: list, matching: find.byType(Text)),
        )
        .map((t) => t.data ?? '')
        .toList();
  }

  Finder searchInput() => find.descendant(
    of: find.byType(AppSearchField),
    matching: find.byType(TextField),
  );

  group('matchesSearchQuery', () {
    test('trims, ignores case and matches partially', () {
      expect(matchesSearchQuery('  visa ', ['RESERVED BY VISA']), isTrue);
      expect(matchesSearchQuery('Visa', ['RESERVED BY VISA']), isTrue);
      expect(
        matchesSearchQuery('PAYMENT', ['Additional payment network']),
        isTrue,
      );
      expect(matchesSearchQuery('', ['anything']), isTrue);
      expect(matchesSearchQuery('   ', ['anything']), isTrue);
      expect(matchesSearchQuery('0060', ['0060 - BRAC Bank PLC']), isTrue);
      expect(matchesSearchQuery('xyz', ['RESERVED BY VISA']), isFalse);
    });
  });

  group('AppDropdown search', () {
    Future<List<String?>> pumpDropdown(
      WidgetTester tester, {
      String? value,
      bool searchable = true,
      int count = 1,
    }) async {
      await setPhoneSurface(tester);
      final selected = <String?>[];
      final values = List<String?>.filled(count, value);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => Column(
                children: [
                  for (var i = 0; i < count; i++)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: AppDropdown<String>(
                        key: ValueKey('dropdown_$i'),
                        value: values[i],
                        hint: Text('Select merchant field $i'),
                        searchHint: 'Search merchant field...',
                        searchText: searchable ? _label : null,
                        items: [
                          for (final id in _items.keys)
                            DropdownMenuItem<String>(
                              value: id,
                              child: Text(_label(id)),
                            ),
                        ],
                        onChanged: (v) {
                          selected.add(v);
                          setState(() => values[i] = v);
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      return selected;
    }

    Future<void> openDropdown(WidgetTester tester, [int index = 0]) async {
      await tester.tap(find.byKey(ValueKey('dropdown_$index')));
      await tester.pumpAndSettle();
    }

    String? closedValue(WidgetTester tester) => tester
        .widget<DropdownButton<String>>(
          find.byType(DropdownButton<String>).first,
        )
        .value;

    Future<void> search(WidgetTester tester, String query) async {
      await tester.enterText(searchInput(), query);
      await tester.pumpAndSettle();
    }

    testWidgets(
      'closed field renders the same as before (hint, then selected item)',
      (tester) async {
        await pumpDropdown(tester);
        expect(find.text('Select merchant field 0'), findsOneWidget);
        expect(find.byType(DropdownButton<String>), findsOneWidget);
        expect(find.byType(AppSearchField), findsNothing);
      },
    );

    testWidgets(
      'opening shows the search field and all items in original order',
      (tester) async {
        await pumpDropdown(tester);
        await openDropdown(tester);

        expect(find.byType(AppSearchField), findsOneWidget);
        expect(find.text('Search merchant field...'), findsOneWidget);
        expect(visiblePopupTexts(tester), _items.keys.map(_label).toList());
      },
    );

    testWidgets('filters by code, partial name and case-insensitively', (
      tester,
    ) async {
      await pumpDropdown(tester);
      await openDropdown(tester);

      await search(tester, '26');
      expect(visiblePopupTexts(tester), [_label('26')]);

      await search(tester, 'payment');
      expect(visiblePopupTexts(tester), [_label('26')]);

      for (final query in ['VISA', 'visa', 'Visa', '  visa  ']) {
        await search(tester, query);
        expect(visiblePopupTexts(tester), [_label('02')], reason: query);
      }

      await search(tester, 'RESERVED');
      expect(visiblePopupTexts(tester), [
        _label('02'),
        _label('04'),
        _label('26'),
      ]);

      await search(tester, 'Merchant Category Code');
      expect(visiblePopupTexts(tester), [_label('52')]);

      await search(tester, '02');
      expect(visiblePopupTexts(tester), [_label('02')]);
    });

    testWidgets('clearing the query restores every item', (tester) async {
      await pumpDropdown(tester);
      await openDropdown(tester);
      await search(tester, 'visa');
      await search(tester, '');
      expect(visiblePopupTexts(tester), _items.keys.map(_label).toList());
    });

    testWidgets('shows the empty state when nothing matches', (tester) async {
      await pumpDropdown(tester);
      await openDropdown(tester);
      await search(tester, 'no such tag');

      expect(find.text(AppSearchNoResults.message), findsOneWidget);
      expect(find.byType(AppSearchField), findsOneWidget);

      await search(tester, 'visa');
      expect(find.text(AppSearchNoResults.message), findsNothing);
      expect(visiblePopupTexts(tester), [_label('02')]);
    });

    testWidgets('selecting a filtered item passes the original value', (
      tester,
    ) async {
      final selected = await pumpDropdown(tester);
      await openDropdown(tester);
      await search(tester, 'payment');
      await tester.tap(find.text(_label('26')).last);
      await tester.pumpAndSettle();

      expect(selected, ['26']);
      expect(find.byType(AppSearchField), findsNothing);
      expect(closedValue(tester), '26');
    });

    testWidgets(
      'dismissing keeps the selection and reopening clears the query',
      (tester) async {
        final selected = await pumpDropdown(tester, value: '04');
        await openDropdown(tester);
        await search(tester, 'visa');

        await tester.tapAt(const Offset(5, 2000));
        await tester.pumpAndSettle();
        expect(find.byType(AppSearchField), findsNothing);
        expect(selected, isEmpty);
        expect(closedValue(tester), '04');

        await openDropdown(tester);
        final field = tester.widget<TextField>(searchInput());
        expect(field.controller!.text, isEmpty);
        expect(visiblePopupTexts(tester), _items.keys.map(_label).toList());
      },
    );

    testWidgets('search state is isolated between dropdowns', (tester) async {
      await pumpDropdown(tester, count: 2);
      await openDropdown(tester, 0);
      await search(tester, 'visa');
      await tester.tapAt(const Offset(5, 2000));
      await tester.pumpAndSettle();

      await openDropdown(tester, 1);
      expect(tester.widget<TextField>(searchInput()).controller!.text, isEmpty);
      expect(visiblePopupTexts(tester).length, _items.length);
    });

    testWidgets('without searchText the standard dropdown menu is used', (
      tester,
    ) async {
      final selected = await pumpDropdown(tester, searchable: false);
      await openDropdown(tester);
      expect(find.byType(AppSearchField), findsNothing);

      await tester.tap(find.text(_label('52')).last);
      await tester.pumpAndSettle();
      expect(selected, ['52']);
    });

    testWidgets('fits on a small phone screen with the keyboard open', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(12),
              child: AppDropdown<String>(
                key: const ValueKey('dropdown_0'),
                value: null,
                searchText: _label,
                items: [
                  for (final id in _items.keys)
                    DropdownMenuItem<String>(
                      value: id,
                      child: Text(_label(id)),
                    ),
                ],
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      );
      await openDropdown(tester);
      await search(tester, 'r');
      expect(tester.takeException(), isNull);
      expect(find.byType(AppSearchField), findsOneWidget);
    });
  });

  group('Merchant QR dropdowns', () {
    Future<MerchantQrController> pumpMerchant(WidgetTester tester) async {
      ignoreOverflowErrors();
      await setPhoneSurface(tester);
      await tester.pumpWidget(
        const GetMaterialApp(home: Scaffold(body: MerchantQrView())),
      );
      await tester.pumpAndSettle();
      return Get.find<MerchantQrController>();
    }

    String specLabel(EMVSpec spec) => '${spec.Id.padLeft(2, '0')}-${spec.Name}';

    testWidgets('02-51 search selects a tag and adds its field', (
      tester,
    ) async {
      final c = await pumpMerchant(tester);
      final spec = c.specList.SpecList.firstWhere((s) => s.Id == '52');
      final target = c.specList.SpecList
          .getRange(2, 52)
          .firstWhere((s) => s.Name.toUpperCase().contains('MASTER'));

      expect(c.selectedMerchant.value, isNull);
      await tester.tap(dropdownByHint('Select merchant field'));
      await tester.pumpAndSettle();
      expect(find.text('Search merchant field...'), findsOneWidget);

      await tester.enterText(searchInput(), 'master');
      await tester.pumpAndSettle();
      final texts = visiblePopupTexts(tester);
      expect(texts, isNotEmpty);
      expect(texts.every((t) => t.toLowerCase().contains('master')), isTrue);
      expect(texts, isNot(contains(specLabel(spec))));

      await tester.tap(find.text(specLabel(target)).last);
      await tester.pumpAndSettle();

      expect(c.selectedMerchant.value, target.Id);
      expect(c.merchantInformation.any((w) => w.key == Key(target.Id)), isTrue);
    });

    testWidgets('02-51 search by code keeps duplicate-tag prevention', (
      tester,
    ) async {
      final c = await pumpMerchant(tester);

      for (var attempt = 0; attempt < 2; attempt++) {
        await tester.tap(find.byType(AppDropdown<String>).first);
        await tester.pumpAndSettle();
        await tester.enterText(searchInput(), '26');
        await tester.pumpAndSettle();
        final spec26 = c.specList.SpecList.firstWhere((s) => s.Id == '26');
        await tester.tap(find.text(specLabel(spec26)).last);
        await tester.pumpAndSettle();
      }

      expect(c.selectedMerchant.value, '26');
      expect(
        c.merchantInformation.where((w) => w.key == const Key('26')).length,
        1,
      );
    });

    testWidgets('80-99 search selects an unreserved template', (tester) async {
      final c = await pumpMerchant(tester);
      final unreserved = c.specList.SpecList
          .getRange(80, 99)
          .where((e) => !e.Name.contains('EMVCO'))
          .toList();
      final target = unreserved.last;

      await tapVisible(tester, dropdownByHint('Select unreserved template'));
      expect(find.text('Search unreserved template...'), findsOneWidget);
      await tester.enterText(searchInput(), target.Id);
      await tester.pumpAndSettle();
      await tester.tap(find.text(specLabel(target)).last);
      await tester.pumpAndSettle();

      expect(c.selectedUnreserved.value, target.Id);
      expect(c.unreserved.any((w) => w.key == Key(target.Id)), isTrue);
    });
  });

  group('Client QR dropdowns', () {
    testWidgets(
      '02-51 and 80-99 search select tags through existing callbacks',
      (tester) async {
        ignoreOverflowErrors();
        await setPhoneSurface(tester);
        await tester.pumpWidget(
          const GetMaterialApp(home: Scaffold(body: ClientQrView())),
        );
        await tester.pumpAndSettle();
        final c = Get.find<ClientQrController>();
        String label(EMVSpec s) => '${s.Id.padLeft(2, '0')}-${s.Name}';

        final field = c.specList.SpecList
            .getRange(2, 52)
            .firstWhere((s) => s.Name.toUpperCase().contains('VISA'));
        await tester.tap(dropdownByHint('Select merchant field'));
        await tester.pumpAndSettle();
        await tester.enterText(searchInput(), 'VISA');
        await tester.pumpAndSettle();
        await tester.tap(find.text(label(field)).last);
        await tester.pumpAndSettle();
        expect(c.selectedClientField.value, field.Id);
        expect(c.clientInformation.any((w) => w.key == Key(field.Id)), isTrue);

        final template = c.specList.SpecList
            .getRange(80, 99)
            .where((e) => !e.Name.contains('EMVCO'))
            .where((e) => e.Id != '80' && e.Id != '81')
            .last;
        await tapVisible(tester, dropdownByHint('Select unreserved template'));
        await tester.enterText(searchInput(), template.Id);
        await tester.pumpAndSettle();
        await tester.tap(find.text(label(template)).last);
        await tester.pumpAndSettle();
        expect(c.selectedUnreserved.value, template.Id);
      },
    );
  });

  group('Other QR type dropdown', () {
    testWidgets('search selects the original QR type and shows its fields', (
      tester,
    ) async {
      ignoreOverflowErrors();
      await setPhoneSurface(tester);
      await tester.pumpWidget(const GetMaterialApp(home: OtherQrView()));
      await tester.pumpAndSettle();
      final c = Get.find<OtherQrController>();
      expect(c.selectedQrType.value, isNull);

      await tester.tap(dropdownByHint('Choose QR type'));
      await tester.pumpAndSettle();
      expect(find.text('Search QR type...'), findsOneWidget);
      final initial = visiblePopupTexts(tester);
      expect(initial, isNotEmpty);
      expect(initial, c.qrTypes.take(initial.length).toList());

      await tester.enterText(searchInput(), 'url');
      await tester.pumpAndSettle();
      expect(visiblePopupTexts(tester), ['URL']);

      await tester.enterText(searchInput(), 'email');
      await tester.pumpAndSettle();
      expect(visiblePopupTexts(tester), ['EMAIL ADDRESS', 'EMAIL']);

      await tester.enterText(searchInput(), 'sms');
      await tester.pumpAndSettle();
      expect(visiblePopupTexts(tester), ['SMS']);

      await tester.tap(find.text('SMS').last);
      await tester.pumpAndSettle();
      expect(c.selectedQrType.value, 'SMS');
      expect(find.text('SMS Message'), findsOneWidget);
    });
  });

  group('Merchant Channel option pickers', () {
    Future<MerchantQrController> openChannelSheet(WidgetTester tester) async {
      await setPhoneSurface(tester);
      final c = Get.put(MerchantQrController());
      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    showMerchantQrMerchantChannelBottomSheet(context, c),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return c;
    }

    Finder pickerSearch(String hint) => find.widgetWithText(TextField, hint);

    testWidgets('media picker searches by label and code and selects', (
      tester,
    ) async {
      final c = await openChannelSheet(tester);

      await tester.tap(find.text('Select media'));
      await tester.pumpAndSettle();
      expect(find.text('Select Media'), findsOneWidget);
      expect(pickerSearch('Search media...'), findsOneWidget);
      expect(find.text('Print-Merchant sticker'), findsOneWidget);
      expect(find.text('Screen/Electronic-Other'), findsOneWidget);

      await tester.enterText(pickerSearch('Search media...'), 'WEBSITE');
      await tester.pumpAndSettle();
      expect(find.text('Screen/Electronic-Website'), findsOneWidget);
      expect(find.text('Print-Merchant sticker'), findsNothing);

      await tester.enterText(pickerSearch('Search media...'), '6');
      await tester.pumpAndSettle();
      expect(find.text('Screen/Electronic-App'), findsOneWidget);
      expect(find.text('Screen/Electronic-Website'), findsNothing);

      await tester.enterText(pickerSearch('Search media...'), 'nothing here');
      await tester.pumpAndSettle();
      expect(find.text(AppSearchNoResults.message), findsOneWidget);

      await tester.enterText(pickerSearch('Search media...'), '');
      await tester.pumpAndSettle();
      expect(find.text('Print-Merchant sticker'), findsOneWidget);

      await tester.enterText(pickerSearch('Search media...'), 'app');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Screen/Electronic-App'));
      await tester.pumpAndSettle();

      expect(find.text('Select Media'), findsNothing);
      expect(c.merchantChannelState.mediaCode, '6');
      expect(find.text('Screen/Electronic-App'), findsOneWidget);

      await tester.tap(find.text('Screen/Electronic-App'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(pickerSearch('Search media...'))
            .controller!
            .text,
        isEmpty,
      );
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    });

    testWidgets('location and presence pickers have independent search', (
      tester,
    ) async {
      final c = await openChannelSheet(tester);

      await tester.tap(find.text('Select transaction location'));
      await tester.pumpAndSettle();
      await tester.enterText(
        pickerSearch('Search transaction location...'),
        'remote',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remote Commerce'));
      await tester.pumpAndSettle();
      expect(c.merchantChannelState.transactionLocationCode, '2');

      await tester.tap(find.text('Select merchant presence'));
      await tester.pumpAndSettle();
      final presenceSearch = pickerSearch('Search merchant presence...');
      expect(
        tester.widget<TextField>(presenceSearch).controller!.text,
        isEmpty,
      );
      await tester.enterText(presenceSearch, 'semi');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Semi-attended (Self-checkout)'));
      await tester.pumpAndSettle();
      expect(c.merchantChannelState.merchantPresenceCode, '2');
    });
  });

  group('Existing searchable pickers still work', () {
    testWidgets('Merchant Tag 26 institution type picker', (tester) async {
      await setPhoneSurface(tester);
      String? selected;
      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) =>
                  MerchantQrTag26InstitutionTypeField(
                    selectedCode: selected,
                    onSelected: (code) => setState(() => selected = code),
                  ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Select institution type'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Search institution type'),
        'bank',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Banks'));
      await tester.pumpAndSettle();
      expect(selected, '00');
    });

    testWidgets('Generate Keys institution ID picker searches and selects', (
      tester,
    ) async {
      await setPhoneSurface(tester);
      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showGenerateKeysBottomSheet(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Select institution'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Search institution...'),
        '0060',
      );
      await tester.pumpAndSettle();
      expect(find.text('BRAC Bank PLC'), findsOneWidget);
      expect(find.text('Dhaka Bank PLC'), findsNothing);
      await tester.tap(find.text('BRAC Bank PLC'));
      await tester.pumpAndSettle();
      expect(find.text('0060'), findsOneWidget);
      expect(find.text('Private Key'), findsOneWidget);
    });
  });
}
