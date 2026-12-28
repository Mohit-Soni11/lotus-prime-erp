import '../../../../core/formatting/invoice_address_formatter.dart';
import '../../../../core/tax/gst_jurisdiction.dart';
import '../../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import '../../domain/services/sales_invoice_tax_policy.dart';
import 'pos_invoice_print_config.dart';

/// Print the supply state independently from the recipient details. A local
/// sale can require the recipient's state even without a Place of Supply row.
class PosInvoiceSupply {
  const PosInvoiceSupply._(this.place, this.address, this.requiresAddress);

  final String place;
  final String address;
  final bool requiresAddress;

  String get addressLabel => requiresAddress ? 'Delivery Address' : 'Address';

  factory PosInvoiceSupply.fromInvoice(PosInvoiceModel invoice) {
    if (invoice.billType != BillType.gst) {
      return PosInvoiceSupply._(
          '',
          InvoiceAddressFormatter.customerAddressLines(
              invoice.printCustomerAddress),
          false);
    }
    final needsAddress = SalesInvoiceTaxPolicy.requiresRecipientDetails(
        invoice.billType,
        invoice.originalTaxableAmount ?? invoice.taxableAmount,
        invoice.customerGstin,
        requested: invoice.recipientDetailsRequested);
    final shop = GstJurisdictionResolver.firstStateCode([
      invoice.shopStateCode,
      GstJurisdictionResolver.stateCodeFromGstin(invoice.shopGstin),
      GstJurisdictionResolver.stateCodeFromAddress(invoice.shopAddress),
    ]);
    // customerStateCode is the supply state saved at checkout. Prefer it
    // over the customer's GSTIN or a subsequently edited customer address.
    final addressCode = GstJurisdictionResolver.stateCodeFromAddress(
        invoice.printCustomerAddress);
    final savedPlace = invoice.placeOfSupply.trim();
    final code = GstJurisdictionResolver.firstStateCode([
      invoice.customerStateCode,
      GstJurisdictionResolver.stateCodeFromAddress(savedPlace),
      if (RegExp(r'^\d{2}(?:\s*[-:]|$)').hasMatch(savedPlace)) savedPlace,
      GstJurisdictionResolver.stateCodeFromGstin(invoice.customerGstin),
      addressCode,
    ]);
    final state = GstJurisdictionResolver.canonicalStateName(code);
    final local = shop.isNotEmpty && shop == code && !invoice.hasIgstBreakup;
    final place = local ? '' : (state.isEmpty ? savedPlace : state);
    final address = InvoiceAddressFormatter.customerAddressLines(
      invoice.printCustomerAddress,
      stateCode:
          needsAddress ? (addressCode.isNotEmpty ? addressCode : code) : '',
    );
    return PosInvoiceSupply._(place, address, needsAddress);
  }
}

class PosInvoiceTaxDisplayPolicy {
  const PosInvoiceTaxDisplayPolicy._();

  static bool isTaxInvoice(PosInvoiceModel invoice) {
    return invoice.billType == BillType.gst;
  }

  static bool shouldShowHsnCode(
    PosInvoiceModel invoice,
    BillSettings settings,
  ) {
    return isTaxInvoice(invoice) && settings.showHsnCode;
  }

  static bool shouldShowGstBreakup(
    PosInvoiceModel invoice,
    BillSettings settings,
  ) {
    return isTaxInvoice(invoice) && settings.showGstBreakup;
  }
}
