import 'dart:convert';

import 'girvi_invoice_policy_copy.dart';
part 'girvi_billing_model_template_options.dart';

class GirviBillingMetal {
  GirviBillingMetal._();

  static const gold = 'gold';
  static const silver = 'silver';
  static const diamond = 'diamond';
  static const platinum = 'platinum';
  static const other = 'other';

  static const supported = [gold, silver, diamond, platinum];

  static String normalize(String value) {
    final normalized = value.trim().toLowerCase();
    if (normalized.contains('gold')) return gold;
    if (normalized.contains('silver')) return silver;
    if (normalized.contains('diamond')) return diamond;
    if (normalized.contains('platinum')) return platinum;
    return other;
  }

  static String displayName(String metal) {
    switch (normalize(metal)) {
      case gold:
        return 'Gold';
      case silver:
        return 'Silver';
      case diamond:
        return 'Diamond';
      case platinum:
        return 'Platinum';
      default:
        return 'Other';
    }
  }
}

class GirviInvoiceFieldSettings {
  final bool showSerialNumber;
  final bool showMetal;
  final bool showItemName;
  final bool showPieces;
  final bool showHuid;
  final bool showPurity;
  final bool showGrossWeight;
  final bool showLessWeight;
  final bool showNetWeight;
  final bool showItemPhotos;

  const GirviInvoiceFieldSettings({
    this.showSerialNumber = true,
    this.showMetal = true,
    this.showItemName = true,
    this.showPieces = true,
    this.showHuid = true,
    this.showPurity = true,
    this.showGrossWeight = true,
    this.showLessWeight = true,
    this.showNetWeight = true,
    this.showItemPhotos = true,
  });

  factory GirviInvoiceFieldSettings.defaultFor(String metal) {
    final normalized = GirviBillingMetal.normalize(metal);
    return GirviInvoiceFieldSettings(
      showHuid: normalized == GirviBillingMetal.gold,
    );
  }

  int get activeFieldCount => [
        showSerialNumber,
        showMetal,
        showItemName,
        showPieces,
        showHuid,
        showPurity,
        showGrossWeight,
        showLessWeight,
        showNetWeight,
        showItemPhotos,
      ].where((value) => value).length;

  GirviInvoiceFieldSettings copyWith({
    bool? showSerialNumber,
    bool? showMetal,
    bool? showItemName,
    bool? showPieces,
    bool? showHuid,
    bool? showPurity,
    bool? showGrossWeight,
    bool? showLessWeight,
    bool? showNetWeight,
    bool? showItemPhotos,
  }) {
    return GirviInvoiceFieldSettings(
      showSerialNumber: showSerialNumber ?? this.showSerialNumber,
      showMetal: showMetal ?? this.showMetal,
      showItemName: showItemName ?? this.showItemName,
      showPieces: showPieces ?? this.showPieces,
      showHuid: showHuid ?? this.showHuid,
      showPurity: showPurity ?? this.showPurity,
      showGrossWeight: showGrossWeight ?? this.showGrossWeight,
      showLessWeight: showLessWeight ?? this.showLessWeight,
      showNetWeight: showNetWeight ?? this.showNetWeight,
      showItemPhotos: showItemPhotos ?? this.showItemPhotos,
    );
  }

  Map<String, bool> toJson() => {
        'serialNumber': showSerialNumber,
        'metal': showMetal,
        'itemName': showItemName,
        'pieces': showPieces,
        'huid': showHuid,
        'purity': showPurity,
        'grossWeight': showGrossWeight,
        'lessWeight': showLessWeight,
        'netWeight': showNetWeight,
        'itemPhotos': showItemPhotos,
      };

  factory GirviInvoiceFieldSettings.fromJson(
    Object? value, {
    required GirviInvoiceFieldSettings fallback,
  }) {
    if (value is! Map) return fallback;

    bool read(String key, bool defaultValue) {
      final resolved = value[key];
      return resolved is bool ? resolved : defaultValue;
    }

    return fallback.copyWith(
      showSerialNumber: read('serialNumber', fallback.showSerialNumber),
      showMetal: read('metal', fallback.showMetal),
      showItemName: read('itemName', fallback.showItemName),
      showPieces: read('pieces', fallback.showPieces),
      showHuid: read('huid', fallback.showHuid),
      showPurity: read('purity', fallback.showPurity),
      showGrossWeight: read('grossWeight', fallback.showGrossWeight),
      showLessWeight: read('lessWeight', fallback.showLessWeight),
      showNetWeight: read('netWeight', fallback.showNetWeight),
      showItemPhotos: read('itemPhotos', fallback.showItemPhotos),
    );
  }
}

