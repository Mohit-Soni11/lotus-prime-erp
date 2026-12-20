part of '../customer_metal_purchase_invoice_service.dart';

List<pw.Widget> _thermalContent(
  ShopPrintDocumentProfile shopProfile,
  CustomerMetalPurchaseInvoiceData invoice,
  DateTime invoiceDate,
  PrintFormat format,
  Map<String, PurchaseBillingModel> displaySettings,
) {
  final compact = format == PrintFormat.thermal2inch;
  return [
    _thermalHeader(shopProfile, invoice, invoiceDate, compact: compact),
    _thermalDivider(),
    _thermalSeller(
      invoice,
      displaySettings: displaySettings,
      compact: compact,
    ),
    _thermalDivider(),
    _thermalItems(
      invoice.lineItems,
      displaySettings: displaySettings,
      compact: compact,
    ),
    _thermalDivider(),
    _thermalTotals(invoice, compact: compact),
    pw.SizedBox(height: compact ? 8 : 10),
    pw.Text(
      'Computer generated customer metal purchase invoice.',
      textAlign: pw.TextAlign.center,
      style: pw.TextStyle(
          color: CustomerMetalPurchaseInvoiceService._muted,
          fontSize: compact ? 6.8 : 7.5),
    ),
    pw.SizedBox(height: compact ? 16 : 20),
    pw.Container(height: 0.7, color: CustomerMetalPurchaseInvoiceService._ink),
    pw.SizedBox(height: 4),
    pw.Text(
      'Authorised Signatory',
      textAlign: pw.TextAlign.center,
      style: pw.TextStyle(
        color: CustomerMetalPurchaseInvoiceService._ink,
        fontSize: compact ? 7 : 8,
        fontWeight: pw.FontWeight.bold,
      ),
    ),
  ];
}

LotusPrintableDocument _printableDocument({
  required ShopPrintDocumentProfile shopProfile,
  required CustomerMetalPurchaseInvoiceData invoice,
  required DateTime invoiceDate,
  required String templateId,
  required Map<String, PurchaseBillingModel> displaySettings,
}) {
  final template = PrintTemplateRegistry.byId(templateId);
  final settings = _settingsForInvoice(invoice, displaySettings);
  return LotusPrintableDocument(
    shopProfile: shopProfile,
    template: template,
    profile: PrintTemplatePdfProfile.forTemplate(template.id),
    title: 'METAL PURCHASE INVOICE',
    subtitle: 'CUSTOMER COPY',
    documentNumberLabel: 'Invoice No',
    documentNumber: invoice.purchaseNo,
    documentDateLabel: 'Invoice Date',
    documentDate:
        CustomerMetalPurchaseInvoiceService._dateFormat.format(invoiceDate),
    badgeLabel: _payoutStatus(invoice),
    primaryPanel: _printableSellerPanel(invoice, displaySettings),
    secondaryPanel: _printableInvoicePanel(invoice, invoiceDate),
    itemTable: _printableItemTable(invoice.lineItems, displaySettings),
    settlementPanels: [
      _printablePayoutPanel(invoice),
      _printablePurchaseSummaryPanel(invoice),
    ],
    showHeaderDocumentMeta: false,
    showHeaderBadge: false,
    showShopGstin: false,
    useFallbackShopName: false,
    amountInWords: StandardAmountWords.rupees(invoice.sellerPayable),
    customerDeclaration:
        'Seller confirms the item details, valuation and payout, accepts these terms including Point 06, and takes responsibility for the information and ownership declared.',
    customerDeclarationTitle: 'SELLER ACKNOWLEDGEMENT',
    customerPhotoPath: invoice.sellerPhotoPath,
    showCustomerSignature: true,
    renderPolicySectionsAsPages: true,
    startPolicySectionsOnNewPage: true,
    showLegalSignatureFooter: false,
    policyPageChrome: true,
    policySections: _printablePolicySections(settings),
    footerMessage: _purchaseFooterMessage(settings),
  );
}

