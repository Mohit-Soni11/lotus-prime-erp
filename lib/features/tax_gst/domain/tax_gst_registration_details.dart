import 'package:lotus_erp/core/tax/gst_jurisdiction.dart';
import 'package:lotus_erp/database/db/app_database.dart';

class TaxGstRegistrationDetails {
  const TaxGstRegistrationDetails({
    required this.registeredName,
    required this.gstin,
    required this.registrationType,
    required this.state,
    required this.stateCode,
    required this.address,
    required this.logoPath,
    required this.logoShape,
    required this.shopName,
    required this.profileFields,
  });

  final String registeredName;
  final String gstin;
  final String registrationType;
  final String state;
  final String stateCode;
  final String address;
  final String? logoPath;
  final String logoShape;
  final String shopName;
  final Set<String> profileFields;

  bool isProfileField(String field) => profileFields.contains(field);

  factory TaxGstRegistrationDetails.resolve(
    Map<String, dynamic>? payload,
    TaxGstConfigData? fallback,
  ) {
    Map<String, dynamic> section(String name) {
      final value = payload?[name];
      return value is Map ? Map<String, dynamic>.from(value) : const {};
    }

    String usable(Object? value) {
      final text = value?.toString().trim() ?? '';
      if (text.isEmpty ||
          {'nil', 'null', 'n/a', 'na', 'none', 'not provided'}
              .contains(text.toLowerCase())) {
        return '';
      }
      return text;
    }

    String first(Iterable<Object?> values) {
      for (final value in values) {
        final text = usable(value);
        if (text.isNotEmpty) return text;
      }
      return '';
    }

    final basic = section('basic_info');
    final tax = section('tax_compliance');
    final location = section('address');
    final profileName = first([tax['legal_name'], basic['legal_name']]);
    final profileGstin = first([tax['gstin']]);
    final profileType = first([tax['taxpayer_type']]);
    final profileState = first([location['state']]);
    final gstinStateCode =
        GstJurisdictionResolver.stateCodeFromGstin(profileGstin);
    final profileCode = first([
      gstinStateCode,
      tax['state_code'],
      GstJurisdictionResolver.stateCodeFromText(profileState),
    ]);
    final profileAddress = [
      location['addr1'],
      location['addr2'],
      location['city'],
      location['state'],
      location['pincode'],
    ].map(usable).where((value) => value.isNotEmpty).join(', ');
    final profileFields = <String>{
      if (profileName.isNotEmpty) 'registeredName',
      if (profileGstin.isNotEmpty) 'gstin',
      if (profileType.isNotEmpty) 'registrationType',
      if (profileState.isNotEmpty || gstinStateCode.isNotEmpty) 'state',
      if (profileCode.isNotEmpty) 'stateCode',
      if (profileAddress.isNotEmpty) 'address',
    };
    final gstin = first([profileGstin, fallback?.gstin]);
    final stateCode = first([
      profileCode,
      fallback?.stateCode,
      GstJurisdictionResolver.stateCodeFromGstin(gstin),
    ]);
    return TaxGstRegistrationDetails(
      registeredName: first([profileName, fallback?.legalName]),
      gstin: gstin,
      registrationType: first([profileType, fallback?.taxpayerType]),
      state: first([
        GstJurisdictionResolver.canonicalStateName(gstinStateCode),
        profileState,
        GstJurisdictionResolver.canonicalStateName(stateCode),
        fallback?.registrationStateName,
      ]),
      stateCode: stateCode,
      address: first([profileAddress, fallback?.registrationAddress]),
      logoPath: first([basic['logo_path']]).isEmpty
          ? null
          : first([basic['logo_path']]),
      logoShape: first([basic['logo_shape']]).toLowerCase() == 'square'
          ? 'square'
          : 'circle',
      shopName: first([
        basic['brand_display_name'],
        basic['display_name'],
        profileName,
      ]),
      profileFields: Set.unmodifiable(profileFields),
    );
  }
}
