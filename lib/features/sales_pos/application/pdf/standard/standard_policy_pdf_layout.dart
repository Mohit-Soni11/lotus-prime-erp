import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import '../../../../../models/setting/billing_setup/gold_invoice_policy_copy.dart';
import '../../../../../models/setting/billing_setup/jewellery_invoice_policy_copy.dart';
import '../../../../../models/setting/billing_setup/silver_invoice_policy_copy.dart';
import '../../services/pos_invoice_scope_service.dart';
import '../pos_invoice_pdf_text_renderer.dart';
import '../pos_invoice_policy_copy.dart';
import '../pos_invoice_print_config.dart';
import '../pos_invoice_shop_print_blocks.dart';
import 'standard_invoice_footer.dart';

class PosLotusStandardPolicyPdfLayout {
  static const _ink = PdfColors.black;
  static const _bodySize = 9.0;
  static const _bodyWidth = 520.0;
  static const _deductionWidth = 245.0;

  final PosInvoiceScopeService scopeService;
  final Map<MetalType, BillSettings> metalPrintSettings;
  final PosInvoicePdfTextRenderer textRenderer;

  const PosLotusStandardPolicyPdfLayout({
    required this.scopeService,
    required this.metalPrintSettings,
    required this.textRenderer,
  });

  static Future<void> warm(
    PosInvoicePdfTextRenderer textRenderer,
    Iterable<PosInvoicePolicyEntry> entries,
  ) async {
    await textRenderer.warmPolicyLines(
      const [
        'नियम और शर्तें',
      ],
      specs: const [
        PosInvoicePdfTextSpec(
            fontSize: 13, color: _ink, bold: true, maxWidth: 180),
      ],
    );
    for (final policy in entries
        .map(_standardPolicyForEntry)
        .whereType<JewelleryInvoicePolicyCopy>()) {
      await textRenderer.warmPolicyLines(
        [for (final clause in policy.clauses) clause.hindiTitle],
        specs: [
          PosInvoicePdfTextSpec(
              fontSize: policy.bodyFontSize,
              color: _ink,
              bold: true,
              maxWidth: _bodyWidth),
        ],
      );
      await textRenderer.warmPolicyLines(
        [for (final clause in policy.clauses) clause.hindiBody],
        specs: [
          PosInvoicePdfTextSpec(
              fontSize: policy.bodyFontSize,
              color: _ink,
              bold: true,
              maxWidth: _bodyWidth),
        ],
      );
      await textRenderer.warmPolicyLines(
        [
          policy.hindiSectionTitle,
          for (final deduction in policy.deductions) deduction.hindiText,
        ],
        specs: [
          const PosInvoicePdfTextSpec(
              fontSize: 13, color: _ink, bold: true, maxWidth: 400),
          PosInvoicePdfTextSpec(
              fontSize: policy.bodyFontSize,
              color: _ink,
              bold: true,
              maxWidth: _deductionWidth),
        ],
      );
    }
    final customLines = entries
        .where((entry) => _standardPolicyForEntry(entry) == null)
        .expand((entry) => PosInvoicePolicyCopy.lines(entry.body))
        .where((line) => line.trim().isNotEmpty);
    await textRenderer.warmPolicyLines(
      customLines,
      specs: const [
        PosInvoicePdfTextSpec(
            fontSize: _bodySize, color: _ink, bold: true, maxWidth: _bodyWidth),
      ],
    );
  }

  static JewelleryInvoicePolicyCopy? _standardPolicyForEntry(
      PosInvoicePolicyEntry entry) {
    if (entry.section != PosInvoicePolicySection.termsAndConditions) {
      return null;
    }
    if (entry.metal == MetalType.gold &&
        entry.body == GoldInvoicePolicyCopy.text) {
      return GoldInvoicePolicyCopy.policy;
    }
    if (entry.metal == MetalType.silver &&
        entry.body == SilverInvoicePolicyCopy.text) {
      return SilverInvoicePolicyCopy.policy;
    }
    return null;
  }

