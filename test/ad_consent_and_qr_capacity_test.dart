import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:myqr_getx/core/services/ad_service.dart';
import 'package:qr_flutter/qr_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AdService buildService({
    required List<BannerAd> created,
    required List<BannerAd> disposed,
    required List<int> initializations,
  }) {
    return AdService(
      isMobilePlatform: () => true,
      initializeMobileAds: () async {
        initializations.add(1);
      },
      createBanner: (onFailedToLoad) {
        final banner = BannerAd(
          size: AdSize.banner,
          adUnitId: AdHelper.androidBannerAdUnitId,
          request: const AdRequest(),
          listener: BannerAdListener(
            onAdFailedToLoad: (ad, error) => onFailedToLoad(),
          ),
        );
        created.add(banner);
        return banner;
      },
      loadBanner: (_) {},
      disposeBanner: (banner) async {
        disposed.add(banner);
      },
    );
  }

  testWidgets('consent grant loads one banner and withdrawal disposes it', (
    tester,
  ) async {
    final created = <BannerAd>[];
    final disposed = <BannerAd>[];
    final initializations = <int>[];
    final ads = buildService(
      created: created,
      disposed: disposed,
      initializations: initializations,
    );

    expect(await ads.ensureVisibleSlot(AdPlacement.scanTab), isNull);

    await ads.applyConsent(true);
    final first = await ads.ensureVisibleSlot(AdPlacement.scanTab);
    final again = await ads.ensureVisibleSlot(AdPlacement.scanTab);

    expect(ads.adsAllowed, isTrue);
    expect(first, isNotNull);
    expect(again, same(first));
    expect(created, hasLength(1));
    expect(initializations, hasLength(1));

    await ads.enableAds();
    expect(initializations, hasLength(1));
    expect(created, hasLength(1));

    await ads.applyConsent(false);
    await tester.pump();

    expect(ads.adsAllowed, isFalse);
    expect(ads.slotFor(AdPlacement.scanTab), isNull);
    expect(await ads.ensureVisibleSlot(AdPlacement.qrImage), isNull);
    expect(disposed, hasLength(1));
    expect(disposed.single, same(created.single));

    await ads.applyConsent(true);
    final reloaded = await ads.ensureVisibleSlot(AdPlacement.merchantQr);
    expect(ads.adsAllowed, isTrue);
    expect(reloaded, isNotNull);
    expect(created, hasLength(2));
    expect(initializations, hasLength(1));
  });

  test('Android banner units are centralized and split by build mode', () {
    expect(
      AdHelper.androidAppId,
      'ca-app-pub-2721376803333772~3842762762',
    );
    expect(AdHelper.androidAppId.contains('~'), isTrue);
    expect(
      AdHelper.androidBannerAdUnitId,
      'ca-app-pub-2721376803333772/3794661304',
    );
    expect(
      AdHelper.androidTestBannerAdUnitId,
      'ca-app-pub-3940256099942544/9214589741',
    );
    expect(kReleaseMode, isFalse);
  });

  test('payment payloads still encode at error correction H', () {
    const merchantPayload =
        '00020101021226580014A000000615000101065641230212MBBQR0000001520459995303458540510.005802MY5910ATTO MERCH6006DHAKA6304ABCD';
    final clientPayload = StringBuffer('000201010212')
      ..write('59')
      ..write('10')
      ..write('CLIENTNAME')
      ..write('6304ABCD');
    for (final payload in [merchantPayload, clientPayload.toString()]) {
      final code = QrCode.fromData(
        data: payload,
        errorCorrectLevel: QrErrorCorrectLevel.H,
      );
      expect(code.moduleCount, greaterThan(0));
    }
  });
}
