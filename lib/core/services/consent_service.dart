import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_service.dart';

/// Google UMP consent. Ads must not be requested before [initialize] finishes.
class ConsentService {
  Future<void>? _initializeFuture;
  bool _adsRequestAllowed = false;
  bool _privacyOptionsRequired = false;

  bool get adsRequestAllowed => _adsRequestAllowed;

  bool get privacyOptionsRequired => _privacyOptionsRequired;

  bool get _platformSupported {
    if (kIsWeb) {
      return false;
    }
    try {
      return Platform.isAndroid || Platform.isIOS;
    } catch (_) {
      return false;
    }
  }

  /// Idempotent. Completes even when consent APIs, network, or the form fail.
  Future<void> initialize() {
    return _initializeFuture ??= _initialize();
  }

  Future<bool> canRequestAds() async {
    await initialize();
    if (!_platformSupported) {
      return false;
    }
    try {
      _adsRequestAllowed = await ConsentInformation.instance.canRequestAds();
    } catch (_) {
      // Keep the last known value. A platform failure must not crash startup.
    }
    return _adsRequestAllowed;
  }

  Future<void> showPrivacyOptionsForm() async {
    if (!_platformSupported || !_privacyOptionsRequired) {
      return;
    }
    try {
      await ConsentForm.showPrivacyOptionsForm((_) {});
    } catch (_) {
      // The UMP form owns its own errors. The app stays usable.
    }
    await _refreshPermissions();
    await _syncAdConsent();
  }

  Future<void> _syncAdConsent() async {
    if (!Get.isRegistered<AdService>()) {
      return;
    }
    await Get.find<AdService>().applyConsent(_adsRequestAllowed);
  }

  Future<void> _initialize() async {
    if (!_platformSupported) {
      return;
    }

    try {
      await _requestConsentInfoUpdate().timeout(const Duration(seconds: 10));
    } catch (_) {
      // Offline or unavailable consent info must not block the app.
    }

    try {
      await ConsentForm.loadAndShowConsentFormIfRequired((_) {}).timeout(
        const Duration(seconds: 45),
      );
    } catch (_) {
      // Form unavailable, dismissed with an error, or timed out.
    }

    await _refreshPermissions();
  }

  Future<void> _requestConsentInfoUpdate() {
    final completer = Completer<void>();
    try {
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () {
          if (!completer.isCompleted) {
            completer.complete();
          }
        },
        (_) {
          if (!completer.isCompleted) {
            completer.complete();
          }
        },
      );
    } catch (_) {
      if (!completer.isCompleted) {
        completer.complete();
      }
    }
    return completer.future;
  }

  Future<void> _refreshPermissions() async {
    if (!_platformSupported) {
      return;
    }
    try {
      _adsRequestAllowed = await ConsentInformation.instance.canRequestAds();
    } catch (_) {
      _adsRequestAllowed = false;
    }
    try {
      final status =
          await ConsentInformation.instance.getPrivacyOptionsRequirementStatus();
      _privacyOptionsRequired =
          status == PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      _privacyOptionsRequired = false;
    }
  }
}
