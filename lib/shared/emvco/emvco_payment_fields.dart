/// Required merchant-presented payment fields this app can check.
///
/// CRC and signature status are separate. A payload is a complete payment QR
/// only when these fields are present and well formed.
class EmvcoPaymentFields {
  EmvcoPaymentFields._();

  static bool areComplete(Map<String, String> tags) => missing(tags).isEmpty;

  static List<String> missing(Map<String, String> tags) {
    final missing = <String>[];
    if (tags['00'] != '01') {
      missing.add('00 Payload Format Indicator (01)');
    }
    if (!_hasMerchantAccount(tags)) {
      missing.add('Merchant account information (one of tags 02-51)');
    }
    if (!RegExp(r'^\d{4}$').hasMatch(tags['52'] ?? '')) {
      missing.add('52 Merchant Category Code (4 digits)');
    }
    if (!RegExp(r'^\d{3}$').hasMatch(tags['53'] ?? '')) {
      missing.add('53 Transaction Currency (3 digits)');
    }
    if (!RegExp(r'^[A-Za-z]{2}$').hasMatch(tags['58'] ?? '')) {
      missing.add('58 Country Code (2 letters)');
    }
    final name = tags['59'] ?? '';
    if (name.isEmpty || name.length > 25) {
      missing.add('59 Merchant Name (1-25 characters)');
    }
    final city = tags['60'] ?? '';
    if (city.isEmpty || city.length > 15) {
      missing.add('60 Merchant City (1-15 characters)');
    }

    final initiation = tags['01'];
    if (initiation != null &&
        initiation.isNotEmpty &&
        initiation != '11' &&
        initiation != '12') {
      missing.add('01 Point of Initiation (11 or 12)');
    }
    if (initiation == '12' && (tags['54'] == null || tags['54']!.trim().isEmpty)) {
      missing.add('54 Transaction Amount for a dynamic QR');
    }
    if (tags['55'] == '02' && (tags['56'] == null || tags['56']!.isEmpty)) {
      missing.add('56 Convenience fee fixed');
    }
    if (tags['55'] == '03' && (tags['57'] == null || tags['57']!.isEmpty)) {
      missing.add('57 Convenience fee percentage');
    }
    return missing;
  }

  static bool _hasMerchantAccount(Map<String, String> tags) {
    for (var i = 2; i <= 51; i++) {
      final value = tags[i.toString().padLeft(2, '0')];
      if (value != null && value.isNotEmpty) {
        return true;
      }
    }
    return false;
  }
}