class GirviBillingModel {
  static const defaultFooterMessage =
      'Please retain this Girvi receipt for interest payments and redemption.';

  final String girviPrefix;
  final int startingNumber;
  final double defaultInterestRate;
  final String interestType;
  final int gracePeriodDays;
  final String defaultDuration;
  final int reminderDays;
  final int noticeDays;
  final String termsAndConditions;
  final String termsAndConditionsHindi;
  final String customerDeclaration;
  final String customerDeclarationHindi;
  final String footerMessage;
  final bool autoPrint;
  final String selectedTemplate;
  final Map<String, GirviInvoiceFieldSettings> metalInvoiceSettings;

  // Legacy fields are retained for older saved setup payloads and callers.
  final bool showMetal;
  final bool showPieces;
  final bool showGrossWeight;
  final bool showLessWeight;
  final bool showNetWeight;
  final bool showPurity;
  final bool showHuid;
  final bool showItemPhotos;
  final bool showKycDetails;
  final bool showKycPhoto;
  final bool showCustomerMobile;
  final bool showCustomerCity;
  final bool showLoanAmount;
  final bool showInterestRate;
  final bool showDuration;
  final bool showStartDate;
  final bool showMaturityDate;
  final bool showMonthlyInterest;
  final bool showTotalInterest;
  final bool showTotalDue;
  final bool showDisbursementDetails;
  final bool showNotes;
  final bool printTermsAndConditions;
  final bool printCustomerDeclaration;
  final bool printFooterMessage;

  const GirviBillingModel({
    this.girviPrefix = 'GRV-',
    this.startingNumber = 1,
    this.defaultInterestRate = 1.5,
    this.interestType = 'Simple',
    this.gracePeriodDays = 3,
    this.defaultDuration = '6 Months',
    this.reminderDays = 15,
    this.noticeDays = 7,
    this.termsAndConditions = GirviInvoicePolicyCopy.english,
    this.termsAndConditionsHindi = GirviInvoicePolicyCopy.hindi,
    this.customerDeclaration = '',
    this.customerDeclarationHindi = '',
    this.footerMessage = defaultFooterMessage,
    this.autoPrint = true,
    this.selectedTemplate = 'default',
    this.metalInvoiceSettings = const {},
    this.showMetal = true,
    this.showPieces = true,
    this.showGrossWeight = true,
    this.showLessWeight = true,
    this.showNetWeight = true,
    this.showPurity = true,
    this.showHuid = true,
    this.showItemPhotos = true,
    this.showKycDetails = false,
    this.showKycPhoto = false,
    this.showCustomerMobile = true,
    this.showCustomerCity = true,
    this.showLoanAmount = true,
    this.showInterestRate = true,
    this.showDuration = false,
    this.showStartDate = false,
    this.showMaturityDate = false,
    this.showMonthlyInterest = false,
    this.showTotalInterest = false,
    this.showTotalDue = false,
    this.showDisbursementDetails = false,
    this.showNotes = false,
    this.printTermsAndConditions = true,
    this.printCustomerDeclaration = false,
    this.printFooterMessage = true,
  });

  static GirviBillingModel get defaults => const GirviBillingModel();

