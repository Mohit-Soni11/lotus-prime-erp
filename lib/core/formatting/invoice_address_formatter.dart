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

  static String withoutCountry(String address) {
    return address
        .split(RegExp(r'[,\r\n]+'))
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty && part.toLowerCase() != 'india')
        .join(', ');
  }
}
