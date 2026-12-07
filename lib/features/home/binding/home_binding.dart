import 'dart:async';

import 'package:get/get.dart';

import '../../../core/database/app_database.dart';
import '../../../core/services/ad_service.dart';
import '../../../core/services/consent_service.dart';
import '../../../core/services/firebase_service.dart';
import '../../../shared/repositories/institution_repository.dart';
import '../../institution_management/controller/institution_controller.dart';
import '../../scan/binding/scan_binding.dart';
import '../controller/home_controller.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HomeController>(() => HomeController());
    ScanBinding().dependencies();
  }
}

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<AdService>()) {
      final adService = AdService();
      Get.put<AdService>(adService, permanent: true);
      final allowAds = Get.isRegistered<ConsentService>() &&
          Get.find<ConsentService>().adsRequestAllowed;
      if (allowAds) {
        unawaited(adService.enableAds());
      }
    }
    if (!Get.isRegistered<FirebaseService>()) {
      Get.putAsync<FirebaseService>(() => FirebaseService().init());
    }
    if (!Get.isRegistered<AppDatabase>()) {
      Get.put<AppDatabase>(AppDatabase(), permanent: true);
    }
    if (!Get.isRegistered<InstitutionRepository>()) {
      Get.put<InstitutionRepository>(
        InstitutionRepository(Get.find<AppDatabase>()),
        permanent: true,
      );
    }
    if (!Get.isRegistered<InstitutionController>()) {
      Get.put<InstitutionController>(
        InstitutionController(Get.find<InstitutionRepository>()),
        permanent: true,
      );
    }
  }
}
