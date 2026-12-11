part of 'girvi_invoice_pdf_service.dart';

void _appendStandardLifecycleReceiptPages({
  required pw.Document pdf,
  required GirviInvoiceDraft draft,
  required PrintTemplatePdfProfile profile,
  required bool duplicateCopy,
  required ShopPrintDocumentProfile shopProfile,
  required LotusPdfTextRenderer textRenderer,
  required GirviBillingModel settings,
  required bool includeWatermark,
}) {
  final summary = GirviReceiptFinancialSummary.fromDraft(draft);
  final interestPayments = summary.interestEntries
      .where((entry) => !GirviReceiptFinancialSummary.isSettlementEntry(entry))
      .toList(growable: false);
  if (interestPayments.isNotEmpty) {
    _addStandardGirviReceiptPage(
      pdf: pdf,
      document: _standardInterestReceipt(
          draft, summary, interestPayments, profile, shopProfile),
      duplicateCopy: duplicateCopy,
      textRenderer: textRenderer,
      draft: draft,
      includeWatermark: includeWatermark,
    );
  }
  if (draft.isReleaseReceipt) {
    _addStandardGirviReceiptPage(
      pdf: pdf,
      document: _standardReleaseReceipt(draft, summary, profile, shopProfile),
      duplicateCopy: duplicateCopy,
      textRenderer: textRenderer,
      draft: draft,
      includeWatermark: includeWatermark,
    );
  }
}

