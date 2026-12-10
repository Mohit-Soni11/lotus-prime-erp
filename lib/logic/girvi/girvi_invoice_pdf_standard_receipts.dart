part of 'girvi_invoice_pdf_service.dart';

void _appendStandardLifecycleReceiptPages({
  required pw.Document pdf,
  required GirviInvoiceDraft draft,
  required PrintTemplatePdfProfile profile,
  required bool duplicateCopy,
  required ShopPrintDocumentProfile shopProfile,
  required LotusPdfTextRenderer textRenderer,
  required GirviBillingModel settings,
}) {
  final summary = GirviReceiptFinancialSummary.fromDraft(draft);
  final interestPayments = summary.interestEntries
      .where((entry) => !GirviReceiptFinancialSummary.isSettlementEntry(entry))
      .toList(growable: false);
  if (interestPayments.isNotEmpty) {
    _addStandardGirviReceiptPage(
      pdf,
      _standardInterestReceipt(
          draft, summary, interestPayments, profile, shopProfile),
      duplicateCopy,
      textRenderer,
    );
  }
  if (draft.isReleaseReceipt) {
    _addStandardGirviReceiptPage(
      pdf,
      _standardReleaseReceipt(draft, summary, profile, shopProfile, settings),
      duplicateCopy,
      textRenderer,
    );
  }
}

void _addStandardGirviReceiptPage(
  pw.Document pdf,
  LotusPrintableDocument document,
  bool duplicateCopy,
  LotusPdfTextRenderer textRenderer,
) {
  pdf.addPage(
    pw.MultiPage(
      pageTheme: const pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.fromLTRB(24, 24, 24, 22),
      ),
      build: (_) => LotusPrintTemplateRendererRegistry.buildA4(
        templateId: PrintTemplateRegistry.lotusStandard.id,
        context: LotusPrintTemplateRenderContext(
          document: document,
          textRenderer: textRenderer,
        ),
        isDuplicateCopy: duplicateCopy,
      ),
    ),
  );
}

LotusPrintableDocument _standardInterestReceipt(
  GirviInvoiceDraft draft,
  GirviReceiptFinancialSummary summary,
  List<GirviInvoiceLedgerEntry> payments,
  PrintTemplatePdfProfile profile,
  ShopPrintDocumentProfile shopProfile,
) {
  final lastPayment = payments.reduce(
      (latest, entry) => entry.date.isAfter(latest.date) ? entry : latest);
  final adjustmentsThroughReceipt = draft.interestAdjustments
      .where((adjustment) => !adjustment.date.isAfter(lastPayment.date))
      .toList(growable: false);
  final quote = GirviInterestCalculator.quoteAt(
    principal: draft.interestPrincipal ?? draft.loanAmount,
    monthlyRatePercent: draft.interestRate,
    startDate: draft.startDate,
    asOf: lastPayment.date,
    adjustments: adjustmentsThroughReceipt,
  );
  final interestOutstandingAtReceipt = adjustmentsThroughReceipt.isEmpty
      ? (quote.grossInterest - summary.priorInterest)
          .clamp(0.0, double.infinity)
          .toDouble()
      : quote.interestOutstanding;
  return LotusPrintableDocument(
    shopProfile: shopProfile,
    template: PrintTemplateRegistry.lotusStandard,
    profile: profile,
    title: 'INTEREST RECEIPT',
    subtitle: 'Interest calculation, collections and account balance',
    documentNumberLabel: 'Invoice No.',
    documentNumber: draft.ticketNo,
    documentDateLabel: '',
    documentDate: '',
    badgeLabel: '',
    primaryPanel: LotusPrintablePanel(
      title: 'RECEIPT DETAILS',
      details: [
        LotusPrintableDetail(
            iconKey: 'invoice', label: 'Invoice No.', value: draft.ticketNo),
        LotusPrintableDetail(
            iconKey: 'customer',
            label: 'Customer Name',
            value: draft.customerName),
        LotusPrintableDetail(
            iconKey: 'calendar',
            label: 'Start Date',
            value: GirviInvoicePdfService._dateFormat.format(draft.startDate)),
        LotusPrintableDetail(
            iconKey: 'calendar',
            label: 'Maturity Date',
            value:
                GirviInvoicePdfService._dateFormat.format(draft.maturityDate)),
      ],
    ),
    secondaryPanel: const LotusPrintablePanel(title: '', details: []),
    preItemTables: [
      if (quote.interestType == GirviInterestCalculationType.compound)
        _standardCompoundInterestTable(draft, quote),
    ],
    itemTable: LotusPrintableTable(
      title: 'INTEREST RECEIPT - PAYMENT DETAILS',
      headers: const [
        'S.No.',
        'Interest Period',
        'Months',
        'Paid On',
        'Mode',
        'Interest',
        'Amount'
      ],
      rows: [
        for (var index = 0; index < payments.length; index++)
          [
            '${index + 1}',
            _receiptInterestPeriod(payments[index]),
            payments[index].monthsCovered?.toString() ?? '--',
            GirviInvoicePdfService._dateFormat.format(payments[index].date),
            payments[index].modeLabel,
            GirviInvoicePdfService._formatAmount(
                GirviReceiptFinancialSummary.interestFromEntry(
                    payments[index])),
            GirviInvoicePdfService._formatAmount(payments[index].amount),
          ],
      ],
    ),
    settlementPanels: [
      LotusPrintablePanel(title: 'INTEREST CALCULATION', details: [
        LotusPrintableDetail(
            iconKey: 'calendar',
            label: 'Calculated From',
            value: GirviInvoicePdfService._dateFormat.format(draft.startDate)),
        LotusPrintableDetail(
            iconKey: 'calendar',
            label: 'Calculated To',
            value: GirviInvoicePdfService._dateFormat.format(lastPayment.date)),
        LotusPrintableDetail(
            iconKey: 'calendar',
            label: 'Chargeable Months',
            value: '${quote.chargeableMonths}'),
        LotusPrintableDetail(
            iconKey: 'amount',
            label: 'Monthly Interest Rate',
            value: '${draft.interestRate.toStringAsFixed(2)}%'),
        _receiptDetail('Total Interest Calculated', quote.grossInterest,
            highlight: true),
      ]),
      LotusPrintablePanel(title: 'PAYMENT SUMMARY', details: [
        _receiptDetail('Interest Received', summary.priorInterest),
        if (summary.priorPrincipal > 0)
          _receiptDetail('Principal Adjusted', summary.priorPrincipal),
        _receiptDetail('Total Payment Received', summary.previouslyCollected,
            highlight: true),
        _receiptDetail('Interest Outstanding', interestOutstandingAtReceipt),
        if (lastPayment.balanceAfter > 0)
          _receiptDetail('Principal Outstanding', lastPayment.balanceAfter)
        else if (!draft.isReleaseReceipt && draft.principalOutstanding != null)
          _receiptDetail('Principal Outstanding', draft.principalOutstanding!),
      ]),
    ],
    policySections: const [],
    footerMessage: '',
    customerDeclaration: '',
    showHeaderDocumentMeta: false,
    showHeaderBadge: false,
    showShopHeader: false,
    showFooter: false,
  );
}

