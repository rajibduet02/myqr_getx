/// Published privacy-policy address.
///
/// Leave this empty until the real URL exists. Do not put a placeholder here.
const String privacyPolicyUrl = 'https://attoexasolutions.net/attoqr-privacy-policy/';

class PrivacyPolicyConfig {
  PrivacyPolicyConfig._();

  static Uri? get launchUri {
    final value = privacyPolicyUrl.trim();
    if (value.isEmpty) {
      return null;
    }
    final parsed = Uri.tryParse(value);
    if (parsed == null || !parsed.hasScheme || parsed.host.isEmpty) {
      return null;
    }
    if (parsed.scheme != 'https' && parsed.scheme != 'http') {
      return null;
    }
    return parsed;
  }

  static bool get isConfigured => launchUri != null;
}