void _addStandardGirviReceiptPage(
    {required pw.Document pdf,
    required LotusPrintableDocument document,
    required bool duplicateCopy,
    required LotusPdfTextRenderer textRenderer,
    required GirviInvoiceDraft draft,
    required bool includeWatermark}) {
  final watermarkForeground = _girviClosureForeground(
    draft,
    includeWatermark: includeWatermark,
  );
  pdf.addPage(
    pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(24, 24, 24, 22),
        buildForeground:
            document.interestReceiptLayout || document.releaseReceiptLayout
                ? (context) => pw.Stack(
                      children: [
                        pw.Positioned.fill(
                          child: pw.Container(
                            margin: const pw.EdgeInsets.all(-12),
                            decoration: pw.BoxDecoration(
                              border: pw.Border.all(
                                color: PdfColors.black,
                                width: 0.55,
                              ),
                            ),
                          ),
                        ),
                        if (watermarkForeground != null)
                          pw.Positioned.fill(
                            child: watermarkForeground(context),
                          ),
                      ],
                    )
                : watermarkForeground,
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
  final interestOutstandingAtReceipt = draft.isReleaseReceipt
      ? 0.0
      : adjustmentsThroughReceipt.isEmpty
          ? (quote.grossInterest - summary.priorInterest)
              .clamp(0.0, double.infinity)
              .toDouble()
          : quote.interestOutstanding;
  final principalOutstandingAtReceipt = draft.isReleaseReceipt
      ? 0.0
      : lastPayment.balanceAfter > 0
          ? lastPayment.balanceAfter
          : draft.principalOutstanding ??
              (draft.loanAmount - summary.priorPrincipal)
                  .clamp(0.0, double.infinity)
                  .toDouble();
  return LotusPrintableDocument(
    shopProfile: shopProfile,
    template: PrintTemplateRegistry.lotusStandard,
    profile: profile,
    title: 'INTEREST RECEIPT',
    subtitle: '',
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
      ],
    ),
    secondaryPanel: const LotusPrintablePanel(title: '', details: []),
    preItemTables: [
      if (quote.interestType == GirviInterestCalculationType.compound)
        _standardCompoundInterestTable(draft, quote),
    ],
    itemTable: LotusPrintableTable(
      title: 'INTEREST RECEIVED - PAYMENT DETAILS',
      headers: const [
        'S.No.',
        'Interest Period',
        'Months',
        'Paid On',
        'Mode',
        'Amount Received'
      ],
      rows: [
        for (var index = 0; index < payments.length; index++)
          [
            '${index + 1}',
            _receiptInterestPeriod(payments[index]),
            payments[index].monthsCovered?.toString() ?? '--',
            GirviInvoicePdfService._dateFormat.format(payments[index].date),
            payments[index].modeLabel,
            GirviInvoicePdfService._formatAmount(payments[index].amount),
          ],
      ],
    ),
    settlementPanels: [
      LotusPrintablePanel(title: 'INTEREST SUMMARY', details: [
        _receiptDetail('Total Interest Calculated', quote.grossInterest,
            highlight: true),
        _receiptDetail('Interest Paid', summary.priorInterest),
        _receiptDetail('Interest Balance Due', interestOutstandingAtReceipt,
            danger: interestOutstandingAtReceipt > 0.005),
        _receiptDetail(
          'Principal Due',
          principalOutstandingAtReceipt,
          danger: principalOutstandingAtReceipt > 0.005,
        ),
      ]),
    ],
    policySections: const [],
    footerMessage: '',
    customerDeclaration: '',
    showHeaderDocumentMeta: false,
    showHeaderBadge: false,
    showShopHeader: false,
    showFooter: false,
    interestReceiptLayout: true,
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
        'Opening',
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
            _ratePercentLabel(line.monthlyRatePercent),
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
  return period.monthRangeLabel;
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
  final receiptDate = draft.releaseDate ?? draft.createdAt;
  final delivered = draft.deliveredAt != null;
  return LotusPrintableDocument(
    shopProfile: shopProfile,
    template: PrintTemplateRegistry.lotusStandard,
    profile: profile,
    title: 'GIRVI RELEASE RECEIPT',
    subtitle: 'CUSTOMER COPY',
    documentNumberLabel: 'Invoice No.',
    documentNumber: draft.ticketNo,
    documentDateLabel: 'Release Date',
    documentDate: GirviInvoicePdfService._dateFormat.format(receiptDate),
    badgeLabel: delivered ? 'LOAN RELEASED' : 'READY FOR DELIVERY',
    primaryPanel: LotusPrintablePanel(title: 'RECEIPT DETAILS', details: [
      LotusPrintableDetail(
          iconKey: 'customer',
          label: 'Customer Name',
          value: draft.customerName),
      LotusPrintableDetail(
          iconKey: 'invoice', label: 'Invoice No.', value: draft.ticketNo),
      LotusPrintableDetail(
          iconKey: 'calendar',
          label: 'Release Date',
          value: GirviInvoicePdfService._dateFormat.format(receiptDate)),
    ]),
    secondaryPanel: const LotusPrintablePanel(title: '', details: []),
    itemTable: LotusPrintableTable(
      title: delivered ? 'RELEASED JEWELLERY' : 'JEWELLERY DETAILS',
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
    settlementPanels: [
      LotusPrintablePanel(title: 'SETTLEMENT SUMMARY', details: [
        _receiptDetail('Principal Amount', summary.settlementPrincipal),
        _receiptDetail('Total Interest', interestCharges),
        if ((draft.releasePenalty ?? 0) > 0)
          _receiptDetail('Other Charges', draft.releasePenalty!),
        if (summary.discount > 0) _receiptDetail('Discount', -summary.discount),
        if (settlementAdjustment.abs() >= 0.01)
          _receiptDetail('Settlement Adjustment', settlementAdjustment),
        _receiptDetail('Total Received', releaseTotal, highlight: true),
      ]),
      LotusPrintablePanel(title: 'PAYMENT DETAILS', details: [
        LotusPrintableDetail(
            iconKey: '',
            label: 'Payment Mode',
            value: summary.settlementModes.isEmpty
                ? 'Not recorded'
                : summary.settlementModes),
        LotusPrintableDetail(
            iconKey: '',
            label: 'Received On',
            value: GirviInvoicePdfService._dateFormat.format(receiptDate)),
      ]),
    ],
    policySections: const [],
    footerMessage: 'Please retain this receipt for your records.',
    customerDeclaration: draft.deliveredAt == null
        ? 'The loan is settled and the pledged jewellery is ready for delivery.'
        : 'Customer acknowledges receipt of the released jewellery after verifying its details and condition.',
    customerDeclarationTitle: 'CUSTOMER ACKNOWLEDGEMENT',
    showCustomerSignature: true,
    showShopHeader: false,
    showFooter: false,
    releaseReceiptLayout: true,
  );
}

LotusPrintableDetail _receiptDetail(String label, double amount,
        {bool highlight = false, bool danger = false}) =>
    LotusPrintableDetail(
      iconKey: 'amount',
      label: label,
      value: GirviInvoicePdfService._formatAmount(amount),
      highlight: highlight,
      danger: danger,
    );
