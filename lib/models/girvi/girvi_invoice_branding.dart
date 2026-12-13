import 'package:flutter/foundation.dart';
import '../../core/formatting/invoice_address_formatter.dart';

import '../../features/settings/billing_setup/shop_info/domain/shop_print_information.dart';

@immutable
class GirviInvoiceBranding {
  const GirviInvoiceBranding({
    required this.shopName,
    required this.shopAddress,
    required this.shopMobile,
    this.shopAlternateMobile = '',
    this.shopGstin = '',
    this.logoPath,
    this.logoShape = 'circle',
    this.printFields = const <ShopPrintDocumentField>[],
    this.signaturePath,
    this.signatureShape = 'square',
  });

  static const fallback = GirviInvoiceBranding(
    shopName: 'SHOP PROFILE NOT SET',
    shopAddress: 'Complete Settings > Shop Profile',
    shopMobile: '',
    shopAlternateMobile: '',
    shopGstin: '',
    logoPath: null,
    logoShape: 'circle',
    printFields: <ShopPrintDocumentField>[],
    signaturePath: null,
    signatureShape: 'square',
  );

  final String shopName;
  final String shopAddress;
  final String shopMobile;
  final String shopAlternateMobile;
  final String shopGstin;
  final String? logoPath;
  final String logoShape;
  final List<ShopPrintDocumentField> printFields;
  final String? signaturePath;
  final String signatureShape;

  GirviInvoiceBranding copyWith({
    String? shopName,
    String? shopAddress,
    String? shopMobile,
    String? shopAlternateMobile,
    String? shopGstin,
    String? logoPath,
    String? logoShape,
    List<ShopPrintDocumentField>? printFields,
    String? signaturePath,
    String? signatureShape,
  }) {
    return GirviInvoiceBranding(
      shopName: shopName ?? this.shopName,
      shopAddress: shopAddress ?? this.shopAddress,
      shopMobile: shopMobile ?? this.shopMobile,
      shopAlternateMobile: shopAlternateMobile ?? this.shopAlternateMobile,
      shopGstin: shopGstin ?? this.shopGstin,
      logoPath: logoPath ?? this.logoPath,
      logoShape: logoShape ?? this.logoShape,
      printFields: printFields ?? this.printFields,
      signaturePath: signaturePath ?? this.signaturePath,
      signatureShape: signatureShape ?? this.signatureShape,
    );
  }

  GirviInvoiceBranding withPrintProfile(ShopPrintDocumentProfile profile) {
    return GirviInvoiceBranding(
      shopName: shopName,
      shopAddress: shopAddress,
      shopMobile: shopMobile,
      shopAlternateMobile: shopAlternateMobile,
      shopGstin: shopGstin,
      logoPath: profile.logoPath,
      logoShape: profile.logoShape,
      printFields: profile.fields,
      signaturePath: profile.signaturePath,
      signatureShape: profile.signatureShape,
    );
  }

  String get initial {
    final value = printShopName.trim();
    return value.isEmpty ? 'S' : value.substring(0, 1).toUpperCase();
  }

  String get printShopName {
    final configured = printValue('shop_name');
    return configured.isNotEmpty ? configured : shopName;
  }

  String get printShopAddress {
    final businessAddress = printValue('business_address').trim();
    if (businessAddress.isNotEmpty) return businessAddress;
    final addressLines = [
      printValue('address_line').trim(),
      printValue('city_state_pin').trim(),
    ].where((line) => line.isNotEmpty).toList(growable: false);
    return addressLines.isNotEmpty
        ? InvoiceAddressFormatter.withoutCountry(addressLines.join(', '))
        : InvoiceAddressFormatter.withoutCountry(shopAddress);
  }

  List<String> get printHeaderLines {
    if (printFields.isEmpty) {
      return [
        if (printShopAddress.isNotEmpty) printShopAddress,
        if (detailLine.trim().isNotEmpty) detailLine.trim(),
      ];
    }

    return printFields
        .where((field) => field.id != 'shop_name')
        .map((field) => field.displayText)
        .where((value) => value.trim().isNotEmpty)
        .toList(growable: false);
  }

  String printValue(String id) {
    for (final field in printFields) {
      if (field.id == id) {
        return field.group == ShopPrintFieldGroup.address
            ? InvoiceAddressFormatter.withoutCountry(field.value)
            : field.value;
      }
    }
    return '';
  }

