part of 'girvi_invoice_display_editor.dart';

bool readGirviItemSetting(
  GirviInvoiceFieldSettings settings,
  String key,
) {
  switch (key) {
    case 'serial':
      return settings.showSerialNumber;
    case 'metal':
      return settings.showMetal;
    case 'item':
      return settings.showItemName;
    case 'pieces':
      return settings.showPieces;
    case 'huid':
      return settings.showHuid;
    case 'purity':
      return settings.showPurity;
    case 'gross':
      return settings.showGrossWeight;
    case 'less':
      return settings.showLessWeight;
    case 'net':
      return settings.showNetWeight;
    case 'photos':
      return settings.showItemPhotos;
    default:
      return false;
  }
}

GirviInvoiceFieldSettings writeGirviItemSetting(
  GirviInvoiceFieldSettings settings,
  String key,
  bool value,
) {
  switch (key) {
    case 'serial':
      return settings.copyWith(showSerialNumber: value);
    case 'metal':
      return settings.copyWith(showMetal: value);
    case 'item':
      return settings.copyWith(showItemName: value);
    case 'pieces':
      return settings.copyWith(showPieces: value);
    case 'huid':
      return settings.copyWith(showHuid: value);
    case 'purity':
      return settings.copyWith(showPurity: value);
    case 'gross':
      return settings.copyWith(showGrossWeight: value);
    case 'less':
      return settings.copyWith(showLessWeight: value);
    case 'net':
      return settings.copyWith(showNetWeight: value);
    case 'photos':
      return settings.copyWith(showItemPhotos: value);
    default:
      return settings;
  }
}

bool readGirviDocumentSetting(GirviBillingModel model, String key) {
  switch (key) {
    case 'customerMobile':
      return model.showCustomerMobile;
    case 'customerCity':
      return model.showCustomerCity;
    case 'loanAmount':
      return model.showLoanAmount;
    case 'interestRate':
      return model.showInterestRate;
    case 'duration':
      return model.showDuration;
    case 'startDate':
      return model.showStartDate;
    case 'maturityDate':
      return model.showMaturityDate;
    case 'monthlyInterest':
      return model.showMonthlyInterest;
    case 'totalInterest':
      return model.showTotalInterest;
    case 'totalDue':
      return model.showTotalDue;
    case 'disbursement':
      return model.showDisbursementDetails;
    case 'kycDetails':
      return model.showKycDetails;
    case 'kycPhoto':
      return model.showKycPhoto;
    case 'notes':
      return model.showNotes;
    case 'terms':
      return model.printTermsAndConditions;
    case 'declaration':
      return model.printCustomerDeclaration;
    case 'footer':
      return model.printFooterMessage;
    default:
      return false;
  }
}

GirviBillingModel writeGirviDocumentSetting(
  GirviBillingModel model,
  String key,
  bool value,
) {
  switch (key) {
    case 'customerMobile':
      return model.copyWith(showCustomerMobile: value);
    case 'customerCity':
      return model.copyWith(showCustomerCity: value);
    case 'loanAmount':
      return model.copyWith(showLoanAmount: value);
    case 'interestRate':
      return model.copyWith(showInterestRate: value);
    case 'duration':
      return model.copyWith(showDuration: value);
    case 'startDate':
      return model.copyWith(showStartDate: value);
    case 'maturityDate':
      return model.copyWith(showMaturityDate: value);
    case 'monthlyInterest':
      return model.copyWith(showMonthlyInterest: value);
    case 'totalInterest':
      return model.copyWith(showTotalInterest: value);
    case 'totalDue':
      return model.copyWith(showTotalDue: value);
    case 'disbursement':
      return model.copyWith(showDisbursementDetails: value);
    case 'kycDetails':
      return model.copyWith(showKycDetails: value);
    case 'kycPhoto':
      return model.copyWith(showKycPhoto: value);
    case 'notes':
      return model.copyWith(showNotes: value);
    case 'terms':
      return model.copyWith(printTermsAndConditions: value);
    case 'declaration':
      return model.copyWith(printCustomerDeclaration: value);
    case 'footer':
      return model.copyWith(printFooterMessage: value);
    default:
      return model;
  }
}
