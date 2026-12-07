import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

enum AdPlacement {
  scanTab,
  generateTab,
  merchantQr,
  otherQr,
  clientQrTab,
  qrImage,
}

class AdHelper {
  /// Android AdMob App ID previously configured for AttoQR.
  ///
  /// This is the last known valid App ID from this project (`~` separator).
  /// Confirm it in AdMob → AttoQR → App settings before a Play release.
  static const androidAppId = 'ca-app-pub-2721376803333772~3842762762';

  /// Production Android banner: AttoQR Banner Home.
  static const androidBannerAdUnitId =
      'ca-app-pub-2721376803333772/3794661304';

  /// Google Android test banner. Used in non-release Android builds.
  static const androidTestBannerAdUnitId =
      'ca-app-pub-3940256099942544/9214589741';

  /// Google iOS test banner. Used until an iOS production unit exists.
  static const _iosTestBannerAdUnitId =
      'ca-app-pub-3940256099942544/2934735716';

  static bool get isMobilePlatform {
    if (kIsWeb) {
      return false;
    }
    try {
      return Platform.isAndroid || Platform.isIOS;
    } catch (_) {
      return false;
    }
  }

  static String get bannerAdUnitId {
    if (Platform.isAndroid) {
      if (kReleaseMode) {
        return androidBannerAdUnitId;
      }
      return androidTestBannerAdUnitId;
    }
    if (Platform.isIOS) {
      return _iosTestBannerAdUnitId;
    }
    throw UnsupportedError('Unsupported platform');
  }
}

class AdBannerSlot extends ChangeNotifier {
  AdBannerSlot._(this.banner, {required this.disposeAd});

  final BannerAd banner;
  final Future<void> Function() disposeAd;
  bool _released = false;

  bool get isReleased => _released;

  void release() {
    if (_released) {
      return;
    }
    _released = true;
    notifyListeners();
    final disposeAd = this.disposeAd;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        disposeAd();
      })
      ..scheduleFrame();
  }
}

class AdService extends ChangeNotifier {
  AdService({
    bool Function()? isMobilePlatform,
    Future<void> Function()? initializeMobileAds,
    BannerAd Function(void Function() onFailedToLoad)? createBanner,
    void Function(BannerAd banner)? loadBanner,
    Future<void> Function(BannerAd banner)? disposeBanner,
  })  : _isMobilePlatform = isMobilePlatform ?? (() => AdHelper.isMobilePlatform),
        _initializeMobileAds = initializeMobileAds ??
            (() async {
              await MobileAds.instance.initialize();
            }),
        _createBanner = createBanner,
        _loadBanner = loadBanner,
        _disposeBanner = disposeBanner;

  final bool Function() _isMobilePlatform;
  final Future<void> Function() _initializeMobileAds;
  final BannerAd Function(void Function() onFailedToLoad)? _createBanner;
  final void Function(BannerAd banner)? _loadBanner;
  final Future<void> Function(BannerAd banner)? _disposeBanner;

  final Map<AdPlacement, AdBannerSlot> _slots = {};
  final Map<AdPlacement, Future<AdBannerSlot?>> _loading = {};

  bool _adsAllowed = false;
  bool _mobileAdsReady = false;
  Future<void>? _mobileAdsInit;
  bool _disposed = false;
  int _consentEpoch = 0;

  bool get adsAllowed => _adsAllowed;

  AdBannerSlot? slotFor(AdPlacement placement) {
    final slot = _slots[placement];
    if (slot == null || slot.isReleased) {
      return null;
    }
    return slot;
  }

  /// Initializes Mobile Ads once, then allows visible placements to load.
  Future<void> enableAds() async {
    if (_disposed) {
      return;
    }
    if (_adsAllowed && (_mobileAdsReady || !_isMobilePlatform())) {
      return;
    }
    if (_isMobilePlatform()) {
      await ensureMobileAdsInitialized();
    }
    if (_disposed) {
      return;
    }
    _adsAllowed = true;
    notifyListeners();
  }

  /// Drops every banner immediately and blocks new loads.
  Future<void> disableAds() async {
    if (_disposed) {
      return;
    }
    _consentEpoch++;
    _adsAllowed = false;
    final slots = Map<AdPlacement, AdBannerSlot>.of(_slots);
    _slots.clear();
    notifyListeners();
    for (final slot in slots.values) {
      slot.release();
    }
  }

  /// Applies the latest UMP result in the current session.
  Future<void> applyConsent(bool allowed) async {
    if (allowed) {
      try {
        await enableAds();
      } catch (_) {
        await disableAds();
      }
      return;
    }
    await disableAds();
  }

  Future<void> ensureMobileAdsInitialized() {
    if (_mobileAdsReady) {
      return Future<void>.value();
    }
    return _mobileAdsInit ??= _initializeMobileAdsOnce();
  }

  Future<void> _initializeMobileAdsOnce() async {
    try {
      await _initializeMobileAds();
      _mobileAdsReady = true;
    } catch (_) {
      _mobileAdsInit = null;
      rethrow;
    }
  }

  /// Loads one banner for [placement] when ads are allowed. Returns the
  /// existing instance when that placement is already loaded.
  Future<AdBannerSlot?> ensureVisibleSlot(AdPlacement placement) {
    if (!_adsAllowed || _disposed || !_isMobilePlatform()) {
      return Future<AdBannerSlot?>.value();
    }
    final existing = slotFor(placement);
    if (existing != null) {
      return Future<AdBannerSlot?>.value(existing);
    }
    return _loading[placement] ??= _loadPlacement(placement).whenComplete(() {
      _loading.remove(placement);
    });
  }

  Future<AdBannerSlot?> _loadPlacement(AdPlacement placement) async {
    final epoch = _consentEpoch;
    if (_isMobilePlatform()) {
      await ensureMobileAdsInitialized();
    }
    if (!_adsAllowed || _disposed || epoch != _consentEpoch) {
      return null;
    }
    final existing = slotFor(placement);
    if (existing != null) {
      return existing;
    }
    final slot = _createSlot();
    if (!_adsAllowed || _disposed || epoch != _consentEpoch) {
      slot.release();
      return null;
    }
    _slots[placement] = slot;
    notifyListeners();
    return slot;
  }

  void releasePlacement(AdPlacement placement) {
    final slot = _slots.remove(placement);
    if (slot == null || slot.isReleased) {
      return;
    }
    notifyListeners();
    slot.release();
  }

  AdBannerSlot _createSlot() {
    late final AdBannerSlot slot;
    final banner = (_createBanner ?? _productionBanner)(() => slot.release());
    (_loadBanner ?? _productionLoad)(banner);
    slot = AdBannerSlot._(
      banner,
      disposeAd: () => (_disposeBanner ?? _productionDispose)(banner),
    );
    return slot;
  }

  BannerAd _productionBanner(void Function() onFailedToLoad) {
    return BannerAd(
      adUnitId: AdHelper.bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdFailedToLoad: (ad, error) => onFailedToLoad(),
      ),
    );
  }

  void _productionLoad(BannerAd banner) {
    banner.load();
  }

  Future<void> _productionDispose(BannerAd banner) {
    return banner.dispose();
  }

  @override
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _adsAllowed = false;
    final slots = Map<AdPlacement, AdBannerSlot>.of(_slots);
    _slots.clear();
    for (final slot in slots.values) {
      slot.release();
    }
    super.dispose();
  }
}
