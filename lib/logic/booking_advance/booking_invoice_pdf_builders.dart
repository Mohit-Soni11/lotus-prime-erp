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

List<pw.Widget> _thermalContent({
  required String shopName,
  required List<EditableBookingAdvance> bookings,
  required Customer? customer,
  required DateTime createdAt,
  required double estimatedTotal,
  required double totalAdvance,
  required String? copyLabel,
  required BookingInvoicePrintOptions options,
  required PrintTemplatePdfProfile profile,
}) {
  return [
    if (copyLabel != null) _thermalCopyStamp(copyLabel, profile),
    pw.Center(
      child: pw.Text(
        shopName,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
      ),
    ),
    pw.SizedBox(height: 3),
    pw.Center(
      child: pw.Text(
        'BOOKING ADVANCE INVOICE',
        style: const pw.TextStyle(fontSize: 7),
      ),
    ),
    pw.Divider(),
    _thermalLine('Booking', _documentNumber(bookings)),
    _thermalLine('Booking Date', DateFormat('dd MMM yyyy').format(createdAt)),
    _thermalLine('Customer', customer?.name ?? '-'),
    _thermalLine('Mobile', customer?.mobile ?? '-'),
    if (options.includeCustomerAddress)
      _thermalLine('Address', _customerAddress(customer)),
    pw.Divider(),
    for (final booking in bookings) ...[
      _thermalBookingLine(booking, includeRate: options.includeRateColumn),
      pw.SizedBox(height: 4),
    ],
    pw.Divider(),
    _thermalLine('Estimate', _money(estimatedTotal), strong: true),
    _thermalLine('Advance', _money(totalAdvance), strong: true),
    if (options.includeTerms) ...[
      pw.Divider(),
      pw.Text(
        options.termsAndConditions,
        textAlign: pw.TextAlign.center,
        style: const pw.TextStyle(fontSize: 6),
      ),
    ],
    if (options.includeFooterMessage && options.footerMessage.trim().isNotEmpty)
      pw.Padding(
        padding: const pw.EdgeInsets.only(top: 3),
        child: pw.Text(
          options.footerMessage,
          textAlign: pw.TextAlign.center,
          style: const pw.TextStyle(fontSize: 6),
        ),
      ),
  ];
}

List<String> _itemRow(
  int serial,
  EditableBookingAdvance booking, {
  required bool includeRateColumn,
}) {
  final order = booking.order;
  return [
    serial.toString(),
    order.itemName,
    order.metalType,
    order.purity,
    '${_number(order.approxWeight)} g',
    order.bookingType,
    if (includeRateColumn) _money(order.lockedRate),
    order.deliveryDate == null
        ? '-'
        : DateFormat('dd MMM yyyy').format(order.deliveryDate!),
    _money(_estimatedTotal(order)),
    _money(_advanceTotal(booking.advances)),
  ];
}

pw.Widget _thermalBookingLine(
  EditableBookingAdvance booking, {
  required bool includeRate,
}) {
  final order = booking.order;
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        order.itemName,
        style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold),
      ),
      pw.SizedBox(height: 2),
      _thermalLine('Metal', '${order.metalType} ${order.purity}'),
      _thermalLine('Weight', '${_number(order.approxWeight)} g'),
      _thermalLine('Rate Type', order.bookingType),
      if (includeRate) _thermalLine('Rate', _money(order.lockedRate)),
      _thermalLine('Estimate', _money(_estimatedTotal(order))),
      _thermalLine('Advance', _money(_advanceTotal(booking.advances))),
    ],
  );
}

pw.Widget _thermalCopyStamp(String label, PrintTemplatePdfProfile profile) {
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 4),
    child: pw.Center(
      child: pw.Text(
        label,
        style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold),
      ),
    ),
  );
}

pw.Widget _thermalLine(String label, String value, {bool strong = false}) {
  final style = pw.TextStyle(
    fontSize: strong ? 7 : 6,
    fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.normal,
  );
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 2),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: style),
        pw.SizedBox(width: 6),
        pw.Expanded(
          child: pw.Text(
            value,
            textAlign: pw.TextAlign.right,
            style: style,
          ),
        ),
      ],
    ),
  );
}

String _documentNumber(List<EditableBookingAdvance> bookings) {
  if (bookings.length == 1) {
    return bookings.single.order.orderNo;
  }
  return '${bookings.first.order.orderNo} +${bookings.length - 1}';
}

