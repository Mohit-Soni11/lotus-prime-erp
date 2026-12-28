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
import '../pos_invoice_policy_style.dart';
import '../signature/signature_style.dart';
import '../pos_invoice_print_config.dart';
import '../pos_invoice_shop_print_blocks.dart';

class PosLotusStandardPolicyPdfLayout {
  static const _ink = PdfColors.black;
  static const _bodySize = 9.0;

  final InvoicePolicyStyle style;
  final PosInvoiceScopeService scopeService;
  final Map<MetalType, BillSettings> metalPrintSettings;
  final PosInvoicePdfTextRenderer textRenderer;

  const PosLotusStandardPolicyPdfLayout({
    this.style = InvoicePolicyStyle.standard,
    required this.scopeService,
    required this.metalPrintSettings,
    required this.textRenderer,
  });

  // Match each clause with its translation when more than one metal shares A4.
  static double? _pairedSize(Iterable<PosInvoicePolicyEntry> entries) {
    final count = entries.map((entry) => entry.metal).toSet().length;
    if (count <= 1) {
      if (entries.any((entry) => _standardPolicyForEntry(entry) != null)) {
        return null;
      }
      final lines = entries.expand((entry) =>
          PosInvoicePolicyCopy.lines(entry.body, keepBlankLines: false));
      // A full-width line plus the normal gap occupies about 16 points.
      if (lines.length < 34 || lines.any((line) => line.length > 60)) {
        return null;
      }
      return lines.length > 96 ? 6.8 : 8.0;
    }
    return switch (count) { 2 => 7.15, 3 => 6.6, _ => 6.35 };
  }

  // Rasterised translations must be measured with the same available width
  // at preparation and layout time, including label, gutter and border space.
  static ({double body, double deduction, double column}) _widths(
      InvoicePolicyStyle style) {
    if (style != InvoicePolicyStyle.signature) {
      return (body: 520.0, deduction: 245.0, column: 264.0);
    }
    final width =
        PdfPageFormat.a4.width - SignatureStyle.policyMargin.horizontal;
    return (
      body: width - 29,
      deduction: (width - 54) / 2,
      column: (width - 26) / 2
    );
  }

  static Iterable<List<String>> _groups(String body) sync* {
    final groups = PosInvoicePolicyCopy.bilingualGroups(body);
    // Read short, untranslated lists across the sheet in the original order.
    if (groups.length >= 2 &&
        groups.every((g) => g.length == 1 && g.first.length <= 60)) {
      for (var i = 0; i < groups.length; i += 2) {
        yield [groups[i].first, if (i + 1 < groups.length) groups[i + 1].first];
      }
      return;
    }
    // Keep short translated sections together. Longer copy can still paginate.
    if (body.length < 650 &&
        groups.isNotEmpty &&
        groups.every((g) => g.length == 2)) {
      yield [
        groups.map((g) => g.first).join('  '),
        groups.map((g) => g.last).join('  ')
      ];
    } else {
      yield* groups;
    }
  }

  static String _deductions(JewelleryInvoicePolicyCopy policy,
          {required bool hindi}) =>
      policy.deductions
          .map((d) => hindi ? d.hindiText : d.englishText)
          .join('   |   ');

  static String _inlineClause(JewelleryInvoicePolicyClause clause) =>
      '${clause.hindiTitle} ${clause.hindiBody}';

