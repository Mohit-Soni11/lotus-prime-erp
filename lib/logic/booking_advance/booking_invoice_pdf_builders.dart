part of 'booking_invoice_pdf_service.dart';

LotusPrintableDocument _printableDocument({
  required ShopPrintDocumentProfile shopProfile,
  required PrintTemplateDefinition template,
  required PrintTemplatePdfProfile profile,
  required List<EditableBookingAdvance> bookings,
  required Customer? customer,
  required DateTime createdAt,
  required double estimatedTotal,
  required double totalAdvance,
  required BookingInvoicePrintOptions options,
}) {
  return LotusPrintableDocument(
    shopProfile: shopProfile,
    template: template,
    profile: profile,
    title: 'BOOKING INVOICE',
    subtitle: 'CUSTOMER COPY',
    documentNumberLabel: 'Booking No',
    documentNumber: _documentNumber(bookings),
    documentDateLabel: 'Booking Date',
    documentDate: DateFormat('dd MMM yyyy').format(createdAt),
    badgeLabel: _rateTypeSummary(bookings),
    primaryPanel: _printableCustomerPanel(
      customer,
      includeAddress: options.includeCustomerAddress,
    ),
    secondaryPanel: _printableBookingPanel(bookings, createdAt),
    itemTable: _printableItemTable(bookings, options),
    settlementPanels: _printableSettlementPanels(
      bookings: bookings,
      estimatedTotal: estimatedTotal,
      totalAdvance: totalAdvance,
    ),
    policySections: options.includeTerms
        ? [
            LotusPrintablePolicySection(
              title: 'Advance Booking Policy',
              hindiTitle: 'एडवांस बुकिंग नीति',
              body: options.termsAndConditions,
              inlineHindiClauseTitle: true,
            ),
          ]
        : const [],
    footerMessage: options.includeFooterMessage ? options.footerMessage : '',
    amountInWords: StandardAmountWords.rupees(totalAdvance),
    customerDeclaration:
        'Customer confirms the booking details and accepts the applicable terms.',
    showHeaderDocumentMeta: false,
    showHeaderBadge: false,
    showShopGstin: false,
    useFallbackShopName: true,
    renderPolicySectionsAsPages: true,
    startPolicySectionsOnNewPage: true,
    showLegalSignatureFooter: false,
    policyPageChrome: true,
  );
}

LotusPrintablePanel _printableCustomerPanel(
  Customer? customer, {
  required bool includeAddress,
}) {
  return LotusPrintablePanel(
    title: 'CUSTOMER DETAILS',
    details: [
      LotusPrintableDetail(
        iconKey: 'customer',
        label: 'Customer Name',
        value: customer?.name.trim().isNotEmpty == true
            ? customer!.name.trim()
            : 'Walk-in Customer',
      ),
      if ((customer?.mobile.trim() ?? '').isNotEmpty)
        LotusPrintableDetail(
          iconKey: 'phone',
          label: 'Mobile Number',
          value: customer!.mobile.trim(),
        ),
      if (includeAddress && _customerAddress(customer) != '-')
        LotusPrintableDetail(
          iconKey: 'location',
          label: 'Address',
          value: _customerAddress(customer),
          multiline: true,
        ),
    ],
  );
}

LotusPrintablePanel _printableBookingPanel(
  List<EditableBookingAdvance> bookings,
  DateTime createdAt,
) {
  return LotusPrintablePanel(
    title: 'INVOICE DETAILS',
    details: [
      LotusPrintableDetail(
        iconKey: 'invoice',
        label: 'Invoice No.',
        value: _documentNumber(bookings),
        highlight: true,
      ),
      LotusPrintableDetail(
        iconKey: 'calendar',
        label: 'Invoice Date',
        value: DateFormat('dd MMM yyyy').format(createdAt),
      ),
      LotusPrintableDetail(
        iconKey: 'calendar',
        label: 'Delivery Date',
        value: _deliverySummary(bookings),
      ),
      LotusPrintableDetail(
        iconKey: 'status',
        label: 'Rate Type',
        value: _rateTypeSummary(bookings),
      ),
    ],
  );
}

LotusPrintableTable _printableItemTable(
  List<EditableBookingAdvance> bookings,
  BookingInvoicePrintOptions options,
) {
  final headers = <String>[
    'S.No.',
    'Item Description',
    'Metal',
    'Purity',
    'Approx. Wt.',
    'Rate Type',
  ];
  if (options.includeRateColumn) headers.add('Rate');
  headers.addAll(['Delivery Date', 'Estimate', 'Advance']);

  return LotusPrintableTable(
    title: 'BOOKING DETAILS',
    headers: headers,
    rows: [
      for (var index = 0; index < bookings.length; index++)
        _itemRow(
          index + 1,
          bookings[index],
          includeRateColumn: options.includeRateColumn,
        ),
    ],
  );
}

List<LotusPrintablePanel> _printableSettlementPanels({
  required List<EditableBookingAdvance> bookings,
  required double estimatedTotal,
  required double totalAdvance,
}) {
  final paymentCount = bookings.fold<int>(
    0,
    (count, booking) => count + booking.advances.length,
  );
  final paymentAmounts = <String, double>{};
  for (final booking in bookings) {
    for (final entry in booking.paymentAmounts.entries) {
      paymentAmounts.update(
        entry.key.toUpperCase(),
        (amount) => amount + entry.value,
        ifAbsent: () => entry.value,
      );
    }
  }
  final balanceDue = estimatedTotal - totalAdvance;
  return [
    LotusPrintablePanel(
      title: 'ADVANCE PAYMENT DETAILS',
      details: [
        if (paymentAmounts.isEmpty)
          LotusPrintableDetail(
            iconKey: 'payment',
            label: 'Advance Received',
            value: _money(totalAdvance),
            highlight: true,
          )
        else ...[
          if ((paymentAmounts['CASH'] ?? 0) > 0)
            LotusPrintableDetail(
              iconKey: 'payment',
              label: 'Cash Received',
              value: _money(paymentAmounts['CASH']!),
            ),
          if ((paymentAmounts['UPI'] ?? 0) > 0)
            LotusPrintableDetail(
              iconKey: 'payment',
              label: 'UPI Received',
              value: _money(paymentAmounts['UPI']!),
            ),
          if ((paymentAmounts['CARD'] ?? 0) > 0)
            LotusPrintableDetail(
              iconKey: 'payment',
              label: 'Card Payment Received',
              value: _money(paymentAmounts['CARD']!),
            ),
          LotusPrintableDetail(
            iconKey: 'payment',
            label: 'Total Advance Received',
            value: _money(totalAdvance),
            highlight: true,
          ),
        ],
        LotusPrintableDetail(
          iconKey: 'items',
          label: 'Payment Entries',
          value: '$paymentCount',
        ),
      ],
    ),
    LotusPrintablePanel(
      title: 'BOOKING SUMMARY',
      details: [
        LotusPrintableDetail(
          iconKey: 'amount',
          label: 'Estimated Booking Value',
          value: _money(estimatedTotal),
          highlight: true,
        ),
        LotusPrintableDetail(
          iconKey: 'payment',
          label: 'Advance Applied',
          value: _money(totalAdvance),
        ),
        LotusPrintableDetail(
          iconKey: 'amount',
          label: 'Balance Due',
          value: estimatedTotal > 0
              ? _money(balanceDue.clamp(0.0, double.infinity))
              : 'To be determined at billing',
          highlight: true,
        ),
      ],
    ),
  ];
}