  GirviBillingModel withGirviSafePolicyCopy() {
    final hasLegacyDefaultTerms = (_samePolicyCopy(
              termsAndConditions,
              GirviInvoicePolicyCopy.legacyEnglishTerms,
            ) &&
            _samePolicyCopy(
              termsAndConditionsHindi,
              GirviInvoicePolicyCopy.legacyHindiTerms,
            )) ||
        (_samePolicyCopy(
              termsAndConditions,
              GirviInvoicePolicyCopy.previousEnglish,
            ) &&
            _samePolicyCopy(
              termsAndConditionsHindi,
              GirviInvoicePolicyCopy.previousHindi,
            ));
    if (hasLegacyDefaultTerms) {
      final hasLegacyDefaultDeclaration = _samePolicyCopy(
            customerDeclaration,
            GirviInvoicePolicyCopy.legacyEnglishDeclaration,
          ) &&
          _samePolicyCopy(
            customerDeclarationHindi,
            GirviInvoicePolicyCopy.legacyHindiDeclaration,
          );
      final hasLegacyFooter = _samePolicyCopy(
        footerMessage,
        'Please keep this Girvi receipt safely.',
      );
      return copyWith(
        termsAndConditions: GirviInvoicePolicyCopy.english,
        termsAndConditionsHindi: GirviInvoicePolicyCopy.hindi,
        customerDeclaration:
            hasLegacyDefaultDeclaration ? '' : customerDeclaration,
        customerDeclarationHindi:
            hasLegacyDefaultDeclaration ? '' : customerDeclarationHindi,
        printTermsAndConditions: true,
        printCustomerDeclaration:
            hasLegacyDefaultDeclaration ? false : printCustomerDeclaration,
        footerMessage: hasLegacyFooter ? defaultFooterMessage : footerMessage,
      );
    }

    final defaults = GirviBillingModel.defaults;
    final hasForeignTerms = looksLikeForeignPolicyCopy(
      '$termsAndConditions\n$termsAndConditionsHindi',
    );
    final hasForeignDeclaration = looksLikeForeignPolicyCopy(
      '$customerDeclaration\n$customerDeclarationHindi',
    );

    if (!hasForeignTerms && !hasForeignDeclaration) return this;

    return copyWith(
      termsAndConditions:
          hasForeignTerms ? defaults.termsAndConditions : termsAndConditions,
      termsAndConditionsHindi: hasForeignTerms
          ? defaults.termsAndConditionsHindi
          : termsAndConditionsHindi,
      printTermsAndConditions:
          hasForeignTerms ? false : printTermsAndConditions,
      customerDeclaration: hasForeignDeclaration
          ? defaults.customerDeclaration
          : customerDeclaration,
      customerDeclarationHindi: hasForeignDeclaration
          ? defaults.customerDeclarationHindi
          : customerDeclarationHindi,
      printCustomerDeclaration:
          hasForeignDeclaration ? false : printCustomerDeclaration,
    );
  }

