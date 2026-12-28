import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../../core/pdf/standard_amount_words.dart';
import '../../../../../core/printing/standard_signature_image.dart';
import '../../../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';

import '../pos_invoice_financial_breakdown.dart';
import '../pos_invoice_pdf_text_renderer.dart';
import '../pos_invoice_policy_style.dart';
import '../pos_invoice_print_config.dart';

class LotusStandardInvoiceFooter {
  static const _ink = PdfColors.black;
  static const _textSize = 9.0;

  const LotusStandardInvoiceFooter._();

  static pw.Widget amountWords(PosInvoiceModel invoice,
      {double? thermalFontSize}) {
    final thermal = thermalFontSize != null;
    final words = StandardAmountWords.rupees(invoice.netPayable.abs());
    return pw.Container(
      width: double.infinity,
      padding: thermal
          ? const pw.EdgeInsets.all(4)
          : const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey600, width: 0.7),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            invoice.netPayable < -posInvoiceDueEpsilon
                ? 'REFUND AMOUNT IN WORDS'
                : 'AMOUNT IN WORDS',
            style: pw.TextStyle(
                fontSize: thermalFontSize ?? 8.7,
                color: _ink,
                fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            words,
            style: pw.TextStyle(
                fontSize: thermalFontSize ?? 9.1,
                color: _ink,
                fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  static pw.Widget forInvoice(
      PosInvoiceModel invoice, Iterable<BillSettings> settings,
      {double? thermalFontSize, PosInvoicePdfTextRenderer? textRenderer}) {
    final enabled = settings.where((s) => s.printFooterMessage).toList();
    final messages = enabled
        .where((s) => !s.usesDefaultFooter)
        .map((s) => s.footerMessage.trim())
        .where((s) => s.isNotEmpty && s != '-' && s != '0')
        .toSet();
    final useDefault =
        messages.isEmpty && enabled.any((s) => s.usesDefaultFooter);
    // Keep the amount, signature and footer together when a page fills up.
    return pw.Inseparable(
        child: pw.Column(children: [
      amountWords(invoice, thermalFontSize: thermalFontSize),
      pw.SizedBox(height: thermalFontSize == null ? 10 : 6),
      build(invoice,
          footerMessages: useDefault ? null : messages.toList(),
          thermalFontSize: thermalFontSize,
          textRenderer: textRenderer),
    ]));
  }

  static pw.Widget build(
    PosInvoiceModel invoice, {
    List<String>? footerMessages,
    double? thermalFontSize,
    PosInvoicePdfTextRenderer? textRenderer,
    pw.Widget? besideSignature,
    bool compact = false,
    InvoicePolicyStyle policyStyle = InvoicePolicyStyle.standard,
    String? pageNote,
    String? pageNumberLabel,
  }) {
    final shopName = invoice.printShopName.trim();
    final thermal = thermalFontSize != null;
    final style = _textStyle(thermal ? thermalFontSize - .5 : _textSize);
    final messages = footerMessages ??
        [
          shopName.isEmpty
              ? 'Thank you for choosing us.'
              : 'Thank you for choosing $shopName.',
          'Your Trust. Our Commitment.',
          'Please retain this invoice for future transactions.',
        ];
    final messageBlock = pw.Column(children: [
      for (final line in messages.expand((message) => message.split('\n')))
        pw.Center(
            child: textRenderer?.text(line,
                    style: style,
                    maxWidth: thermal ? 149 : 519,
                    textAlign: pw.TextAlign.center) ??
                pw.Text(line, textAlign: pw.TextAlign.center, style: style)),
    ]);
    final economy = policyStyle == InvoicePolicyStyle.economy;
    final signature = pw.Container(
      width: thermal ? 115 : (compact ? 158 : 200),
      decoration: policyStyle == InvoicePolicyStyle.signature
          ? pw.BoxDecoration(
              border: pw.Border.all(color: policyStyle.accent, width: .5),
              borderRadius: pw.BorderRadius.circular(5),
            )
          : null,
      padding: policyStyle == InvoicePolicyStyle.signature
          ? const pw.EdgeInsets.symmetric(vertical: 2)
          : null,
      child: signatureField(invoice,
          width: thermal ? 108 : (compact ? 145 : 175),
          fontSize: thermalFontSize ?? _textSize,
          lineColor: policyStyle.line),
    );
    return pw.Inseparable(
        child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        policyStyle.rule(ornament: true),
        pw.SizedBox(height: thermal || economy ? 4 : 8),
        if (compact)
          pw.Row(children: [
            if (besideSignature != null)
              pw.SizedBox(width: 148, child: besideSignature),
            pw.Expanded(child: messageBlock),
            signature,
          ])
        else if (economy)
          pw.Row(children: [
            pw.Expanded(
                child: pw.Column(children: [
              if (besideSignature != null) besideSignature,
              messageBlock,
            ])),
            pw.SizedBox(width: 8),
            pw.Container(width: .45, height: 47, color: policyStyle.line),
            signature,
          ])
        else if (besideSignature != null)
          pw.Row(children: [
            pw.Expanded(child: besideSignature),
            pw.SizedBox(width: 12),
            signature,
          ])
        else
          pw.Align(
            alignment: thermal ? pw.Alignment.center : pw.Alignment.centerRight,
            child: signature,
          ),
        pw.SizedBox(height: 5),
        policyStyle.rule(),
        if (!compact && !economy && messages.isNotEmpty) ...[
          pw.SizedBox(height: 4),
          messageBlock,
        ],
        if (thermal) pw.Center(child: pw.Text('E&OE', style: style)),
        if (pageNote != null && pageNumberLabel != null) ...[
          pw.SizedBox(height: 4),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(pageNote, style: _textStyle()),
              pw.Text(pageNumberLabel, style: _textStyle()),
            ],
          ),
        ],
      ],
    ));
  }

  static pw.Widget signatureField(PosInvoiceModel invoice,
      {required double width,
      double fontSize = _textSize,
      PdfColor lineColor = _ink}) {
    final signature = StandardSignatureImage.load(invoice.shopSignaturePath);
    return pw.Column(
      children: [
        pw.SizedBox(
          width: width,
          height: signature == null ? width * .17 : width * .25,
          child: signature == null
              ? null
              : pw.Align(
                  alignment: pw.Alignment.bottomCenter,
                  child: pw.Image(signature, fit: pw.BoxFit.contain),
                ),
        ),
        pw.SizedBox(height: 3),
        pw.Container(height: 0.7, width: width, color: lineColor),
        pw.SizedBox(height: 2),
        pw.Text('Authorised Signatory', style: _textStyle(fontSize)),
      ],
    );
  }

  static pw.TextStyle _textStyle([double size = _textSize]) => pw.TextStyle(
        fontSize: size,
        color: _ink,
        fontWeight: pw.FontWeight.bold,
      );
}
