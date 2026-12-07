import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart' as app;

class EmvcoGeneratorController extends GetxController {
  final disableValidationObs = false.obs;

  @override
  void onInit() {
    super.onInit();
    // Production builds always enforce validation.
    if (kReleaseMode) {
      app.disableValidation = false;
      disableValidationObs.value = false;
    } else {
      disableValidationObs.value = app.disableValidation;
    }
  }

  void toggleValidation(bool? value) {
    if (kReleaseMode || value == null) {
      return;
    }
    disableValidationObs.value = value;
    app.disableValidation = value;
  }
}
