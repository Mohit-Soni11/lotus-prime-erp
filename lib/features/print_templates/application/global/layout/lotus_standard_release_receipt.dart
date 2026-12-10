part of '../lotus_print_template_renderer_registry.dart';

const _releaseGreenBackground = PdfColor.fromInt(0xFFE8F5E9);

List<pw.Widget> _buildLotusStandardReleaseReceipt(
  LotusPrintableDocument document, {
  required bool isDuplicateCopy,
}) {
  final delivered = document.badgeLabel == 'LOAN RELEASED';
  final settlement = document.settlementPanels[0];
  final payment = document.settlementPanels[1];
  final signature =
      StandardSignatureImage.load(document.shopProfile.signaturePath);
  return [
    if (isDuplicateCopy) _receiptDuplicateStamp(),
    pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Text(document.title,
              style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.black)),
          pw.SizedBox(height: 3),
          pw.Text(document.subtitle,
              style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.black)),
        ],
      ),
    ),
    pw.SizedBox(height: 13),
    _interestReceiptRule(),
    pw.SizedBox(height: 12),
    _releaseIdentityStrip(document, delivered),
    pw.SizedBox(height: 17),
    _interestReceiptTableTitle(document.itemTable.title),
    _interestReceiptGrid(
      document.itemTable,
      columnFlex: const [0.48, 1.8, 0.78, 0.72, 0.9, 0.9],
      centeredColumns: const {0},
    ),
    pw.SizedBox(height: 16),
    _releaseCard(settlement, totalLastRow: true),
    pw.SizedBox(height: 14),
    _releaseCard(payment),
    pw.SizedBox(height: 9),
    _releaseStatusBanner(delivered),
    pw.SizedBox(height: 16),
    _interestReceiptRule(),
    pw.SizedBox(height: 9),
    _interestReceiptHeading(document.customerDeclarationTitle),
    pw.SizedBox(height: 6),
    pw.Text(document.customerDeclaration,
        style: pw.TextStyle(
            fontSize: 11,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.black)),
    pw.SizedBox(height: 28),
    _releaseSignatureRow(signature),
    pw.SizedBox(height: 17),
    _interestReceiptRule(),
    pw.SizedBox(height: 7),
    pw.Center(
      child: pw.Text(document.footerMessage,
          style: pw.TextStyle(
              fontSize: 10.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.black)),
    ),
  ];
}

pw.Widget _releaseIdentityStrip(
        LotusPrintableDocument document, bool delivered) =>
    pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 9, vertical: 11),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.black, width: 0.7),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Row(children: [
        for (var i = 0; i < document.primaryPanel.details.length; i++) ...[
          if (i > 0)
            pw.Container(
              width: 0.7,
              height: 28,
              margin: const pw.EdgeInsets.symmetric(horizontal: 8),
              color: PdfColors.black,
            ),
          pw.Expanded(
              flex: const [5, 4, 3][i],
              child: _releaseIdentityDetail(document.primaryPanel.details[i])),
        ],
        pw.Container(
          width: 0.7,
          height: 28,
          margin: const pw.EdgeInsets.symmetric(horizontal: 8),
          color: PdfColors.black,
        ),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 7),
          decoration: pw.BoxDecoration(
            color: delivered ? _releaseGreenBackground : PdfColors.white,
            border: delivered
                ? null
                : pw.Border.all(color: PdfColors.black, width: 0.7),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
          ),
          child: pw.Text(document.badgeLabel,
              style: pw.TextStyle(
                fontSize: 9.2,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.black,
              )),
        ),
      ]),
    );

pw.Widget _releaseIdentityDetail(LotusPrintableDetail detail) => pw.Row(
      children: [
        pw.SvgImage(
          svg: _headerIconSvg(detail.iconKey).replaceAll('#B8781A', '#111111'),
          width: 17,
          height: 17,
        ),
        pw.SizedBox(width: 5),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(detail.label,
                  style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.black)),
              pw.SizedBox(height: 2),
              pw.Text(detail.value,
                  style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.black)),
            ],
          ),
        ),
      ],
    );

pw.Widget _releaseCard(LotusPrintablePanel panel,
        {bool totalLastRow = false}) =>
    pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.fromLTRB(11, 10, 11, 10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.black, width: 0.7),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _interestReceiptHeading(panel.title),
          pw.SizedBox(height: 8),
          for (var i = 0; i < panel.details.length; i++) ...[
            if (totalLastRow && i == panel.details.length - 1) ...[
              pw.Container(height: 0.65, color: PdfColors.black),
              pw.SizedBox(height: 8),
            ],
            pw.Row(children: [
              pw.Expanded(
                child: pw.Text(panel.details[i].label,
                    style: pw.TextStyle(
                        fontSize: totalLastRow && i == panel.details.length - 1
                            ? 12
                            : 11,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.black)),
              ),
              pw.Text(panel.details[i].value,
                  style: pw.TextStyle(
                      fontSize: totalLastRow && i == panel.details.length - 1
                          ? 12
                          : 11,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.black)),
            ]),
            if (i != panel.details.length - 1) pw.SizedBox(height: 6),
          ],
        ],
      ),
    );

pw.Widget _releaseStatusBanner(bool delivered) => pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: const pw.BoxDecoration(
        color: _releaseGreenBackground,
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(5)),
      ),
      child: pw.Text(
        delivered
            ? 'FULL SETTLEMENT RECEIVED  |  ITEM RELEASED TO CUSTOMER'
            : 'FULL SETTLEMENT RECEIVED',
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          color: PdfColors.black,
          fontSize: 11,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );

pw.Widget _releaseSignatureRow(pw.MemoryImage? signature) => pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: [
        _releaseSignatureBlock('Customer Signature'),
        _releaseSignatureBlock('Authorised Signatory', signature: signature),
      ],
    );

pw.Widget _releaseSignatureBlock(String label, {pw.MemoryImage? signature}) =>
    pw.SizedBox(
      width: 200,
      child: pw.Column(children: [
        if (signature != null)
          pw.SizedBox(
            width: 175,
            height: 34,
            child: pw.Image(signature,
                fit: pw.BoxFit.contain, alignment: pw.Alignment.bottomCenter),
          )
        else
          pw.SizedBox(height: 30),
        pw.Container(width: 175, height: 0.7, color: PdfColors.black),
        pw.SizedBox(height: 3),
        pw.Text(label,
            style: pw.TextStyle(
                fontSize: 10.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.black)),
      ]),
    );
