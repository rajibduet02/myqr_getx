import 'package:get/get.dart';

import '../../../core/services/ad_service.dart';
import '../../../core/services/firebase_service.dart';

class HomeController extends GetxController {
  final FirebaseService firebaseService = Get.find<FirebaseService>();
  final AdService adService = Get.find<AdService>();

  @override
  void onInit() {
    super.onInit();
    // Request notification permission from a user-facing screen context.
    // Denied / permanently denied states are handled inside FirebaseService.
    firebaseService.requestNotificationPermissionIfNeeded();
  }
}
