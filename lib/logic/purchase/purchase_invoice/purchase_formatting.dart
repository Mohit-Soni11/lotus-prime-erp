part of '../customer_metal_purchase_invoice_service.dart';

pw.Widget _duplicateStamp(PrintFormat format) {
  final compact = format == PrintFormat.thermal2inch;
  final isThermal = format != PrintFormat.a4;
  return pw.Container(
    width: double.infinity,
    margin: pw.EdgeInsets.only(bottom: isThermal ? 6 : 10),
    padding: pw.EdgeInsets.symmetric(
      horizontal: isThermal ? 5 : 9,
      vertical: isThermal ? 3 : 5,
    ),
    decoration: pw.BoxDecoration(
      color: CustomerMetalPurchaseInvoiceService._goldSoft,
      border: pw.Border.all(
          color: CustomerMetalPurchaseInvoiceService._gold, width: 0.7),
      borderRadius: pw.BorderRadius.circular(isThermal ? 3 : 5),
    ),
    child: pw.Text(
      'DUPLICATE COPY',
      textAlign: pw.TextAlign.center,
      style: pw.TextStyle(
        color: CustomerMetalPurchaseInvoiceService._ink,
        fontSize: compact
            ? 6.8
            : isThermal
                ? 7.6
                : 10,
        fontWeight: pw.FontWeight.bold,
      ),
    ),
  );
}

List<String> _headerLines(ShopPrintDocumentProfile profile) {
  final selectedLines = profile.headerLines
      .where((line) => line.trim().isNotEmpty)
      .toList(growable: false);
  if (selectedLines.isNotEmpty) return selectedLines;

  return [
    if (profile.primaryAddress.trim().isNotEmpty) profile.primaryAddress,
    if (profile.primaryPhone.trim().isNotEmpty)
      'Mobile: ${profile.primaryPhone.trim()}',
    if (profile.valueOf('business_email').trim().isNotEmpty)
      'Email: ${profile.valueOf('business_email').trim()}',
    if (profile.gstin.trim().isNotEmpty) 'GSTIN: ${profile.gstin.trim()}',
  ];
}

Future<pw.ThemeData> _documentTheme() async {
  return LotusPdfTheme.reportTheme();
}

PdfPageFormat _pageFormatFor(PrintFormat format) {
  switch (format) {
    case PrintFormat.a4:
      return PdfPageFormat.a4;
    case PrintFormat.thermal3inch:
      return const PdfPageFormat(
        80 * PdfPageFormat.mm,
        250 * PdfPageFormat.mm,
        marginAll: 4 * PdfPageFormat.mm,
      );
    case PrintFormat.thermal2inch:
      return const PdfPageFormat(
        57 * PdfPageFormat.mm,
        250 * PdfPageFormat.mm,
        marginAll: 3 * PdfPageFormat.mm,
      );
  }
}

pw.EdgeInsets _pageMarginFor(
  PrintFormat format, {
  bool lotusStandard = false,
}) {
  switch (format) {
    case PrintFormat.a4:
      return lotusStandard
          ? const pw.EdgeInsets.fromLTRB(22, 23, 22, 23)
          : const pw.EdgeInsets.all(24);
    case PrintFormat.thermal3inch:
      return const pw.EdgeInsets.all(4 * PdfPageFormat.mm);
    case PrintFormat.thermal2inch:
      return const pw.EdgeInsets.all(3 * PdfPageFormat.mm);
  }
}

String _shopName(ShopPrintDocumentProfile profile) {
  return profile.invoiceHeaderName.trim();
}

String _fileName(CustomerMetalPurchaseInvoiceData invoice) {
  final seller = _fallback(invoice.sellerName, 'customer-metal');
  final cleanSeller = seller
      .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')
      .replaceAll(RegExp(r'-+'), '-')
      .replaceAll(RegExp(r'^-|-$'), '')
      .toLowerCase();
  return '${cleanSeller}_${invoice.purchaseNo}_invoice.pdf';
}

String _payoutStatus(CustomerMetalPurchaseInvoiceData invoice) {
  if (invoice.hasSellerPayoutExcess) return 'PAYOUT EXCESS';
  if (invoice.hasPendingSellerPayout) return 'PENDING';
  return 'SETTLED';
}

PurchaseBillingModel _settingsForInvoice(
  CustomerMetalPurchaseInvoiceData invoice,
  Map<String, PurchaseBillingModel> displaySettings,
) {
  if (invoice.lineItems.isNotEmpty) {
    return _settingsForLine(invoice.lineItems.first, displaySettings);
  }
  return PurchaseBillingModel.defaultFor('gold');
}

PurchaseBillingModel _settingsForLine(
  CustomerMetalPurchaseInvoiceLine line,
  Map<String, PurchaseBillingModel> displaySettings,
) {
  final key = _metalKeyForLine(line);
  return displaySettings[key] ?? PurchaseBillingModel.defaultFor(key);
}

String _metalKeyForLine(CustomerMetalPurchaseInvoiceLine line) {
  final key = line.metalKey.trim().toLowerCase();
  if (key.isNotEmpty) return key;
  return line.metalName.trim().toLowerCase();
}

String _amount(double value) =>
    'Rs. ${CustomerMetalPurchaseInvoiceService._amountFormat.format(value)}';

String _plainAmount(double value) =>
    CustomerMetalPurchaseInvoiceService._amountFormat.format(value);

String _weight(double value) => value.toStringAsFixed(3);

String _fallback(String value, String fallback) {
  final clean = value.trim();
  return clean.isEmpty ? fallback : clean;
}

String _sellerDeclarationText(PurchaseBillingModel settings) {
  final text = settings.sellerDeclarationText.trim();
  if (text.isEmpty || _isLegacySellerDeclaration(text)) {
    return CustomerMetalPurchaseInvoiceService._legalSellerDeclarationText;
  }
  return text;
}

bool _isLegacySellerDeclaration(String value) {
  return value.contains(
        'Seller declares that the item is his or her lawful property',
      ) ||
      value.contains(
        'I, the seller, confirm that the metal item(s) described in this purchase invoice',
      );
}

String _purchaseFooterMessage(PurchaseBillingModel settings) {
  if (!settings.printFooterMessage) return '';
  final text = settings.footerMessage.trim();
  if (text.isEmpty ||
      text.contains('Thank you for trusting us') ||
      text.startsWith(
        'Seller and business acknowledge that this purchase invoice records',
      ) ||
      text.startsWith(
        'The seller/customer confirms that all invoice terms, policies',
      )) {
    return '';
  }
  return text;
}
