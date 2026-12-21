part of 'return_reversal_voucher_pdf_service.dart';

List<pw.Widget> _buildA4Content({
  required ReturnReversalState state,
  required ReturnReversalVoucherDocumentKind kind,
  required ReturnReversalSourceDocument sourceDocument,
  required List<_VoucherRow> rows,
  required _VoucherSettlement settlement,
  required ReturnReversalVoucherPrintOptions options,
  required PrintTemplateDefinition template,
  required int copy,
}) {
  return [
    _brandHeader(
      kind,
      state,
      sourceDocument,
      template,
      options,
      copy,
      false,
    ),
    pw.SizedBox(height: 16),
    _partyAndSourceBlock(sourceDocument, state, false),
    pw.SizedBox(height: 14),
    _itemsTable(kind, rows, options, false),
    if (options.includeSettlement) ...[
      pw.SizedBox(height: 14),
      _settlementBlock(kind, sourceDocument, settlement, false),
    ],
    pw.Spacer(),
    _voucherFooter(false),
  ];
}

List<pw.Widget> _buildThermalContent({
  required ReturnReversalState state,
  required ReturnReversalVoucherDocumentKind kind,
  required ReturnReversalSourceDocument sourceDocument,
  required List<_VoucherRow> rows,
  required _VoucherSettlement settlement,
  required ReturnReversalVoucherPrintOptions options,
  required PrintTemplateDefinition template,
  required int copy,
}) {
  return [
    _brandHeader(
      kind,
      state,
      sourceDocument,
      template,
      options,
      copy,
      true,
    ),
    _thermalDivider(),
    _partyAndSourceBlock(sourceDocument, state, true),
    _thermalDivider(),
    _thermalItems(kind, rows, options),
    if (options.includeSettlement) ...[
      _thermalDivider(),
      _settlementBlock(kind, sourceDocument, settlement, true),
    ],
    _thermalDivider(),
    _voucherFooter(true),
  ];
}

pw.Widget _brandHeader(
  ReturnReversalVoucherDocumentKind kind,
  ReturnReversalState state,
  ReturnReversalSourceDocument sourceDocument,
  PrintTemplateDefinition template,
  ReturnReversalVoucherPrintOptions options,
  int copy,
  bool thermal,
) {
  final result = state.lastProcessResult;
  final voucherNo = result?.voucherNo ??
      sourceDocument.reversalVoucherNo.ifBlank('DRAFT-${sourceDocument.id}');
  final textColor = thermal ? PdfColors.black : PdfColors.blueGrey900;
  return pw.Container(
    padding: thermal ? pw.EdgeInsets.zero : const pw.EdgeInsets.all(14),
    decoration: thermal
        ? null
        : pw.BoxDecoration(
            color: PdfColors.blueGrey900,
            borderRadius: pw.BorderRadius.circular(10),
          ),
    child: pw.Column(
      crossAxisAlignment:
          thermal ? pw.CrossAxisAlignment.center : pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'LOTUS ERP',
          style: pw.TextStyle(
            fontSize: thermal ? 14 : 22,
            fontWeight: pw.FontWeight.bold,
            color: thermal ? PdfColors.black : PdfColors.amber100,
          ),
        ),
        pw.SizedBox(height: thermal ? 3 : 6),
        pw.Text(
          kind.title,
          style: pw.TextStyle(
            fontSize: thermal ? 10 : 13,
            fontWeight: pw.FontWeight.bold,
            color: thermal ? PdfColors.black : PdfColors.white,
          ),
        ),
        pw.SizedBox(height: thermal ? 3 : 8),
        pw.Text(
          'Voucher: $voucherNo  |  Source: ${sourceDocument.documentNo}'
          '  |  ${_formatDate(DateTime.now())}  |  ${_copyLabel(copy, state, options)}',
          textAlign: thermal ? pw.TextAlign.center : pw.TextAlign.left,
          style: pw.TextStyle(
            fontSize: thermal ? 7 : 9,
            color: textColor,
          ).copyWith(color: thermal ? PdfColors.black : PdfColors.grey200),
        ),
        if (!thermal) ...[
          pw.SizedBox(height: 4),
          pw.Text(
            'Template: ${template.shortName}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey300),
          ),
        ],
      ],
    ),
  );
}

pw.Widget _partyAndSourceBlock(
  ReturnReversalSourceDocument sourceDocument,
  ReturnReversalState state,
  bool thermal,
) {
  final labelWidth = thermal ? 56.0 : 92.0;
  return pw.Container(
    padding: thermal
        ? const pw.EdgeInsets.symmetric(vertical: 4)
        : const pw.EdgeInsets.all(12),
    decoration: thermal
        ? null
        : pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey300),
            borderRadius: pw.BorderRadius.circular(8),
          ),
    child: pw.Column(
      children: [
        _infoRow('Customer', sourceDocument.customerName, labelWidth, thermal),
        _infoRow('Mobile', sourceDocument.mobile, labelWidth, thermal),
        _infoRow('Address', sourceDocument.address, labelWidth, thermal),
        _infoRow(
          'Source Type',
          sourceDocument.type.label,
          labelWidth,
          thermal,
        ),
        _infoRow(
          'Source Date',
          _formatDate(sourceDocument.documentDate),
          labelWidth,
          thermal,
        ),
        _infoRow(
          'Desk Mode',
          state.operationType.ledgerLabel,
          labelWidth,
          thermal,
        ),
      ],
    ),
  );
}

pw.Widget _itemsTable(
  ReturnReversalVoucherDocumentKind kind,
  List<_VoucherRow> rows,
  ReturnReversalVoucherPrintOptions options,
  bool thermal,
) {
  final headers = <String>[
    'S. No.',
    'Item',
    'Metal',
    'Sold Wt',
    'Received Wt',
    'Return',
  ];
  if (options.includeOriginalPricing) {
    headers.insert(5, 'Invoice Value');
  }
  if (options.includeStockRouting &&
      kind != ReturnReversalVoucherDocumentKind.bookingCancellation) {
    headers.add('Route');
  }

  final data = rows.map((row) {
    final line = row.line;
    final values = <String>[
      line.lineNo.toString(),
      line.description,
      line.metalType,
      '${_formatWeight(line.netWeight)} g',
      '${_formatWeight(row.draft.receivedNetWeight)} g',
      _formatMoney(row.returnValue),
    ];
    if (options.includeOriginalPricing) {
      values.insert(5, _formatMoney(row.adjustedLineAmount));
    }
    if (options.includeStockRouting &&
        kind != ReturnReversalVoucherDocumentKind.bookingCancellation) {
      values.add(
          kind == ReturnReversalVoucherDocumentKind.customerPurchaseReversal
              ? 'Customer'
              : row.draft.stockRoute.label);
    }
    return values;
  }).toList(growable: false);

  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      _sectionTitle('Return Lines', false),
      pw.SizedBox(height: 7),
      pw.TableHelper.fromTextArray(
        headers: headers,
        data: data,
        border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.6),
        headerDecoration: const pw.BoxDecoration(color: PdfColors.amber100),
        headerStyle: pw.TextStyle(
          fontSize: 8,
          fontWeight: pw.FontWeight.bold,
        ),
        cellStyle: const pw.TextStyle(fontSize: 8),
        cellPadding: const pw.EdgeInsets.symmetric(
          horizontal: 5,
          vertical: 6,
        ),
      ),
      if (options.includeVerificationAudit) ...[
        pw.SizedBox(height: 8),
        _auditStrip(rows),
      ],
    ],
  );
}
