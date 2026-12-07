import 'package:get/get.dart';

import '../../../shared/models/recipient_institution_ids.dart';
import '../../../shared/repositories/institution_repository.dart';

class InstitutionMessages {
  InstitutionMessages._();

  static const emptyCode = 'Please enter institution code.';
  static const invalidCode = 'Institution code must contain exactly 4 digits.';
  static const duplicateCode = 'An institution with this code already exists.';
  static const emptyName = 'Please enter institution name.';
  static const saved = 'Institution added successfully.';
  static const saveFailed = 'Unable to save institution. Please try again.';
  static const loadFailed = 'Unable to load institutions. Please try again.';
}

/// App-wide institution list backed by SQLite.
class InstitutionController extends GetxController {
  InstitutionController(this._repository);

  final InstitutionRepository _repository;

  final institutions = <RecipientInstitutionId>[].obs;
  final isLoading = false.obs;
  final loadError = RxnString();

  Future<void>? _refreshing;

  @override
  void onInit() {
    super.onInit();
    refreshInstitutions();
  }

  /// Reloads from SQLite. Overlapping calls share one query.
  Future<void> refreshInstitutions() {
    return _refreshing ??= _load().whenComplete(() => _refreshing = null);
  }

  Future<void> _load() async {
    isLoading.value = true;
    try {
      institutions.assignAll(await _repository.getAllInstitutions());
      loadError.value = null;
    } on InstitutionRepositoryException {
      loadError.value = InstitutionMessages.loadFailed;
    } finally {
      isLoading.value = false;
    }
  }

  /// Reads [institutions] unconditionally so callers inside `Obx` always
  /// subscribe, even when [code] is empty.
  RecipientInstitutionId? findLoadedByCode(String? code) {
    final loaded = institutions.toList();
    if (code == null || code.isEmpty) return null;
    return loaded.firstWhereOrNull((item) => item.code == code);
  }

  static String? validate({required String code, required String name}) {
    if (code.isEmpty) return InstitutionMessages.emptyCode;
    if (!InstitutionRepository.isValidCode(code)) {
      return InstitutionMessages.invalidCode;
    }
    if (name.trim().isEmpty) return InstitutionMessages.emptyName;
    return null;
  }

  /// Returns `null` on success, otherwise a user-facing message.
  Future<String?> addInstitution({
    required String code,
    required String name,
  }) async {
    final validationError = validate(code: code, name: name);
    if (validationError != null) {
      return validationError;
    }

    try {
      await _repository.addInstitution(code: code, name: name);
    } on DuplicateInstitutionCodeException {
      return InstitutionMessages.duplicateCode;
    } on InvalidInstitutionCodeException {
      return InstitutionMessages.invalidCode;
    } on InvalidInstitutionNameException {
      return InstitutionMessages.emptyName;
    } on InstitutionStorageException {
      return InstitutionMessages.saveFailed;
    }

    final inFlight = _refreshing;
    if (inFlight != null) await inFlight;
    await refreshInstitutions();
    return null;
  }
}