  String get contactLine {
    if (printFields.isNotEmpty) {
      return printHeaderLines.join('  |  ');
    }

    final values = <String>[
      if (printShopAddress.isNotEmpty) printShopAddress,
      if (shopMobile.trim().isNotEmpty) 'Mobile: ${shopMobile.trim()}',
      if (shopAlternateMobile.trim().isNotEmpty)
        'Alt: ${shopAlternateMobile.trim()}',
      if (shopGstin.trim().isNotEmpty) 'GSTIN: ${shopGstin.trim()}',
    ];
    return values.join('  |  ');
  }

  String get detailLine {
    if (printFields.isNotEmpty) {
      return printFields
          .where((field) =>
              field.group == ShopPrintFieldGroup.contact ||
              field.group == ShopPrintFieldGroup.statutory)
          .map((field) => field.displayText)
          .where((value) => value.trim().isNotEmpty)
          .join('  |  ');
    }

    final values = <String>[
      if (shopMobile.trim().isNotEmpty) 'Mobile: ${shopMobile.trim()}',
      if (shopAlternateMobile.trim().isNotEmpty)
        'Alt: ${shopAlternateMobile.trim()}',
      if (shopGstin.trim().isNotEmpty) 'GSTIN: ${shopGstin.trim()}',
    ];
    return values.join('  |  ');
  }

  factory GirviInvoiceBranding.fromShopSetup(
    Map<String, dynamic> payload, {
    ShopPrintDocumentProfile printProfile = ShopPrintDocumentProfile.empty,
  }) {
    final basicInfo = _stringMap(payload['basic_info']);
    final address = _stringMap(payload['address']);
    final tax = _stringMap(payload['tax_compliance']);
    final shopName = _firstValue([
      basicInfo['brand_display_name'],
      basicInfo['display_name'],
      basicInfo['legal_name'],
    ]);
    final mobile = _firstValue([
      basicInfo['shop_phone'],
      basicInfo['owner_phone'],
    ]);
    final alternateMobile = _differentValue(
      mobile,
      [
        basicInfo['shop_whatsapp'],
      ],
    );
    final formattedAddress = InvoiceAddressFormatter.fromParts(
      street: address['addr1']?.toString() ?? '',
      addressLine2: address['addr2']?.toString() ?? '',
      city: address['city']?.toString() ?? '',
      state: address['state']?.toString() ?? '',
      pincode: address['pincode']?.toString() ?? '',
    );

    return GirviInvoiceBranding(
      shopName:
          shopName.isEmpty ? GirviInvoiceBranding.fallback.shopName : shopName,
      shopAddress: formattedAddress.isEmpty
          ? GirviInvoiceBranding.fallback.shopAddress
          : formattedAddress,
      shopMobile: mobile,
      shopAlternateMobile: alternateMobile,
      shopGstin: tax['gstin']?.toString().trim() ?? '',
      logoPath: printProfile.logoPath ?? _nullablePath(basicInfo['logo_path']),
      logoShape: printProfile.logoPath == null
          ? _shape(basicInfo['logo_shape'])
          : printProfile.logoShape,
      printFields: printProfile.fields,
      signaturePath: printProfile.signaturePath,
      signatureShape: printProfile.signatureShape,
    );
  }

  static Map<String, dynamic> _stringMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map(
        (key, item) => MapEntry(key.toString(), item),
      );
    }
    return const {};
  }

  static String _firstValue(Iterable<Object?> values) {
    for (final value in values) {
      final text = value?.toString().trim() ?? '';
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  static String _differentValue(
    String primary,
    Iterable<Object?> values,
  ) {
    final normalizedPrimary = _phoneDigits(primary);
    for (final value in values) {
      final text = value?.toString().trim() ?? '';
      if (text.isEmpty) continue;
      if (_phoneDigits(text) != normalizedPrimary) return text;
    }
    return '';
  }

  static String _phoneDigits(String value) {
    return value.replaceAll(RegExp(r'\D'), '');
  }

  static String? _nullablePath(Object? value) {
    final path = value?.toString().trim() ?? '';
    return path.isEmpty ? null : path;
  }

  static String _shape(Object? value) {
    final normalized = value?.toString().trim().toLowerCase();
    return normalized == 'square' ? 'square' : 'circle';
  }
}
