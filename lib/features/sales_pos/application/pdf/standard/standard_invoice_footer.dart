import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../../core/pdf/standard_amount_words.dart';
import '../../../../../core/printing/standard_signature_image.dart';
import '../../../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';

import '../economy_invoice_style.dart';
import '../signature/signature_style.dart';
import '../pos_invoice_financial_breakdown.dart';
import '../pos_invoice_pdf_text_renderer.dart';
import '../pos_invoice_policy_style.dart';
import '../pos_invoice_policy_copy.dart';
import '../pos_invoice_print_config.dart';

class LotusStandardInvoiceFooter {
  static const _ink = PdfColors.black;
  static const _textSize = 9.0;

  const LotusStandardInvoiceFooter._();

  static pw.Widget amountWords(PosInvoiceModel invoice,
      {double? thermalFontSize, bool economy = false}) {
    final thermal = thermalFontSize != null;
    final words = StandardAmountWords.rupees(invoice.netPayable.abs());
    return pw.Container(
      width: double.infinity,
      padding: thermal
          ? const pw.EdgeInsets.all(4)
          : const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: economy
          ? const pw.BoxDecoration(
              border: pw.Border(
                  left: pw.BorderSide(
                      color: EconomyInvoiceStyle.accent, width: 2)))
          : pw.BoxDecoration(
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

  static List<String>? _messages(Iterable<BillSettings> settings) {
    final enabled = settings.where((s) => s.printFooterMessage).toList();
    final messages = enabled
        .where((s) => !s.usesDefaultFooter)
        .map((s) => s.footerMessage.trim())
        .where((s) => s.isNotEmpty && s != '-' && s != '0')
        .toSet();
    final useDefault =
        messages.isEmpty && enabled.any((s) => s.usesDefaultFooter);
    return useDefault ? null : messages.toList();
  }

  static (pw.Widget, pw.Widget?) signatureParts(
      PosInvoiceModel invoice, Iterable<BillSettings> settings,
      {PosInvoicePdfTextRenderer? textRenderer}) {
    final messages = _messages(settings);
    final amountAndSignature = pw.Row(children: [
      pw.Expanded(
          child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
            pw.Text(
                invoice.netPayable < -posInvoiceDueEpsilon
                    ? 'REFUND AMOUNT IN WORDS'
                    : 'AMOUNT IN WORDS',
                style: SignatureStyle.ink(8.6,
                    color: SignatureStyle.bronze, tracking: 1.25)),
            pw.SizedBox(height: 5),
            pw.Text(StandardAmountWords.rupees(invoice.netPayable.abs()),
                style: SignatureStyle.display(11.5)),
          ])),
      pw.SizedBox(width: 22),
      signatureField(invoice, width: 161, lineColor: SignatureStyle.gold),
    ]);
    if (messages != null && messages.isEmpty) return (amountAndSignature, null);
    final closing = pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [
      pw.SizedBox(height: 10),
      SignatureStyle.ornament(),
      pw.SizedBox(height: 6),
      if (messages == null) ...[
        pw.Text(_thankYou(invoice),
            textAlign: pw.TextAlign.center,
            style: SignatureStyle.display(12.5)),
        pw.Text('Your Trust. Our Commitment.',
            style: SignatureStyle.ink(9,
                color: SignatureStyle.bronze, tracking: .6)),
        pw.SizedBox(height: 3),
        pw.Text('Please retain this invoice for future transactions.',
            style: SignatureStyle.ink(8.5)),
      ] else
        for (final message in messages.expand(
            (text) => PosInvoicePolicyCopy.lines(text, keepBlankLines: false)))
          textRenderer?.text(message,
                  style: SignatureStyle.ink(9.5),
                  maxWidth: 515,
                  textAlign: pw.TextAlign.center) ??
              pw.Text(message,
                  textAlign: pw.TextAlign.center,
                  style: SignatureStyle.ink(9.5)),
    ]);
    return (amountAndSignature, closing);
  }

  static pw.Widget forInvoice(
      PosInvoiceModel invoice, Iterable<BillSettings> settings,
      {double? thermalFontSize,
      PosInvoicePdfTextRenderer? textRenderer,
      InvoicePolicyStyle policyStyle = InvoicePolicyStyle.standard}) {
    // Keep the amount, signature and footer together when a page fills up.
    return pw.Inseparable(
        child: pw.Column(children: [
      amountWords(invoice,
          thermalFontSize: thermalFontSize,
          economy: policyStyle == InvoicePolicyStyle.economy),
      pw.SizedBox(height: thermalFontSize == null ? 10 : 6),
      _build(invoice,
          policyStyle: policyStyle,
          footerMessages: _messages(settings),
          thermalFontSize: thermalFontSize,
          textRenderer: textRenderer),
    ]));
  }

  static String _thankYou(PosInvoiceModel invoice) {
    final name = invoice.printShopName.trim();
    return name.isEmpty
        ? 'Thank you for choosing us.'
        : 'Thank you for choosing $name.';
  }

  static pw.Widget _build(
    PosInvoiceModel invoice, {
    List<String>? footerMessages,
    double? thermalFontSize,
    PosInvoicePdfTextRenderer? textRenderer,
    InvoicePolicyStyle policyStyle = InvoicePolicyStyle.standard,
  }) {
    final thermal = thermalFontSize != null;
    final style = _textStyle(thermal ? thermalFontSize - .5 : _textSize);
    final messages = footerMessages ??
        [
          _thankYou(invoice),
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
      width: thermal ? 115 : 200,
      child: signatureField(invoice,
          width: thermal ? 108 : 175,
          fontSize: thermalFontSize ?? _textSize,
          lineColor: policyStyle.line),
    );
    return pw.Inseparable(
        child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        policyStyle.rule(ornament: true),
        pw.SizedBox(height: thermal || economy ? 4 : 8),
        if (economy)
          pw.Row(children: [
            pw.Expanded(child: messageBlock),
            pw.SizedBox(width: 8),
            pw.Container(width: .45, height: 47, color: policyStyle.line),
            signature,
          ])
        else
          pw.Align(
            alignment: thermal ? pw.Alignment.center : pw.Alignment.centerRight,
            child: signature,
          ),
        pw.SizedBox(height: 5),
        policyStyle.rule(),
        if (!economy && messages.isNotEmpty) ...[
          pw.SizedBox(height: 4),
          messageBlock,
        ],
        if (thermal) pw.Center(child: pw.Text('E&OE', style: style)),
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