  static bool _samePolicyCopy(String left, String right) {
    return left.trim().replaceAll(RegExp(r'\s+'), ' ') ==
        right.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  static bool looksLikeForeignPolicyCopy(String value) {
    final normalized = value.toLowerCase();
    const blockedTerms = [
      'metal purchase',
      'purchase policy',
      'purchase invoice',
      'purchase voucher',
      'seller declaration',
      'seller reclaim',
      'seller photo',
      'seller payable',
      'buyback',
      'payout',
      'customer sold metal',
      'sold metal',
    ];
    return blockedTerms.any(normalized.contains);
  }

  GirviInvoiceFieldSettings settingsForMetal(String metal) {
    final key = GirviBillingMetal.normalize(metal);
    return metalInvoiceSettings[key] ??
        GirviInvoiceFieldSettings.defaultFor(key);
  }

  int get visibleInvoiceFieldCount =>
      settingsForMetal(GirviBillingMetal.gold).activeFieldCount;

  int get visibleDocumentFieldCount => [
        showCustomerMobile,
        showCustomerCity,
        showLoanAmount,
        showInterestRate,
        showDuration,
        showStartDate,
        showMaturityDate,
        showMonthlyInterest,
        showTotalInterest,
        showTotalDue,
        showDisbursementDetails,
        showKycDetails,
        showKycPhoto,
        showNotes,
        printTermsAndConditions,
        printCustomerDeclaration,
        printFooterMessage,
      ].where((value) => value).length;

  GirviBillingModel withMetalSettings(
    String metal,
    GirviInvoiceFieldSettings settings,
  ) {
    final updated = Map<String, GirviInvoiceFieldSettings>.from(
      metalInvoiceSettings,
    );
    updated[GirviBillingMetal.normalize(metal)] = settings;
    return copyWith(metalInvoiceSettings: updated);
  }

  GirviBillingModel copyWith({
    String? girviPrefix,
    int? startingNumber,
    double? defaultInterestRate,
    String? interestType,
    int? gracePeriodDays,
    String? defaultDuration,
    int? reminderDays,
    int? noticeDays,
    String? termsAndConditions,
    String? termsAndConditionsHindi,
    String? customerDeclaration,
    String? customerDeclarationHindi,
    String? footerMessage,
    bool? autoPrint,
    String? selectedTemplate,
    Map<String, GirviInvoiceFieldSettings>? metalInvoiceSettings,
    bool? showMetal,
    bool? showPieces,
    bool? showGrossWeight,
    bool? showLessWeight,
    bool? showNetWeight,
    bool? showPurity,
    bool? showHuid,
    bool? showItemPhotos,
    bool? showKycDetails,
    bool? showKycPhoto,
    bool? showCustomerMobile,
    bool? showCustomerCity,
    bool? showLoanAmount,
    bool? showInterestRate,
    bool? showDuration,
    bool? showStartDate,
    bool? showMaturityDate,
    bool? showMonthlyInterest,
    bool? showTotalInterest,
    bool? showTotalDue,
    bool? showDisbursementDetails,
    bool? showNotes,
    bool? printTermsAndConditions,
    bool? printCustomerDeclaration,
    bool? printFooterMessage,
  }) {
    return GirviBillingModel(
      girviPrefix: girviPrefix ?? this.girviPrefix,
      startingNumber: startingNumber ?? this.startingNumber,
      defaultInterestRate: defaultInterestRate ?? this.defaultInterestRate,
      interestType: interestType ?? this.interestType,
      gracePeriodDays: gracePeriodDays ?? this.gracePeriodDays,
      defaultDuration: defaultDuration ?? this.defaultDuration,
      reminderDays: reminderDays ?? this.reminderDays,
      noticeDays: noticeDays ?? this.noticeDays,
      termsAndConditions: termsAndConditions ?? this.termsAndConditions,
      termsAndConditionsHindi:
          termsAndConditionsHindi ?? this.termsAndConditionsHindi,
      customerDeclaration: customerDeclaration ?? this.customerDeclaration,
      customerDeclarationHindi:
          customerDeclarationHindi ?? this.customerDeclarationHindi,
      footerMessage: footerMessage ?? this.footerMessage,
      autoPrint: autoPrint ?? this.autoPrint,
      selectedTemplate: selectedTemplate ?? this.selectedTemplate,
      metalInvoiceSettings: metalInvoiceSettings ?? this.metalInvoiceSettings,
      showMetal: showMetal ?? this.showMetal,
      showPieces: showPieces ?? this.showPieces,
      showGrossWeight: showGrossWeight ?? this.showGrossWeight,
      showLessWeight: showLessWeight ?? this.showLessWeight,
      showNetWeight: showNetWeight ?? this.showNetWeight,
      showPurity: showPurity ?? this.showPurity,
      showHuid: showHuid ?? this.showHuid,
      showItemPhotos: showItemPhotos ?? this.showItemPhotos,
      showKycDetails: showKycDetails ?? this.showKycDetails,
      showKycPhoto: showKycPhoto ?? this.showKycPhoto,
      showCustomerMobile: showCustomerMobile ?? this.showCustomerMobile,
      showCustomerCity: showCustomerCity ?? this.showCustomerCity,
      showLoanAmount: showLoanAmount ?? this.showLoanAmount,
      showInterestRate: showInterestRate ?? this.showInterestRate,
      showDuration: showDuration ?? this.showDuration,
      showStartDate: showStartDate ?? this.showStartDate,
      showMaturityDate: showMaturityDate ?? this.showMaturityDate,
      showMonthlyInterest: showMonthlyInterest ?? this.showMonthlyInterest,
      showTotalInterest: showTotalInterest ?? this.showTotalInterest,
      showTotalDue: showTotalDue ?? this.showTotalDue,
      showDisbursementDetails:
          showDisbursementDetails ?? this.showDisbursementDetails,
      showNotes: showNotes ?? this.showNotes,
      printTermsAndConditions:
          printTermsAndConditions ?? this.printTermsAndConditions,
      printCustomerDeclaration:
          printCustomerDeclaration ?? this.printCustomerDeclaration,
      printFooterMessage: printFooterMessage ?? this.printFooterMessage,
    );
  }
}