ShopPrintDocumentProfile _effectiveShopProfile(
  ShopPrintDocumentProfile profile,
  String fallbackShopName,
) {
  if (profile.invoiceHeaderName.trim().isNotEmpty) return profile;

  final name = fallbackShopName.trim();
  if (name.isEmpty) return profile;

  return ShopPrintDocumentProfile(
    tenantId: profile.tenantId,
    logoPath: profile.logoPath,
    logoShape: profile.logoShape,
    signaturePath: profile.signaturePath,
    signatureShape: profile.signatureShape,
    fields: [
      ShopPrintDocumentField(
        id: 'shop_name',
        label: 'Shop Name',
        value: name,
        group: ShopPrintFieldGroup.identity,
      ),
      ...profile.fields,
    ],
  );
}

String _shopName(ShopPrintDocumentProfile profile, String fallbackShopName) {
  final configuredName = profile.invoiceHeaderName.trim();
  if (configuredName.isNotEmpty) return configuredName;
  final fallback = fallbackShopName.trim();
  return fallback.isEmpty ? 'Lotus ERP' : fallback;
}

String _rateTypeSummary(List<EditableBookingAdvance> bookings) {
  final hasLocked = bookings.any((booking) => booking.order.lockedRate > 0);
  final hasOpen = bookings.any((booking) => booking.order.lockedRate <= 0);
  if (hasLocked && hasOpen) return 'MIXED RATE';
  return hasLocked ? 'LOCKED RATE' : 'OPEN RATE';
}

String _deliverySummary(List<EditableBookingAdvance> bookings) {
  final dates = bookings
      .map((booking) => booking.order.deliveryDate)
      .whereType<DateTime>()
      .toList(growable: false);
  if (dates.isEmpty) return '-';
  dates.sort();
  if (dates.length == 1) return DateFormat('dd MMM yyyy').format(dates.first);
  return '${DateFormat('dd MMM yyyy').format(dates.first)} +${dates.length - 1}';
}

double _estimatedTotal(SalesOrder order) {
  if (order.lockedRate <= 0 || order.approxWeight <= 0) {
    return 0;
  }
  return order.lockedRate * order.approxWeight;
}

pw.EdgeInsets _pageMarginFor(PrintFormat format, {bool lotusStandard = false}) {
  return switch (format) {
    PrintFormat.a4 => lotusStandard
        ? const pw.EdgeInsets.fromLTRB(22, 23, 22, 23)
        : const pw.EdgeInsets.all(24),
    PrintFormat.thermal3inch => const pw.EdgeInsets.all(
        4 * PdfPageFormat.mm,
      ),
    PrintFormat.thermal2inch => const pw.EdgeInsets.all(
        3 * PdfPageFormat.mm,
      ),
  };
}

String? _copyLabel(int copyIndex, BookingInvoicePrintOptions options) {
  if (!options.includeDuplicateStamp || copyIndex == 0) return null;
  return 'DUPLICATE COPY ${copyIndex + 1}';
}

String _customerAddress(Customer? customer) {
  final address = InvoiceAddressFormatter.fromParts(
    street: customer?.addressLine1 ?? '',
    addressLine2: customer?.addressLine2 ?? '',
    city: customer?.city ?? '',
    state: customer?.state ?? '',
    pincode: customer?.pincode ?? '',
  );
  return address.isEmpty ? '-' : address;
}

double _advanceTotal(List<OrderAdvance> advances) {
  return advances.fold(0, (sum, row) => sum + row.amountPaid);
}

String _money(double value) {
  final sign = value < 0 ? '-' : '';
  final digits = value.abs().round().toString();
  if (digits.length <= 3) {
    return 'Rs $sign$digits';
  }
  final lastThree = digits.substring(digits.length - 3);
  final leading = digits.substring(0, digits.length - 3);
  final groupedLeading = leading.replaceAllMapped(
    RegExp(r'\B(?=(\d{2})+(?!\d))'),
    (_) => ',',
  );
  return 'Rs $sign$groupedLeading,$lastThree';
}

String _number(double value) {
  final rounded = value.roundToDouble();
  if ((value - rounded).abs() < 0.0001) {
    return rounded.toStringAsFixed(0);
  }
  return value
      .toStringAsFixed(3)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}