  static Future<void> warm(PosInvoicePdfTextRenderer textRenderer,
      Iterable<PosInvoicePolicyEntry> entries,
      {required InvoicePolicyStyle style}) async {
    await textRenderer.warmPolicyLines(
      const [
        'नियम और शर्तें',
      ],
      specs: const [
        PosInvoicePdfTextSpec(
            fontSize: 13, color: _ink, bold: true, maxWidth: 180),
      ],
    );
    final pairedSize = _pairedSize(entries);
    if (pairedSize != null) {
      await textRenderer.warmPolicyLines([
        for (final entry in entries)
          if (_standardPolicyForEntry(entry) case final policy?) ...[
            for (final clause in policy.clauses) _inlineClause(clause),
            _deductions(policy, hindi: true),
          ] else
            for (final group in _groups(entry.body)) ...group,
      ], specs: [
        PosInvoicePdfTextSpec(
            fontSize: pairedSize,
            color: _ink,
            bold: true,
            maxWidth: _widths(style).column),
      ]);
      return;
    }
    for (final policy in entries
        .map(_standardPolicyForEntry)
        .whereType<JewelleryInvoicePolicyCopy>()) {
      await textRenderer.warmPolicyLines(
        [
          for (final clause in policy.clauses) ...[
            clause.hindiTitle,
            clause.hindiBody
          ]
        ],
        specs: [
          PosInvoicePdfTextSpec(
              fontSize: policy.bodyFontSize,
              color: _ink,
              bold: true,
              maxWidth: _widths(style).body),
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
              maxWidth: _widths(style).deduction),
        ],
      );
    }
    final customLines = entries
        .where((entry) => _standardPolicyForEntry(entry) == null)
        .expand((entry) => PosInvoicePolicyCopy.lines(entry.body))
        .where((line) => line.trim().isNotEmpty);
    await textRenderer.warmPolicyLines(
      customLines,
      specs: [
        PosInvoicePdfTextSpec(
            fontSize: _bodySize,
            color: _ink,
            bold: true,
            maxWidth: _widths(style).body),
      ],
    );
  }

  static JewelleryInvoicePolicyCopy? _standardPolicyForEntry(
      PosInvoicePolicyEntry entry) {
    if (entry.section != PosInvoicePolicySection.termsAndConditions) {
      return null;
    }
    final body = entry.body.replaceAll('\r\n', '\n').trim();
    if (entry.metal == MetalType.gold &&
        body == GoldInvoicePolicyCopy.text.trim()) {
      return GoldInvoicePolicyCopy.policy;
    }
    if (entry.metal == MetalType.silver &&
        body == SilverInvoicePolicyCopy.text.trim()) {
      return SilverInvoicePolicyCopy.policy;
    }
    return null;
  }

  void addPolicyPages(
    pw.Document doc,
    PosInvoiceModel invoice,
    PdfPageFormat pageFormat, {
    required bool includeDuplicateStamp,
    pw.Widget Function(pw.Context)? buildBackground,
  }) {
    final entries = PosInvoicePolicyCopy.entries(
      invoice: invoice,
      scopeService: scopeService,
      metalPrintSettings: metalPrintSettings,
    );
    final pairedSize = _pairedSize(entries);
    final compactFooter =
        entries.map((entry) => entry.metal).toSet().length >= 3;
    final socialPanel = PosInvoiceShopPrintBlocks.policySocialPanel(
      invoice,
      compact: compactFooter,
      textRenderer: textRenderer,
      borderColor: style.line,
      accentColor: style.accent,
    );
    if (entries.isEmpty && socialPanel == null) return;

    doc.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: pageFormat,
          buildBackground: buildBackground,
          buildForeground: style == InvoicePolicyStyle.signature
              ? (_) => SignatureStyle.frame()
              : null,
          margin: style == InvoicePolicyStyle.signature
              ? SignatureStyle.policyMargin
              : pw.EdgeInsets.symmetric(
                  horizontal: pairedSize == null ? 22 : 16,
                  vertical: pairedSize == null ? 23 : 16),
        ),
        header: entries.isEmpty
            ? null
            : (_) => _header(invoice, includeDuplicateStamp),
        footer: (context) => _footer(invoice, context,
            entries.isEmpty ? null : socialPanel, compactFooter),
        build: (_) => [
          if (entries.isEmpty && socialPanel != null) socialPanel,
          for (final entry in entries) ..._policyWidgets(entry, pairedSize),
        ],
      ),
    );
  }

  List<pw.Widget> _policyWidgets(
      PosInvoicePolicyEntry entry, double? pairedSize) {
    final policy = _standardPolicyForEntry(entry);
    if (pairedSize == null) {
      return policy == null ? _customPolicy(entry) : _metalTerms(policy);
    }
    return [
      style.section(policy?.englishSectionTitle ?? entry.title.toUpperCase(),
          compactSize: pairedSize + 1),
      if (policy != null)
        for (final clause in policy.clauses) ...[
          _pair(pairedSize, '${clause.englishTitle} ${clause.englishBody}',
              _inlineClause(clause),
              number: clause.number),
          if (clause.number == '02')
            pw.Container(
              decoration: style.deductions,
              child: _pair(pairedSize, _deductions(policy, hindi: false),
                  _deductions(policy, hindi: true)),
            ),
        ]
      else
        for (final group in _groups(entry.body))
          _pair(pairedSize, group.first, group.length > 1 ? group.last : ''),
    ];
  }

  pw.Widget _pair(double size, String left, String right,
      {String number = ''}) {
    final columnWidth = _widths(style).column;
    final textStyle = pw.TextStyle(
        fontSize: size, color: _ink, fontWeight: pw.FontWeight.bold);
    return pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.SizedBox(width: 14, child: pw.Text(number, style: textStyle)),
      pw.Expanded(
          child:
              textRenderer.text(left, style: textStyle, maxWidth: columnWidth)),
      pw.SizedBox(width: 10),
      pw.SizedBox(
          width: columnWidth,
          child: textRenderer.text(right,
              style: textStyle, maxWidth: columnWidth)),
    ]);
  }

  String _metalLabel(PosInvoiceModel invoice) {
    final metals = scopeService.collectMetals(invoice);
    return metals.isEmpty
        ? 'GENERAL'
        : metals.map((metal) => metal.displayName.toUpperCase()).join(' & ');
  }

  pw.Widget _header(PosInvoiceModel invoice, bool includeDuplicateStamp) {
    final translation = textRenderer.text(
      'नियम और शर्तें',
      maxWidth: 180,
      style: pw.TextStyle(
          fontSize: 13, color: _ink, fontWeight: pw.FontWeight.bold),
    );
    final metal = '${_metalLabel(invoice)} JEWELLERY';
    final kind = invoice.billType == BillType.gst
        ? 'TAX INVOICE / POLICY PAGE'
        : 'SALES INVOICE / POLICY PAGE';
    if (style != InvoicePolicyStyle.standard) {
      return style.header(
          metal: metal,
          kind: kind,
          duplicate: includeDuplicateStamp,
          translation: translation);
    }
    return pw.Column(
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
                  pw.Text(metal,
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
                  kind,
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
                translation,
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 4),
        pw.Container(height: 0.8, color: _ink),
        pw.SizedBox(height: 5),
      ],
    );
  }

  List<pw.Widget> _metalTerms(JewelleryInvoicePolicyCopy policy) {
    final size = policy.bodyFontSize;
    return [
      _sectionBar(policy.englishSectionTitle, 'ENGLISH'),
      pw.SizedBox(height: 4),
      for (final clause in policy.clauses) ...[
        _englishClause(clause, size),
        if (clause.number == '02')
          _deductionBlock(policy.deductions, hindi: false, fontSize: size),
      ],
      pw.SizedBox(height: 3),
      _sectionBar(policy.hindiSectionTitle, 'HINDI', hindi: true),
      pw.SizedBox(height: 4),
      for (final clause in policy.clauses) ...[
        _hindiClause(clause, size),
        if (clause.number == '02')
          _deductionBlock(policy.deductions, hindi: true, fontSize: size),
      ],
    ];
  }

  pw.Widget _sectionBar(String title, String language, {bool hindi = false}) =>
      style.section(title,
          label: language,
          translation: hindi
              ? textRenderer.text(title,
                  maxWidth: 400,
                  style: pw.TextStyle(
                      fontSize: 13,
                      color: _ink,
                      fontWeight: pw.FontWeight.bold))
              : null);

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
                  for (final line in [clause.hindiTitle, clause.hindiBody])
                    textRenderer.text(
                      line,
                      maxWidth: _widths(style).body,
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

  pw.Widget _number(String number, double fontSize) =>
      style.number(number, fontSize);

  pw.Widget _deductionBlock(List<JewelleryInvoicePolicyDeduction> deductions,
          {required bool hindi, required double fontSize}) =>
      pw.Container(
        margin: const pw.EdgeInsets.fromLTRB(29, 0, 0, 2),
        padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: style.deductions,
        child: pw.Row(
          children: [
            pw.Expanded(
              child: hindi
                  ? textRenderer.text(
                      deductions.first.hindiText,
                      maxWidth: _widths(style).deduction,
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
            pw.Container(width: 0.7, height: 15, color: style.line),
            pw.SizedBox(width: 8),
            pw.Expanded(
              child: hindi
                  ? textRenderer.text(
                      deductions.last.hindiText,
                      maxWidth: _widths(style).deduction,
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
                maxWidth: _widths(style).body,
                style: pw.TextStyle(
                    fontSize: _bodySize,
                    color: _ink,
                    fontWeight: pw.FontWeight.bold),
              ),
            ),
      ];

  // Only the invoice carries the shop signature and closing message.
  pw.Widget _footer(PosInvoiceModel invoice, pw.Context context,
      pw.Widget? socialPanel, bool compact) {
    final type =
        invoice.billType == BillType.gst ? 'Tax invoice' : 'Sales invoice';
    final reference = invoice.invoiceNumber.trim();
    final label =
        pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: _ink);
    return pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [
      pw.SizedBox(height: 6),
      if (socialPanel != null && !compact) ...[
        pw.SizedBox(
            width: 340,
            child: pw.FittedBox(
              fit: pw.BoxFit.scaleDown,
              child: pw.SizedBox(width: 520, child: socialPanel),
            )),
        pw.SizedBox(height: 5),
      ],
      style.rule(ornament: true),
      pw.SizedBox(height: 5),
      pw.Row(children: [
        pw.Expanded(
            child: pw.Text(reference.isEmpty ? type : '$type No. $reference',
                style: label)),
        if (compact && socialPanel != null)
          pw.SizedBox(width: 148, child: socialPanel),
        pw.Expanded(
            child: pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                textAlign: pw.TextAlign.right,
                style: label)),
      ]),
    ]);
  }
}
