import '../tax/gst_jurisdiction.dart';

class InvoiceAddressFormatter {
  const InvoiceAddressFormatter._();

  static String fromParts({
    String street = '',
    String addressLine2 = '',
    String city = '',
    String state = '',
    String pincode = '',
  }) {
    final seen = <String>{};
    return [street, addressLine2, city, state, pincode]
        .expand((part) => part.split(RegExp(r'[,\r\n]+')))
        .map((part) => part.trim())
        .where((part) =>
            part.isNotEmpty &&
            part.toLowerCase() != 'india' &&
            seen.add(part.toLowerCase()))
        .join(', ');
  }

  /// Keep the state and postal code together below the street and city.
  /// Saved invoices can contain either "State, 123456" or "State 123456".
  static String customerAddressLines(String address, {String stateCode = ''}) {
    final text = withoutCountry(address);
    final pin = RegExp(r'[\s,-]+(\d{3}\s?\d{3})$').firstMatch(text);
    final location = pin == null ? text : text.substring(0, pin.start);
    final code = stateCode.trim();
    final canonical = GstJurisdictionResolver.canonicalStateName(code);
    final last = location.split(',').last.trim();
    final state = last.toLowerCase() == 'new delhi'
        ? last
        : canonical.isNotEmpty
            ? canonical
            : GstJurisdictionResolver.stateNameFromText(last);
    if (state.isEmpty) return text;

    // Only split a complete trailing state, never a street like "Bihar Road".
    final statePattern =
        RegExp.escape(state).replaceAll(' and ', r' (?:and|&) ');
    final codePattern = canonical.isEmpty ? '' : '(?:\\s*\\($code\\))?';
    final suffix = RegExp(
      r'(?:^|[,\s]+)' '($statePattern)$codePattern' r'$',
      caseSensitive: false,
    ).firstMatch(location);
    if (suffix == null && canonical.isEmpty) return text;
    var street = location;
    if (suffix != null) {
      street = location.substring(0, suffix.start).trim();
    } else if (GstJurisdictionResolver.isStateAlias(last, code)) {
      // A saved abbreviation such as UP is expanded only when it stands alone.
      street = location
          .substring(0, location.length - last.length)
          .trim()
          .replaceFirst(RegExp(r',$'), '');
    }
    final stateLine = [
      if (canonical.isNotEmpty) '$state ($code)' else suffix![1]!,
      if (pin != null) pin[1]!,
    ].join(' ');
    return [if (street.isNotEmpty) street, stateLine].join('\n');
  }

  static String withoutCountry(String address) {
    return address
        .split(RegExp(r'[,\r\n]+'))
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty && part.toLowerCase() != 'india')
        .join(', ');
  }
}