LotusPrintablePanel _printableSellerPanel(
  CustomerMetalPurchaseInvoiceData invoice,
  Map<String, PurchaseBillingModel> displaySettings,
) {
  final settings = _settingsForInvoice(invoice, displaySettings);
  return LotusPrintablePanel(
    title: 'SELLER DETAILS',
    photoPath: invoice.sellerPhotoPath,
    photoLabel: 'Customer Photo',
    details: [
      if (settings.showSupplierDetails)
        LotusPrintableDetail(
          iconKey: 'customer',
          label: 'Seller Name',
          value: _fallback(invoice.sellerName, 'Walk-in Seller'),
          highlight: true,
        ),
      if (settings.showSupplierDetails &&
          invoice.sellerMobile.trim().isNotEmpty)
        LotusPrintableDetail(
          iconKey: 'phone',
          label: 'Mobile',
          value: invoice.sellerMobile.trim(),
        ),
      if (settings.showSupplierDetails &&
          InvoiceAddressFormatter.withoutCountry(invoice.sellerAddress)
              .isNotEmpty)
        LotusPrintableDetail(
          iconKey: 'location',
          label: 'Address',
          value: InvoiceAddressFormatter.withoutCountry(invoice.sellerAddress),
          multiline: true,
        ),
      if (settings.showPanNumber &&
          invoice.sellerPanOrAadhaar.trim().isNotEmpty)
        LotusPrintableDetail(
          iconKey: 'gst',
          label: 'PAN / ID',
          value: invoice.sellerPanOrAadhaar.trim(),
        ),
    ],
  );
}

LotusPrintablePanel _printableInvoicePanel(
  CustomerMetalPurchaseInvoiceData invoice,
  DateTime invoiceDate,
) {
  return LotusPrintablePanel(
    title: 'INVOICE DETAILS',
    details: [
      LotusPrintableDetail(
        iconKey: 'invoice',
        label: 'Invoice No',
        value: invoice.purchaseNo,
        highlight: true,
      ),
      LotusPrintableDetail(
        iconKey: 'calendar',
        label: 'Date',
        value:
            CustomerMetalPurchaseInvoiceService._dateFormat.format(invoiceDate),
      ),
      const LotusPrintableDetail(
        iconKey: 'items',
        label: 'Type',
        value: 'Customer Sold Metal',
      ),
      if (invoice.payoutCommitmentDate != null)
        LotusPrintableDetail(
          iconKey: 'calendar',
          label: 'Commitment',
          value: PurchaseEntryController.formatDisplayDate(
            invoice.payoutCommitmentDate!,
          ),
        ),
    ],
  );
}

List<LotusPrintablePolicySection> _printablePolicySections(
  PurchaseBillingModel settings,
) {
  final usesConsolidatedGoldSilverPolicy =
      (settings.metal == 'gold' || settings.metal == 'silver') &&
          settings.printTermsAndConditions &&
          settings.termsAndConditions.trim() ==
              PurchaseBillingModel.goldSilverPurchaseTermsAndConditions;
  if (usesConsolidatedGoldSilverPolicy) {
    return [
      LotusPrintablePolicySection(
        title: 'PURCHASE POLICY',
        hindiTitle: 'PURCHASE POLICY',
        body: settings.termsAndConditions.trim(),
        inlineHindiClauseTitle: true,
      ),
    ];
  }

  final sellerDeclaration = _sellerDeclarationText(settings);
  return [
    if (settings.printSellerDeclaration && sellerDeclaration.isNotEmpty)
      LotusPrintablePolicySection(
        title: 'Seller Declaration',
        body: sellerDeclaration,
      ),
    if (settings.printTermsAndConditions &&
        settings.termsAndConditions.trim().isNotEmpty)
      LotusPrintablePolicySection(
        title: 'PURCHASE POLICY',
        hindiTitle: 'PURCHASE POLICY',
        body: settings.termsAndConditions.trim(),
        inlineHindiClauseTitle: true,
      ),
    if (settings.printBuybackPolicy &&
        settings.buybackPolicyText.trim().isNotEmpty)
      LotusPrintablePolicySection(
        title: 'Payout Policy',
        body: settings.buybackPolicyText.trim(),
      ),
    if (settings.printReturnPolicy &&
        settings.returnPolicyText.trim().isNotEmpty)
      LotusPrintablePolicySection(
        title: 'Seller Reclaim Policy',
        body: settings.returnPolicyText.trim(),
      ),
  ];
}

LotusPrintableTable _printableItemTable(
  List<CustomerMetalPurchaseInvoiceLine> items,
  Map<String, PurchaseBillingModel> displaySettings,
) {
  final columns = _visibleColumns(items, displaySettings);
  return LotusPrintableTable(
    title: 'PURCHASE DETAILS',
    headers: columns.map((column) => column.label).toList(growable: false),
    rows: [
      for (final entry in items.asMap().entries)
        [
          for (final column in columns)
            _columnValue(column, entry.value, entry.key + 1),
        ],
    ],
  );
}

