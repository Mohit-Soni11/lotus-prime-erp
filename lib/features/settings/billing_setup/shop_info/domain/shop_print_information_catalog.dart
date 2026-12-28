part of 'shop_print_information.dart';

class ShopPrintInformationCatalog {
  ShopPrintInformationCatalog._();

  static List<ShopPrintField> fromPayload(Map<String, dynamic>? payload) {
    final basic = _map(payload?['basic_info']);
    final address = _map(payload?['address']);
    final tax = _map(payload?['tax_compliance']);
    final branding = _map(payload?['branding_social']);
    final banking = _firstMap(payload?['banking_details']);
    final mobileNumber = _value(basic['shop_phone']);
    final whatsappNumber = _value(basic['shop_whatsapp']);
    final helpDeskNumber = _firstValue([
      basic['help_desk_number'],
      basic['alternate_phone'],
      basic['support_phone'],
    ]);
    final fullAddress = InvoiceAddressFormatter.fromParts(
      street: _value(address['addr1']),
      addressLine2: _value(address['addr2']),
      city: _value(address['city']),
      state: _value(address['state']),
      pincode: _value(address['pincode']),
    );
    final socialQrPayload = _socialDirectoryPayload(branding);

    final shopName = _firstValue([
      basic['display_name'],
      basic['legal_name'],
      basic['brand_display_name'],
    ]);

    return [
      ShopPrintField(
        id: 'shop_name',
        label: 'Shop Name',
        description: 'Primary store name printed in the invoice header.',
        sourceSection: 'Basic Info',
        value: shopName,
        group: ShopPrintFieldGroup.identity,
        defaultEnabled: true,
      ),
      ShopPrintField(
        id: 'legal_name',
        label: 'Legal Name',
        description: 'Registered business name for formal documents.',
        sourceSection: 'Basic Info',
        value: _value(basic['legal_name']),
        group: ShopPrintFieldGroup.identity,
        defaultEnabled: true,
      ),
      ShopPrintField(
        id: 'tagline',
        label: 'Tagline',
        description: 'Brand line shown below the shop name.',
        sourceSection: 'Basic Info',
        value: _value(basic['tagline']),
        group: ShopPrintFieldGroup.identity,
        defaultEnabled: false,
      ),
      ShopPrintField(
        id: 'logo',
        label: 'Logo',
        description: 'Shop logo in the invoice header.',
        sourceSection: 'Basic Info',
        value: _pathStatus(basic['logo_path']),
        group: ShopPrintFieldGroup.identity,
        defaultEnabled: true,
      ),
      ShopPrintField(
        id: 'signature',
        label: 'Signature',
        description: 'Authorized signature block on printed bills.',
        sourceSection: 'Basic Info',
        value: _pathStatus(basic['signature_path']),
        group: ShopPrintFieldGroup.identity,
        defaultEnabled: false,
      ),
      ShopPrintField(
        id: 'owner_mobile',
        label: 'Owner Mobile',
        description: 'Owner contact number for the Standard and Classic headers.',
        sourceSection: 'Basic Info',
        value: _value(basic['owner_phone']),
        group: ShopPrintFieldGroup.contact,
        defaultEnabled: true,
      ),
      ShopPrintField(
        id: 'mobile_number',
        label: 'Business Mobile',
        description: 'Primary customer-facing business number.',
        sourceSection: 'Basic Info',
        value: mobileNumber,
        group: ShopPrintFieldGroup.contact,
        defaultEnabled: true,
      ),
      ShopPrintField(
        id: 'whatsapp_number',
        label: 'WhatsApp Number',
        description: 'Printed once with business mobile when both are same.',
        sourceSection: 'Basic Info',
        value: whatsappNumber,
        group: ShopPrintFieldGroup.contact,
        defaultEnabled: true,
      ),
      ShopPrintField(
        id: 'help_desk_number',
        label: 'Help Desk Number',
        description: 'Alternate support or help desk contact number.',
        sourceSection: 'Basic Info',
        value: helpDeskNumber,
        group: ShopPrintFieldGroup.contact,
        defaultEnabled: true,
      ),
      ShopPrintField(
        id: 'business_email',
        label: 'Business Email',
        description: 'Support or billing email address.',
        sourceSection: 'Basic Info',
        value: _value(basic['business_email']),
        group: ShopPrintFieldGroup.contact,
        defaultEnabled: true,
      ),
      ShopPrintField(
        id: 'gstin',
        label: 'GSTIN',
        description: 'GST registration number printed on GST invoices.',
        sourceSection: 'GST & Legal',
        value: _value(tax['gstin']),
        group: ShopPrintFieldGroup.statutory,
        defaultEnabled: true,
      ),
      ShopPrintField(
        id: 'bis_license',
        label: 'BIS Registration Number',
        description: 'Single or metal-wise BIS registration reference.',
        sourceSection: 'GST & Legal',
        value: _bisRegistrationValue(tax),
        group: ShopPrintFieldGroup.statutory,
        defaultEnabled: false,
      ),
      ShopPrintField(
        id: 'business_address',
        label: 'Business Address',
        description: 'Complete billing address in one clean invoice line.',
        sourceSection: 'Address',
        value: fullAddress,
        group: ShopPrintFieldGroup.address,
        defaultEnabled: true,
      ),
      ShopPrintField(
        id: 'website',
        label: 'Website',
        description: 'Official website printed for customer follow-up.',
        sourceSection: 'Branding',
        value: _value(branding['website']),
        group: ShopPrintFieldGroup.social,
        defaultEnabled: false,
      ),
      ShopPrintField(
        id: 'instagram',
        label: 'Instagram',
        description: 'Instagram profile for offers and brand updates.',
        sourceSection: 'Branding',
        value: _value(branding['instagram']),
        group: ShopPrintFieldGroup.social,
        defaultEnabled: false,
      ),
      ShopPrintField(
        id: 'facebook',
        label: 'Facebook',
        description: 'Facebook page for customer engagement.',
        sourceSection: 'Branding',
        value: _value(branding['facebook']),
        group: ShopPrintFieldGroup.social,
        defaultEnabled: false,
      ),
      ShopPrintField(
        id: 'youtube',
        label: 'YouTube',
        description: 'YouTube channel for brand and product videos.',
        sourceSection: 'Branding',
        value: _value(branding['youtube']),
        group: ShopPrintFieldGroup.social,
        defaultEnabled: false,
      ),
      ShopPrintField(
        id: 'whatsapp_channel',
        label: 'WhatsApp Channel',
        description: 'WhatsApp channel for promotions and announcements.',
        sourceSection: 'Branding',
        value: _value(branding['whatsapp_channel']),
        group: ShopPrintFieldGroup.social,
        defaultEnabled: false,
      ),
      ShopPrintField(
        id: 'social_media_qr',
        label: 'Social Media QR',
        description: 'QR payload with all configured brand channel links.',
        sourceSection: 'Branding',
        value: socialQrPayload,
        group: ShopPrintFieldGroup.social,
        defaultEnabled: false,
      ),
      ShopPrintField(
        id: 'bank_name',
        label: 'Bank Name',
        description: 'Primary account bank for payment instructions.',
        sourceSection: 'Banking',
        value: _value(banking['bank']),
        group: ShopPrintFieldGroup.banking,
        defaultEnabled: false,
      ),
      ShopPrintField(
        id: 'account_number',
        label: 'Account Number',
        description: 'Primary account number for customer payments.',
        sourceSection: 'Banking',
        value: _value(banking['acc']),
        group: ShopPrintFieldGroup.banking,
        defaultEnabled: false,
      ),
      ShopPrintField(
        id: 'ifsc_code',
        label: 'IFSC Code',
        description: 'IFSC code for bank transfer details.',
        sourceSection: 'Banking',
        value: _value(banking['ifsc']),
        group: ShopPrintFieldGroup.banking,
        defaultEnabled: false,
      ),
      ShopPrintField(
        id: 'upi_id',
        label: 'UPI ID',
        description: 'UPI payment ID for invoice payment collection.',
        sourceSection: 'Banking',
        value: _value(banking['upi']),
        group: ShopPrintFieldGroup.banking,
        defaultEnabled: false,
      ),
    ];
  }