LotusPrintableTable _standardCompoundInterestTable(
  GirviInvoiceDraft draft,
  GirviInterestQuote quote,
) =>
    LotusPrintableTable(
      title: 'COMPOUND INTEREST CALCULATION',
      headers: const [
        'Period',
        'Opening Amount',
        'Monthly Rate',
        'Interest / Month',
        'Months',
        'Period Interest',
        'Closing Amount',
      ],
      rows: [
        for (final line in quote.cycles)
          [
            _standardCompoundPeriodLabel(draft, line),
            GirviInvoicePdfService._formatAmount(line.principalBase),
            '${_ratePercentLabel(line.monthlyRatePercent)} monthly',
            GirviInvoicePdfService._formatAmount(line.monthlyInterest),
            '${line.months}',
            GirviInvoicePdfService._formatAmount(line.interestAmount),
            GirviInvoicePdfService._formatAmount(line.grossClosingAmount),
          ],
      ],
    );

String _standardCompoundPeriodLabel(
  GirviInvoiceDraft draft,
  GirviInterestBreakdownLine line,
) {
  final period = GirviInterestPeriodText.forBreakdownLine(
    loanStartDate: draft.startDate,
    line: line,
  );
  return 'Year ${line.cycleNumber}\n${period.monthRangeLabel}';
}

String _receiptInterestPeriod(GirviInvoiceLedgerEntry entry) {
  final from = entry.interestFromDate;
  final to = entry.interestToDate;
  if (from == null || to == null) return 'Not recorded';
  final format = GirviInvoicePdfService._dateFormat;
  return '${format.format(from)} to ${format.format(to)}';
}

