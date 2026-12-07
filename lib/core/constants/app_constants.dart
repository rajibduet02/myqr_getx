/// Global EMVCo form validation bypass.
///
/// Must remain `false` in release builds. The EMVCo generator UI only exposes
/// a toggle in debug mode (`kDebugMode`).
bool disableValidation = false;