  void addPolicyPages(
    pw.Document doc,
    PosInvoiceModel invoice,
    PdfPageFormat pageFormat, {
    required bool includeDuplicateStamp,
  }) {
    final entries = PosInvoicePolicyCopy.entries(
      invoice: invoice,
      scopeService: scopeService,
      metalPrintSettings: metalPrintSettings,
    );
    final socialPanel = PosInvoiceShopPrintBlocks.policySocialPanel(
      invoice,
      textRenderer: textRenderer,
      borderColor: _ink,
      accentColor: _ink,
    );
    if (entries.isEmpty && socialPanel == null) return;

    doc.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: pageFormat,
          margin: const pw.EdgeInsets.fromLTRB(22, 23, 22, 23),
        ),
        header: (_) => _header(invoice, includeDuplicateStamp),
        footer: (context) => _footer(invoice, context),
        build: (_) => [
          for (final entry in entries) ..._policyWidgets(entry),
          if (socialPanel != null) ...[
            pw.SizedBox(height: 10),
            socialPanel,
          ],
        ],
      ),
    );
  }

  List<pw.Widget> _policyWidgets(PosInvoicePolicyEntry entry) {
    final policy = _standardPolicyForEntry(entry);
    return policy == null ? _customPolicy(entry) : _metalTerms(policy);
  }

  pw.Widget _header(PosInvoiceModel invoice, bool includeDuplicateStamp) =>
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(height: 2, color: _ink),
          pw.SizedBox(height: 5),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                        '${scopeService.collectMetals(invoice).firstOrNull?.displayName.toUpperCase() ?? 'GENERAL'} JEWELLERY',
                        style: pw.TextStyle(
                            fontSize: 9,
                            color: _ink,
                            fontWeight: pw.FontWeight.bold)),
                    pw.Text('TERMS & CONDITIONS',
                        style: pw.TextStyle(
                            fontSize: 18,
                            color: _ink,
                            fontWeight: pw.FontWeight.bold)),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    invoice.billType == BillType.gst
                        ? 'TAX INVOICE / POLICY PAGE'
                        : 'SALES INVOICE / POLICY PAGE',
                    style: pw.TextStyle(
                        fontSize: _bodySize,
                        color: _ink,
                        fontWeight: pw.FontWeight.bold),
                  ),
                  if (includeDuplicateStamp)
                    pw.Text('DUPLICATE COPY',
                        style: pw.TextStyle(
                            fontSize: _bodySize,
                            color: _ink,
                            fontWeight: pw.FontWeight.bold)),
                  textRenderer.text(
                    'नियम और शर्तें',
                    maxWidth: 180,
                    style: pw.TextStyle(
                        fontSize: 13,
                        color: _ink,
                        fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Container(height: 0.8, color: _ink),
          pw.SizedBox(height: 5),
        ],
      );

  List<pw.Widget> _metalTerms(JewelleryInvoicePolicyCopy policy) => [
        _sectionBar(policy.englishSectionTitle, 'ENGLISH'),
        pw.SizedBox(height: 4),
        for (final clause in policy.clauses) ...[
          _englishClause(clause, policy.bodyFontSize),
          if (clause.number == '02')
            _deductionBlock(policy.deductions,
                hindi: false, fontSize: policy.bodyFontSize),
        ],
        pw.SizedBox(height: 3),
        _sectionBar(policy.hindiSectionTitle, 'HINDI', hindi: true),
        pw.SizedBox(height: 4),
        for (final clause in policy.clauses) ...[
          _hindiClause(clause, policy.bodyFontSize),
          if (clause.number == '02')
            _deductionBlock(policy.deductions,
                hindi: true, fontSize: policy.bodyFontSize),
        ],
      ];

  pw.Widget _sectionBar(String title, String language, {bool hindi = false}) =>
      pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: _ink, width: 1)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            hindi
                ? textRenderer.text(
                    title,
                    maxWidth: 400,
                    style: pw.TextStyle(
                        fontSize: 13,
                        color: _ink,
                        fontWeight: pw.FontWeight.bold),
                  )
                : pw.Text(title,
                    style: pw.TextStyle(
                        fontSize: _bodySize,
                        color: _ink,
                        fontWeight: pw.FontWeight.bold)),
            pw.Text(language,
                style: pw.TextStyle(
                    fontSize: _bodySize,
                    color: _ink,
                    fontWeight: pw.FontWeight.bold)),
          ],
        ),
      );

  pw.Widget _englishClause(
          JewelleryInvoicePolicyClause clause, double fontSize) =>
      pw.Padding(
        padding: pw.EdgeInsets.zero,
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _number(clause.number, fontSize),
            pw.SizedBox(width: 7),
            pw.Expanded(
              child: pw.RichText(
                text: pw.TextSpan(
                  style: pw.TextStyle(
                    fontSize: fontSize,
                    color: _ink,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  children: [
                    pw.TextSpan(text: '${clause.englishTitle} '),
                    pw.TextSpan(text: clause.englishBody),
                  ],
                ),
              ),
            ),
          ],
        ),
      );

  pw.Widget _hindiClause(
          JewelleryInvoicePolicyClause clause, double fontSize) =>
      pw.Padding(
        padding: pw.EdgeInsets.zero,
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _number(clause.number, fontSize),
            pw.SizedBox(width: 7),
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  textRenderer.text(
                    clause.hindiTitle,
                    maxWidth: _bodyWidth,
                    style: pw.TextStyle(
                        fontSize: fontSize,
                        color: _ink,
                        fontWeight: pw.FontWeight.bold),
                  ),
                  textRenderer.text(
                    clause.hindiBody,
                    maxWidth: _bodyWidth,
                    style: pw.TextStyle(
                        fontSize: fontSize,
                        color: _ink,
                        fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  pw.Widget _number(String number, double fontSize) => pw.SizedBox(
        width: 22,
        child: pw.Text(number,
            style: pw.TextStyle(
                fontSize: fontSize,
                color: _ink,
                fontWeight: pw.FontWeight.bold)),
      );

  pw.Widget _deductionBlock(List<JewelleryInvoicePolicyDeduction> deductions,
          {required bool hindi, required double fontSize}) =>
      pw.Container(
        margin: const pw.EdgeInsets.fromLTRB(29, 0, 0, 2),
        padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: _ink, width: 0.7),
        ),
        child: pw.Row(
          children: [
            pw.Expanded(
              child: hindi
                  ? textRenderer.text(
                      deductions.first.hindiText,
                      maxWidth: _deductionWidth,
                      style: pw.TextStyle(
                          fontSize: fontSize,
                          color: _ink,
                          fontWeight: pw.FontWeight.bold),
                    )
                  : pw.Text(deductions.first.englishText,
                      style: pw.TextStyle(
                          fontSize: fontSize,
                          color: _ink,
                          fontWeight: pw.FontWeight.bold)),
            ),
            pw.Container(width: 0.7, height: 15, color: _ink),
            pw.SizedBox(width: 8),
            pw.Expanded(
              child: hindi
                  ? textRenderer.text(
                      deductions.last.hindiText,
                      maxWidth: _deductionWidth,
                      style: pw.TextStyle(
                          fontSize: fontSize,
                          color: _ink,
                          fontWeight: pw.FontWeight.bold),
                    )
                  : pw.Text(deductions.last.englishText,
                      style: pw.TextStyle(
                          fontSize: fontSize,
                          color: _ink,
                          fontWeight: pw.FontWeight.bold)),
            ),
          ],
        ),
      );

  List<pw.Widget> _customPolicy(PosInvoicePolicyEntry entry) => [
        pw.SizedBox(height: 8),
        _sectionBar(entry.title.toUpperCase(), 'POLICY'),
        pw.SizedBox(height: 6),
        for (final line in PosInvoicePolicyCopy.lines(entry.body))
          if (line.trim().isEmpty)
            pw.SizedBox(height: 4)
          else
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 3),
              child: textRenderer.text(
                line,
                maxWidth: _bodyWidth,
                style: pw.TextStyle(
                    fontSize: _bodySize,
                    color: _ink,
                    fontWeight: pw.FontWeight.bold),
              ),
            ),
      ];

  pw.Widget _footer(PosInvoiceModel invoice, pw.Context context) =>
      LotusStandardInvoiceFooter.build(
        invoice,
        pageNote: invoice.billType == BillType.gst
            ? 'This page forms part of the tax invoice.'
            : 'This page forms part of the sales invoice.',
        pageNumberLabel: 'Page ${context.pageNumber} of ${context.pagesCount}',
      );
}