LotusPrintablePanel _printablePayoutPanel(
  CustomerMetalPurchaseInvoiceData invoice,
) {
  return LotusPrintablePanel(
    title: 'PAYOUT DETAILS',
    details: [
      if (invoice.cashPaid > 0.005)
        LotusPrintableDetail(
          iconKey: 'payment',
          label: 'Cash Paid',
          value: _amount(invoice.cashPaid),
        ),
      if (invoice.upiPaid > 0.005)
        LotusPrintableDetail(
          iconKey: 'payment',
          label: 'UPI / Bank Paid',
          value: _amount(invoice.upiPaid),
        ),
      if (invoice.cardPaid > 0.005)
        LotusPrintableDetail(
          iconKey: 'payment',
          label: 'Card Paid',
          value: _amount(invoice.cardPaid),
        ),
      LotusPrintableDetail(
        iconKey: 'amount',
        label: 'Total Paid',
        value: _amount(invoice.totalPaid),
        highlight: true,
      ),
    ],
  );
}

LotusPrintablePanel _printablePurchaseSummaryPanel(
  CustomerMetalPurchaseInvoiceData invoice,
) {
  return LotusPrintablePanel(
    title: 'PURCHASE SUMMARY',
    details: [
      LotusPrintableDetail(
        iconKey: 'amount',
        label: 'Assessed Value',
        value: _amount(invoice.grossPurchaseAmount),
      ),
      LotusPrintableDetail(
        iconKey: 'amount',
        label: 'Seller Payable',
        value: _amount(invoice.sellerPayable),
        highlight: true,
      ),
      if (invoice.hasPendingSellerPayout)
        LotusPrintableDetail(
          iconKey: 'amount',
          label: 'Balance Due',
          value: _amount(invoice.balanceDue),
          highlight: true,
        ),
      if (invoice.hasSellerPayoutExcess)
        LotusPrintableDetail(
          iconKey: 'amount',
          label: 'Payout Excess',
          value: _amount(invoice.balanceDue.abs()),
          highlight: true,
        ),
    ],
  );
}

List<_PurchaseInvoiceColumn> _visibleColumns(
  List<CustomerMetalPurchaseInvoiceLine> items,
  Map<String, PurchaseBillingModel> displaySettings,
) {
  bool visible(bool Function(PurchaseBillingModel settings) test) {
    return items.any((item) => test(_settingsForLine(item, displaySettings)));
  }

  return [
    const _PurchaseInvoiceColumn(
      key: 'index',
      label: 'S. No.',
      width: 0.45,
    ),
    const _PurchaseInvoiceColumn(
      key: 'metal',
      label: 'Metal',
      width: 0.85,
      alignRight: false,
    ),
    const _PurchaseInvoiceColumn(
      key: 'description',
      label: 'Description',
      width: 2.15,
      alignRight: false,
    ),
    if (visible((settings) => settings.showGrossWeight))
      const _PurchaseInvoiceColumn(key: 'gross', label: 'Gross', width: 0.95),
    if (visible((settings) => settings.showLessWeight))
      const _PurchaseInvoiceColumn(key: 'less', label: 'Less', width: 0.95),
    if (visible((settings) => settings.showNetWeight))
      const _PurchaseInvoiceColumn(key: 'net', label: 'Net', width: 0.95),
    if (visible((settings) => settings.showPurity))
      const _PurchaseInvoiceColumn(
        key: 'purity',
        label: 'Purity',
        width: 0.9,
      ),
    if (visible((settings) => settings.showFineWeight))
      const _PurchaseInvoiceColumn(key: 'fine', label: 'Fine', width: 0.95),
    if (visible((settings) => settings.showRate))
      const _PurchaseInvoiceColumn(key: 'rate', label: 'Rate', width: 1.05),
    if (visible((settings) => settings.showTotalValue))
      const _PurchaseInvoiceColumn(key: 'value', label: 'Value', width: 1.15),
  ];
}

String _columnValue(
  _PurchaseInvoiceColumn column,
  CustomerMetalPurchaseInvoiceLine item,
  int rowNumber,
) {
  switch (column.key) {
    case 'index':
      return '$rowNumber';
    case 'metal':
      return item.metalName;
    case 'description':
      return _fallback(item.description, '${item.metalName} Purchase');
    case 'gross':
      return _weight(item.grossWeight);
    case 'less':
      return _weight(item.lessWeight);
    case 'net':
      return _weight(item.netWeight);
    case 'purity':
      return item.purity.toStringAsFixed(2);
    case 'fine':
      return _weight(item.fineWeight);
    case 'rate':
      return _plainAmount(item.rate);
    case 'value':
      return _plainAmount(item.totalValue);
  }
  return '';
}
