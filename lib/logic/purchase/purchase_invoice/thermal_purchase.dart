part of '../customer_metal_purchase_invoice_service.dart';

pw.Widget _thermalHeader(
  ShopPrintDocumentProfile profile,
  CustomerMetalPurchaseInvoiceData invoice,
  DateTime invoiceDate, {
  required bool compact,
}) {
  final lines = _headerLines(profile).take(compact ? 2 : 3);
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.center,
    children: [
      if (_shopName(profile).isNotEmpty) ...[
        pw.Text(
          _shopName(profile).toUpperCase(),
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
            color: CustomerMetalPurchaseInvoiceService._ink,
            fontSize: compact ? 10.5 : 12,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 3),
      ],
      for (final line in lines)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 2),
          child: pw.Text(
            line,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              color: CustomerMetalPurchaseInvoiceService._muted,
              fontSize: compact ? 6.4 : 7.2,
            ),
          ),
        ),
      pw.SizedBox(height: 5),
      pw.Text(
        'CUSTOMER METAL PURCHASE',
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          color: CustomerMetalPurchaseInvoiceService._ink,
          fontSize: compact ? 8.2 : 9.2,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
      pw.SizedBox(height: 5),
      _thermalKeyValue(
        'Invoice',
        invoice.purchaseNo,
        compact: compact,
        strong: true,
      ),
      _thermalKeyValue(
        'Date',
        CustomerMetalPurchaseInvoiceService._dateFormat.format(invoiceDate),
        compact: compact,
      ),
    ],
  );
}

pw.Widget _thermalSeller(
  CustomerMetalPurchaseInvoiceData invoice, {
  required Map<String, PurchaseBillingModel> displaySettings,
  required bool compact,
}) {
  final settings = _settingsForInvoice(invoice, displaySettings);
  final rows = <pw.Widget>[
    if (settings.showSupplierDetails)
      _thermalKeyValue(
        'Name',
        _fallback(invoice.sellerName, 'Walk-in Seller'),
        compact: compact,
        strong: true,
      ),
    if (settings.showSupplierDetails)
      _thermalKeyValue('Mobile', invoice.sellerMobile, compact: compact),
    if (settings.showSupplierDetails)
      _thermalKeyValue(
        'Address',
        InvoiceAddressFormatter.withoutCountry(invoice.sellerAddress),
        compact: compact,
      ),
    if (settings.showPanNumber)
      _thermalKeyValue(
        'PAN/ID',
        invoice.sellerPanOrAadhaar,
        compact: compact,
      ),
  ];

  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      _thermalSectionTitle('SELLER', compact: compact),
      ...rows,
    ],
  );
}

pw.Widget _thermalItems(
  List<CustomerMetalPurchaseInvoiceLine> items, {
  required Map<String, PurchaseBillingModel> displaySettings,
  required bool compact,
}) {
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      _thermalSectionTitle('METAL ITEMS', compact: compact),
      for (final entry in items.asMap().entries)
        _thermalItem(
          entry.key + 1,
          entry.value,
          settings: _settingsForLine(entry.value, displaySettings),
          compact: compact,
        ),
    ],
  );
}

pw.Widget _thermalItem(
  int index,
  CustomerMetalPurchaseInvoiceLine item, {
  required PurchaseBillingModel settings,
  required bool compact,
}) {
  final fontSize = compact ? 6.6 : 7.5;
  return pw.Container(
    padding: pw.EdgeInsets.only(bottom: compact ? 6 : 8),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          '$index. ${item.metalName} - ${_fallback(item.description, '${item.metalName} Purchase')}',
          style: pw.TextStyle(
            color: CustomerMetalPurchaseInvoiceService._ink,
            fontSize: fontSize,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 3),
        if (settings.showGrossWeight)
          _thermalKeyValue('Gross', _weight(item.grossWeight),
              compact: compact),
        if (settings.showLessWeight)
          _thermalKeyValue('Less', _weight(item.lessWeight), compact: compact),
        if (settings.showNetWeight)
          _thermalKeyValue('Net', _weight(item.netWeight), compact: compact),
        if (settings.showPurity)
          _thermalKeyValue(
            'Purity',
            item.purity.toStringAsFixed(2),
            compact: compact,
          ),
        if (settings.showFineWeight)
          _thermalKeyValue('Fine', _weight(item.fineWeight), compact: compact),
        if (settings.showRate)
          _thermalKeyValue('Rate', _amount(item.rate), compact: compact),
        if (settings.showTotalValue)
          _thermalKeyValue(
            'Value',
            _amount(item.totalValue),
            compact: compact,
            strong: true,
          ),
      ],
    ),
  );
}

pw.Widget _thermalTotals(
  CustomerMetalPurchaseInvoiceData invoice, {
  required bool compact,
}) {
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      _thermalSectionTitle('SUMMARY', compact: compact),
      _thermalKeyValue(
        'Metal Value',
        _amount(invoice.grossPurchaseAmount),
        compact: compact,
      ),
      _thermalKeyValue(
        'Seller Payable',
        _amount(invoice.sellerPayable),
        compact: compact,
        strong: true,
      ),
      _thermalKeyValue('Cash', _amount(invoice.cashPaid), compact: compact),
      _thermalKeyValue(
        'UPI/Bank',
        _amount(invoice.upiPaid),
        compact: compact,
      ),
      _thermalKeyValue('Card', _amount(invoice.cardPaid), compact: compact),
      _thermalKeyValue(
        'Released',
        _amount(invoice.totalPaid),
        compact: compact,
        strong: true,
      ),
      _thermalKeyValue(
        _payoutStatus(invoice),
        _amount(invoice.balanceDue.abs()),
        compact: compact,
        strong: true,
      ),
    ],
  );
}

pw.Widget _thermalKeyValue(
  String label,
  String value, {
  required bool compact,
  bool strong = false,
}) {
  final clean = value.trim();
  if (clean.isEmpty) return pw.SizedBox.shrink();
  final fontSize = compact ? 6.7 : 7.6;
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 2.4),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: compact ? 45 : 58,
          child: pw.Text(
            label,
            style: pw.TextStyle(
              color: CustomerMetalPurchaseInvoiceService._muted,
              fontSize: fontSize,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        pw.Expanded(
          child: pw.Text(
            clean,
            textAlign: pw.TextAlign.right,
            style: pw.TextStyle(
              color: CustomerMetalPurchaseInvoiceService._ink,
              fontSize: fontSize,
              fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ),
      ],
    ),
  );
}

pw.Widget _thermalSectionTitle(
  String title, {
  required bool compact,
}) {
  return pw.Padding(
    padding: pw.EdgeInsets.only(bottom: compact ? 4 : 5),
    child: pw.Text(
      title,
      style: pw.TextStyle(
        color: CustomerMetalPurchaseInvoiceService._ink,
        fontSize: compact ? 7.2 : 8.2,
        fontWeight: pw.FontWeight.bold,
      ),
    ),
  );
}

pw.Widget _thermalDivider() {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 7),
    child: pw.Container(
        height: 0.6, color: CustomerMetalPurchaseInvoiceService._line),
  );
}