  static Map<String, dynamic> _map(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const {};
  }

  static Map<String, dynamic> _firstMap(Object? value) {
    if (value is List && value.isNotEmpty) return _map(value.first);
    return const {};
  }

  static String _firstValue(List<Object?> values) {
    for (final value in values) {
      final text = _value(value);
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  static String _bisRegistrationValue(Map<String, dynamic> tax) {
    final entries = tax.entries
        .where((entry) =>
            entry.key.endsWith('_bis_license_no') &&
            entry.key != 'bis_license_no')
        .map((entry) {
          final value = _value(entry.value);
          if (value.isEmpty) return '';
          final metal = entry.key
              .replaceFirst(RegExp(r'_bis_license_no$'), '')
              .split('_')
              .where((part) => part.isNotEmpty)
              .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
              .join(' ');
          if (metal.isEmpty) return '';
          return '$metal: $value';
        })
        .where((entry) => entry.isNotEmpty)
        .toList(growable: false);
    if (entries.isNotEmpty) return entries.join(' | ');
    return _value(tax['bis_license_no']);
  }

  static String _pathStatus(Object? value) {
    final path = _value(value);
    return path.isEmpty ? '' : 'Configured';
  }

  static String _value(Object? value) => value?.toString().trim() ?? '';

  static String _socialDirectoryPayload(Map<String, dynamic> branding) {
    final entries = <String>[
      _socialLine('Website', branding['website']),
      _socialLine('Instagram', branding['instagram']),
      _socialLine('Facebook', branding['facebook']),
      _socialLine('YouTube', branding['youtube']),
      _socialLine('WhatsApp Channel', branding['whatsapp_channel']),
    ].where((line) => line.isNotEmpty).toList(growable: false);
    return entries.join('\n');
  }

  static String _socialLine(String label, Object? value) {
    final text = _value(value);
    if (text.isEmpty) return '';
    return '$label: $text';
  }
}
