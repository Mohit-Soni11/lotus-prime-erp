import 'package:lotus_erp/core/formatting/invoice_address_formatter.dart';
part 'shop_print_information_catalog.dart';

enum ShopPrintFieldGroup {
  identity,
  contact,
  statutory,
  address,
  social,
  banking,
}

class ShopPrintField {
  final String id;
  final String label;
  final String description;
  final String sourceSection;
  final String value;
  final ShopPrintFieldGroup group;
  final bool defaultEnabled;

  const ShopPrintField({
    required this.id,
    required this.label,
    required this.description,
    required this.sourceSection,
    required this.value,
    required this.group,
    required this.defaultEnabled,
  });

  bool get isConfigured => id == 'social_media_qr' || value.trim().isNotEmpty;
}

class ShopPrintInformationState {
  final String tenantId;
  final List<ShopPrintField> fields;
  final Set<String> enabledFieldIds;

  const ShopPrintInformationState({
    required this.tenantId,
    required this.fields,
    required this.enabledFieldIds,
  });

  int get configuredCount => fields.where((field) => field.isConfigured).length;

  int get enabledCount => fields
      .where(
          (field) => field.isConfigured && enabledFieldIds.contains(field.id))
      .length;

  int get missingCount => fields.length - configuredCount;

  Set<String> get configuredFieldIds => {
        for (final field in fields)
          if (field.isConfigured) field.id,
      };

  bool isEnabled(ShopPrintField field) =>
      field.isConfigured && enabledFieldIds.contains(field.id);

  ShopPrintInformationState copyWith({
    Set<String>? enabledFieldIds,
  }) {
    return ShopPrintInformationState(
      tenantId: tenantId,
      fields: fields,
      enabledFieldIds: enabledFieldIds ?? this.enabledFieldIds,
    );
  }
}

class ShopPrintDocumentField {
  final String id;
  final String label;
  final String value;
  final ShopPrintFieldGroup group;

  const ShopPrintDocumentField({
    required this.id,
    required this.label,
    required this.value,
    required this.group,
  });

  bool get isQrField => id == 'social_media_qr';

  String get displayText {
    if (isQrField) return '';

    switch (group) {
      case ShopPrintFieldGroup.identity:
        if (id == 'shop_name' || id == 'tagline') return value;
        if (id == 'legal_name') return 'Legal Name: $value';
        return '$label: $value';
      case ShopPrintFieldGroup.address:
        return InvoiceAddressFormatter.withoutCountry(value);
      case ShopPrintFieldGroup.contact:
      case ShopPrintFieldGroup.statutory:
      case ShopPrintFieldGroup.social:
      case ShopPrintFieldGroup.banking:
        return '$label: $value';
    }
  }
}

class ShopPrintDocumentProfile {
  static const Set<String> _assetFieldIds = {'logo', 'signature'};

  final String tenantId;
  final List<ShopPrintDocumentField> fields;
  final String? logoPath;
  final String logoShape;
  final String? signaturePath;
  final String signatureShape;

  const ShopPrintDocumentProfile({
    required this.tenantId,
    required this.fields,
    this.logoPath,
    this.logoShape = 'square',
    this.signaturePath,
    this.signatureShape = 'square',
  });

  static const empty = ShopPrintDocumentProfile(
    tenantId: '',
    fields: <ShopPrintDocumentField>[],
  );

  factory ShopPrintDocumentProfile.fromState(
    ShopPrintInformationState state,
    Map<String, dynamic>? payload,
  ) {
    final basic = ShopPrintInformationCatalog._map(payload?['basic_info']);
    final enabledIds = state.enabledFieldIds;
    final selectedFields = _removeDuplicateContactFields(
      state.fields.where(state.isEnabled),
    );
    final textFields = <ShopPrintDocumentField>[
      for (final field in selectedFields)
        if (!_assetFieldIds.contains(field.id))
          ShopPrintDocumentField(
            id: field.id,
            label: field.label,
            value: field.value,
            group: field.group,
          ),
    ];

    return ShopPrintDocumentProfile(
      tenantId: state.tenantId,
      fields: textFields,
      logoPath: enabledIds.contains('logo')
          ? _nullablePath(basic['logo_path'])
          : null,
      logoShape: _shape(basic['logo_shape']),
      signaturePath: _nullablePath(basic['signature_path']),
      signatureShape: _shape(basic['signature_shape']),
    );
  }

