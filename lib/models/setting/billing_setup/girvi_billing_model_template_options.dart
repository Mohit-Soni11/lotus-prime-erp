part of 'girvi_billing_model.dart';

class GirviBillingTemplateOptions {
  GirviBillingTemplateOptions._();

  static String encode(GirviBillingModel model) {
    final metals = <String, Object>{
      for (final metal in GirviBillingMetal.supported)
        metal: model.settingsForMetal(metal).toJson(),
    };
    if (model.metalInvoiceSettings.containsKey(GirviBillingMetal.other)) {
      metals[GirviBillingMetal.other] =
          model.settingsForMetal(GirviBillingMetal.other).toJson();
    }

    return jsonEncode({
      'version': 5,
      'template': model.selectedTemplate,
      'metals': metals,
      'document': {
        'customerMobile': model.showCustomerMobile,
        'customerCity': model.showCustomerCity,
        'loanAmount': model.showLoanAmount,
        'interestRate': model.showInterestRate,
        'duration': model.showDuration,
        'startDate': model.showStartDate,
        'maturityDate': model.showMaturityDate,
        'monthlyInterest': model.showMonthlyInterest,
        'totalInterest': model.showTotalInterest,
        'totalDue': model.showTotalDue,
        'disbursementDetails': model.showDisbursementDetails,
        'kycDetails': model.showKycDetails,
        'kycPhoto': model.showKycPhoto,
        'notes': model.showNotes,
        'printTerms': model.printTermsAndConditions,
        'printDeclaration': model.printCustomerDeclaration,
        'printFooter': model.printFooterMessage,
      },
      'invoice': {
        'metal': model.showMetal,
        'pieces': model.showPieces,
        'grossWeight': model.showGrossWeight,
        'lessWeight': model.showLessWeight,
        'netWeight': model.showNetWeight,
        'purity': model.showPurity,
        'huid': model.showHuid,
        'itemPhotos': model.showItemPhotos,
        'kycDetails': model.showKycDetails,
        'disbursementDetails': model.showDisbursementDetails,
        'printTerms': model.printTermsAndConditions,
        'printDeclaration': model.printCustomerDeclaration,
        'printFooter': model.printFooterMessage,
      },
    });
  }

  static GirviBillingModel apply(
    GirviBillingModel base,
    String storedValue,
  ) {
    if (!storedValue.trimLeft().startsWith('{')) {
      return base.copyWith(selectedTemplate: storedValue);
    }

    try {
      final decoded = jsonDecode(storedValue);
      if (decoded is! Map<String, dynamic>) return base;
      final invoice = decoded['invoice'];
      final document = decoded['document'];
      final version =
          decoded['version'] is num ? (decoded['version'] as num).toInt() : 0;

      bool readLegacy(String key, bool fallback) {
        if (invoice is! Map<String, dynamic>) return fallback;
        final value = invoice[key];
        return value is bool ? value : fallback;
      }

      bool readDocument(String key, bool fallback) {
        if (document is! Map<String, dynamic>) return fallback;
        final value = document[key];
        return value is bool ? value : fallback;
      }

      var legacyApplied = base.copyWith(
        selectedTemplate:
            decoded['template']?.toString() ?? base.selectedTemplate,
        showMetal: readLegacy('metal', base.showMetal),
        showPieces: readLegacy('pieces', base.showPieces),
        showGrossWeight: readLegacy('grossWeight', base.showGrossWeight),
        showLessWeight: readLegacy('lessWeight', base.showLessWeight),
        showNetWeight: readLegacy('netWeight', base.showNetWeight),
        showPurity: readLegacy('purity', base.showPurity),
        showHuid: readLegacy('huid', base.showHuid),
        showItemPhotos: readLegacy('itemPhotos', base.showItemPhotos),
        showKycDetails: readDocument(
          'kycDetails',
          readLegacy('kycDetails', base.showKycDetails),
        ),
        showKycPhoto: readDocument('kycPhoto', base.showKycPhoto),
        showCustomerMobile:
            readDocument('customerMobile', base.showCustomerMobile),
        showCustomerCity: readDocument('customerCity', base.showCustomerCity),
        showLoanAmount: readDocument('loanAmount', base.showLoanAmount),
        showInterestRate: readDocument('interestRate', base.showInterestRate),
        showDuration: readDocument('duration', base.showDuration),
        showStartDate: readDocument('startDate', base.showStartDate),
        showMaturityDate: readDocument('maturityDate', base.showMaturityDate),
        showMonthlyInterest:
            readDocument('monthlyInterest', base.showMonthlyInterest),
        showTotalInterest:
            readDocument('totalInterest', base.showTotalInterest),
        showTotalDue: readDocument('totalDue', base.showTotalDue),
        showDisbursementDetails: readDocument(
          'disbursementDetails',
          readLegacy(
            'disbursementDetails',
            base.showDisbursementDetails,
          ),
        ),
        showNotes: readDocument('notes', base.showNotes),
        printTermsAndConditions: readDocument(
          'printTerms',
          readLegacy('printTerms', base.printTermsAndConditions),
        ),
        printCustomerDeclaration: readDocument(
          'printDeclaration',
          readLegacy(
            'printDeclaration',
            base.printCustomerDeclaration,
          ),
        ),
        printFooterMessage: readDocument(
          'printFooter',
          readLegacy('printFooter', base.printFooterMessage),
        ),
      );
      if (version < 5 &&
          legacyApplied.printCustomerDeclaration &&
          _usesDefaultDeclarationCopy(legacyApplied)) {
        legacyApplied = legacyApplied.copyWith(printCustomerDeclaration: false);
      }

      final storedMetals = decoded['metals'];
      if (storedMetals is! Map) {
        final migrated = <String, GirviInvoiceFieldSettings>{
          for (final metal in GirviBillingMetal.supported)
            metal: GirviInvoiceFieldSettings.defaultFor(metal).copyWith(
              showMetal: legacyApplied.showMetal,
              showPieces: legacyApplied.showPieces,
              showHuid: legacyApplied.showHuid,
              showPurity: legacyApplied.showPurity,
              showGrossWeight: legacyApplied.showGrossWeight,
              showLessWeight: legacyApplied.showLessWeight,
              showNetWeight: legacyApplied.showNetWeight,
              showItemPhotos: legacyApplied.showItemPhotos,
            ),
        };
        return legacyApplied.copyWith(metalInvoiceSettings: migrated);
      }

      final metalSettings = <String, GirviInvoiceFieldSettings>{};
      for (final entry in storedMetals.entries) {
        final metal = GirviBillingMetal.normalize(entry.key.toString());
        metalSettings[metal] = GirviInvoiceFieldSettings.fromJson(
          entry.value,
          fallback: GirviInvoiceFieldSettings.defaultFor(metal),
        );
      }
      return legacyApplied.copyWith(
        metalInvoiceSettings: metalSettings,
      );
    } catch (_) {
      return base;
    }
  }

  static bool _usesDefaultDeclarationCopy(GirviBillingModel model) {
    final defaults = GirviBillingModel.defaults;
    return _samePolicyCopy(
          model.customerDeclaration,
          defaults.customerDeclaration,
        ) &&
        _samePolicyCopy(
          model.customerDeclarationHindi,
          defaults.customerDeclarationHindi,
        );
  }

  static bool _samePolicyCopy(String left, String right) {
    return left.trim().replaceAll(RegExp(r'\s+'), ' ') ==
        right.trim().replaceAll(RegExp(r'\s+'), ' ');
  }
}