LotusPrintableDocument _standardReleaseReceipt(
  GirviInvoiceDraft draft,
  GirviReceiptFinancialSummary summary,
  PrintTemplatePdfProfile profile,
  ShopPrintDocumentProfile shopProfile,
  GirviBillingModel settings,
) {
  final releaseTotal = draft.releaseTotalAmount ??
      summary.collectedAtSettlement +
          (draft.releasePenalty ?? 0) -
          summary.discount;
  final penalty = draft.releasePenalty ?? 0;
  final interestAlreadyDiscounted = summary.discount > 0 &&
      (releaseTotal -
                  (summary.settlementPrincipal +
                      summary.settlementInterest +
                      penalty))
              .abs() <
          0.01;
  final interestCharges = summary.settlementInterest +
      (interestAlreadyDiscounted ? summary.discount : 0);
  final settlementAdjustment = releaseTotal -
      (summary.settlementPrincipal +
          interestCharges +
          penalty -
          summary.discount);
  return _standardGirviReceipt(
    draft: draft,
    profile: profile,
    shopProfile: shopProfile,
    settings: settings,
    receiptDate: draft.releaseDate ?? draft.createdAt,
    table: LotusPrintableTable(
      title: 'RELEASE RECEIPT - JEWELLERY DETAILS',
      headers: const [
        'S.No.',
        'Item Description',
        'Metal',
        'Purity',
        'Gross Wt.',
        'Net Wt.'
      ],
      rows: [
        for (final item in draft.items)
          [
            '${item.serialNo}',
            item.description,
            item.metal,
            item.purity,
            '${item.grossWeight.toStringAsFixed(3)} g',
            '${item.netWeight.toStringAsFixed(3)} g',
          ],
      ],
    ),
    panels: [
      LotusPrintablePanel(title: 'SETTLEMENT DETAILS', details: [
        _receiptDetail('Principal Received', summary.settlementPrincipal),
        _receiptDetail('Interest Charges', interestCharges),
        if ((draft.releasePenalty ?? 0) > 0)
          _receiptDetail('Other Charges', draft.releasePenalty!),
        if (summary.discount > 0) _receiptDetail('Discount', -summary.discount),
        if (settlementAdjustment.abs() >= 0.01)
          _receiptDetail('Settlement Adjustment', settlementAdjustment),
        _receiptDetail('Total Received', releaseTotal, highlight: true),
        if (summary.settlementModes.isNotEmpty)
          LotusPrintableDetail(
              iconKey: 'payment',
              label: 'Payment Mode',
              value: summary.settlementModes),
      ]),
      LotusPrintablePanel(title: 'RELEASE SUMMARY', details: [
        LotusPrintableDetail(
            iconKey: 'status',
            label: 'Status',
            value:
                draft.deliveredAt == null ? 'Ready for Delivery' : 'Delivered'),
        if (draft.releaseDate != null)
          LotusPrintableDetail(
              iconKey: 'calendar',
              label: 'Release Date',
              value: GirviInvoicePdfService._dateFormat
                  .format(draft.releaseDate!)),
        if (draft.deliveredAt != null)
          LotusPrintableDetail(
              iconKey: 'calendar',
              label: 'Delivered On',
              value: GirviInvoicePdfService._dateFormat
                  .format(draft.deliveredAt!)),
      ]),
    ],
    acknowledgement: draft.deliveredAt == null
        ? 'The loan is settled and the pledged jewellery is ready for delivery.'
        : 'Customer acknowledges receipt of the released jewellery after verifying its details and condition.',
  );
}

LotusPrintableDetail _receiptDetail(String label, double amount,
        {bool highlight = false}) =>
    LotusPrintableDetail(
      iconKey: 'amount',
      label: label,
      value: GirviInvoicePdfService._formatAmount(amount),
      highlight: highlight,
    );

LotusPrintableDocument _standardGirviReceipt({
  required GirviInvoiceDraft draft,
  required PrintTemplatePdfProfile profile,
  required ShopPrintDocumentProfile shopProfile,
  required GirviBillingModel settings,
  required DateTime receiptDate,
  required LotusPrintableTable table,
  required List<LotusPrintablePanel> panels,
  required String acknowledgement,
}) {
  final policySettings = settings.withGirviSafePolicyCopy();
  return LotusPrintableDocument(
    shopProfile: shopProfile,
    template: PrintTemplateRegistry.lotusStandard,
    profile: profile,
    title: 'GIRVI INVOICE',
    subtitle: 'CUSTOMER COPY',
    documentNumberLabel: 'Invoice No.',
    documentNumber: draft.ticketNo,
    documentDateLabel: '',
    documentDate: '',
    badgeLabel: '',
    primaryPanel:
        GirviInvoicePdfService._printableCustomerPanel(draft, settings),
    secondaryPanel: LotusPrintablePanel(title: 'LOAN DETAILS', details: [
      LotusPrintableDetail(
          iconKey: 'invoice',
          label: 'Invoice No.',
          value: draft.ticketNo,
          highlight: true),
      LotusPrintableDetail(
          iconKey: 'calendar',
          label: 'Receipt Date',
          value: GirviInvoicePdfService._dateFormat.format(receiptDate)),
      LotusPrintableDetail(
          iconKey: 'calendar',
          label: 'Start Date',
          value: GirviInvoicePdfService._dateFormat.format(draft.startDate)),
      LotusPrintableDetail(
          iconKey: 'calendar',
          label: 'Maturity Date',
          value: GirviInvoicePdfService._dateFormat.format(draft.maturityDate)),
      LotusPrintableDetail(
          iconKey: 'amount',
          label: 'Monthly Interest Rate',
          value: '${draft.interestRate.toStringAsFixed(2)}%'),
    ]),
    itemTable: table,
    settlementPanels: panels,
    policySections: const [],
    footerMessage: GirviInvoicePdfService._firstPageFooterMessage(
        policySettings, shopProfile),
    customerDeclaration: acknowledgement,
    customerDeclarationTitle: 'CUSTOMER ACKNOWLEDGEMENT',
    showHeaderDocumentMeta: false,
    showHeaderBadge: false,
    useFallbackShopName: false,
    showCustomerSignature: true,
    renderPolicySectionsAsPages: true,
    startPolicySectionsOnNewPage: true,
    showLegalSignatureFooter:
        GirviInvoicePdfService._showGirviLegalFooter(policySettings),
    policyPageChrome: profile.isStandard,
  );
}