  String valueOf(String id) {
    for (final field in fields) {
      if (field.id == id) {
        return field.group == ShopPrintFieldGroup.address
            ? InvoiceAddressFormatter.withoutCountry(field.value)
            : field.value;
      }
    }
    return '';
  }

  String get primaryName {
    final shopName = valueOf('shop_name').trim();
    final legalName = valueOf('legal_name').trim();
    if (_shouldPreferFormalName(shopName, legalName)) return legalName;
    if (shopName.isNotEmpty) return shopName;
    return legalName;
  }

  String get invoiceHeaderName {
    final shopName = valueOf('shop_name').trim();
    if (shopName.isEmpty) return '';
    final legalName = valueOf('legal_name').trim();
    if (_shouldPreferFormalName(shopName, legalName)) return legalName;
    return shopName;
  }

  String get primaryAddress {
    final fullAddress = valueOf('business_address');
    if (fullAddress.isNotEmpty) return fullAddress;
    return InvoiceAddressFormatter.withoutCountry(_join([
      valueOf('address_line'),
      valueOf('city_state_pin'),
    ]));
  }

  String get primaryPhone {
    final mobile = valueOf('mobile_number');
    if (mobile.isNotEmpty) return mobile;
    return valueOf('whatsapp_number');
  }

  String get gstin => valueOf('gstin');

  List<String> get headerLines {
    final headerName = invoiceHeaderName.toLowerCase();
    return fields
        .where((field) {
          if (field.id == 'shop_name') return false;
          if (field.id == 'owner_mobile') return false;
          if (field.id == 'legal_name' &&
              headerName.isNotEmpty &&
              field.value.trim().toLowerCase() == headerName) {
            return false;
          }
          return true;
        })
        .map((field) => field.displayText)
        .where((value) => value.trim().isNotEmpty)
        .toList(growable: false);
  }

  static bool _shouldPreferFormalName(String shopName, String legalName) {
    if (shopName.isEmpty || legalName.isEmpty) return false;
    final normalizedShop = shopName.toLowerCase();
    final normalizedLegal = legalName.toLowerCase();
    if (normalizedShop == normalizedLegal) return false;
    final shopWordCount = shopName
        .split(RegExp(r'\s+'))
        .where((part) => part.trim().isNotEmpty)
        .length;
    final legalWordCount = legalName
        .split(RegExp(r'\s+'))
        .where((part) => part.trim().isNotEmpty)
        .length;
    return shopWordCount <= 1 &&
        legalWordCount > shopWordCount &&
        normalizedLegal.contains(normalizedShop);
  }

  List<String> linesForGroups(Set<ShopPrintFieldGroup> groups) {
    return fields
        .where((field) => groups.contains(field.group))
        .map((field) => field.displayText)
        .where((value) => value.trim().isNotEmpty)
        .toList(growable: false);
  }

  static String? _nullablePath(Object? value) {
    final path = value?.toString().trim() ?? '';
    return path.isEmpty ? null : path;
  }

  static String _shape(Object? value) {
    final normalized = value?.toString().trim().toLowerCase();
    return normalized == 'circle' ? 'circle' : 'square';
  }

  static String _join(List<String> values) {
    return values.where((value) => value.trim().isNotEmpty).join(', ');
  }

  static Iterable<ShopPrintField> _removeDuplicateContactFields(
    Iterable<ShopPrintField> fields,
  ) sync* {
    final selected = fields.toList(growable: false);
    final mobile = _digitsOnly(_fieldValue(selected, 'mobile_number'));
    final whatsapp = _digitsOnly(_fieldValue(selected, 'whatsapp_number'));
    for (final field in selected) {
      if (field.id == 'whatsapp_number' &&
          mobile.isNotEmpty &&
          mobile == whatsapp) {
        continue;
      }
      yield field;
    }
  }

  static String _fieldValue(List<ShopPrintField> fields, String id) {
    for (final field in fields) {
      if (field.id == id) return field.value;
    }
    return '';
  }

  static String _digitsOnly(String value) =>
      value.replaceAll(RegExp(r'\D'), '');
}
