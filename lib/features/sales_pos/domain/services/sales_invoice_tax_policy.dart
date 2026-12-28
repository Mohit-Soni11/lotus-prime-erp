import '../../../../core/tax/gst_jurisdiction.dart';
import '../../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';

class SalesInvoiceTaxPolicy {
  const SalesInvoiceTaxPolicy._();

  static const BillType defaultBillType = BillType.normal;
  static const GstPricingMode defaultGstPricingMode = GstPricingMode.exclusive;

  static bool appliesGst(BillType billType) => billType == BillType.gst;

  static bool requiresRecipientDetails(
          BillType type, double taxableAmount, String gstin,
          {bool requested = false}) =>
      appliesGst(type) &&
      gstin.trim().isEmpty &&
      (requested || (taxableAmount * 100).round() >= 5000000);

  static String? recipientIssue({
    required BillType type,
    required double taxableAmount,
    required String gstin,
    required String name,
    required String address,
    bool requested = false,
  }) {
    if (appliesGst(type) &&
        gstin.trim().isNotEmpty &&
        !GstJurisdictionResolver.validateGstin(gstin).isValidFormat) {
      return 'Enter a valid GSTIN or clear it for an unregistered customer.';
    }
    if (!requiresRecipientDetails(type, taxableAmount, gstin,
        requested: requested)) {
      return null;
    }
    final reason = requested
        ? 'to include the requested GST details'
        : 'for a GST sale of Rs. 50,000 or more';
    if (name.trim().isEmpty ||
        RegExp(r'^walk[ -]?in( customer)?$', caseSensitive: false)
            .hasMatch(name.trim())) {
      return 'Enter the customer name $reason.';
    }
    final state = GstJurisdictionResolver.stateCodeFromAddress(address);
    final location = address
        .trim()
        .replaceFirst(RegExp(r'[ ,\-]+\d{3}\s?\d{3}$'), '')
        .trim();
    if (state.isEmpty ||
        location.toLowerCase() ==
            GstJurisdictionResolver.canonicalStateName(state).toLowerCase()) {
      return 'Enter the customer delivery address including the state $reason.';
    }
    return null;
  }

  static BillType billTypeFromStorage(String value) {
    final normalized = value.trim().toUpperCase();
    return normalized == 'GST' ||
            normalized == 'TAX' ||
            normalized == 'TAX_INVOICE'
        ? BillType.gst
        : BillType.normal;
  }

  static String billTypeStorage(BillType billType) {
    return appliesGst(billType) ? 'GST' : 'NORMAL';
  }

  static String taxTreatmentStorage(BillType billType) {
    return appliesGst(billType) ? 'TAXABLE_SUPPLY' : 'NON_GST_SALE';
  }

  static GstPricingMode gstPricingModeFor(BillType billType) {
    return appliesGst(billType) ? defaultGstPricingMode : defaultGstPricingMode;
  }

  static SalesDocumentType documentTypeFor(BillType billType) {
    return appliesGst(billType)
        ? SalesDocumentType.taxInvoice
        : SalesDocumentType.salesInvoice;
  }

  static String title(BillType billType) {
    return appliesGst(billType) ? 'GST Invoice' : 'Normal Bill';
  }

  static String statusLabel(BillType billType) {
    return appliesGst(billType) ? 'GST ACTIVE' : 'NORMAL';
  }

  static String supportingLabel(BillType billType) {
    return appliesGst(billType) ? 'GST shown separately' : 'GST not applied';
  }
}
