part of '../lotus_print_template_renderer_registry.dart';

List<pw.Widget> _policySections(
  LotusPrintTemplateRenderContext context,
) {
  final document = context.document;
  final profile = document.profile;
  final sections = document.policySections
      .where((section) => section.body.trim().isNotEmpty)
      .toList(growable: false);
  if (sections.isEmpty) return const [];
  if (document.renderPolicySectionsAsPages) {
    if (profile.isStandard) {
      return [
        document.startPolicySectionsOnNewPage
            ? pw.NewPage()
            : pw.NewPage(
                freeSpace: _LotusDocumentLayoutEngine._policyStartMinimumSpace),
        if (!document.policyPageChrome) ...[
          _standardPolicyPageHeader(document, context.textRenderer),
          pw.SizedBox(height: 8),
        ],
        for (var index = 0; index < sections.length; index++) ...[
          if (index > 0) pw.SizedBox(height: 8),
          ..._standardPolicyBody(sections[index], context),
        ],
      ];
    }
    return [
      document.startPolicySectionsOnNewPage
          ? pw.NewPage()
          : pw.NewPage(
              freeSpace: _LotusDocumentLayoutEngine._policyStartMinimumSpace),
      _policyPageHeader(document),
      pw.SizedBox(height: 14),
      for (var index = 0; index < sections.length; index++) ...[
        if (index > 0) pw.SizedBox(height: 12),
        ..._policySectionBlocks(sections[index], context),
      ],
    ];
  }
  return [
    pw.SizedBox(height: 16),
    pw.Container(
      width: double.infinity,
      padding: pw.EdgeInsets.all(profile.panelPadding),
      decoration: pw.BoxDecoration(
        color: profile.policyPanelColor,
        border: pw.Border.all(
            color: profile.borderColor, width: profile.borderWidth),
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(profile.radius)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          for (final section in sections) ...[
            pw.Text(
              section.title,
              style: pw.TextStyle(
                fontSize: profile.labelFontSize,
                fontWeight: pw.FontWeight.bold,
                color: profile.accentColor,
              ),
            ),
            pw.SizedBox(height: 2),
            ..._policyBody(section.body, context),
            pw.SizedBox(height: 7),
          ],
        ],
      ),
    ),
  ];
}

pw.Widget _standardPolicyPageHeader(
  LotusPrintableDocument document,
  LotusPdfTextRenderer textRenderer,
) {
  final title = document.title.toUpperCase();
  final bookingDocument = title.contains('BOOKING');
  final girviDocument = title.contains('GIRVI');
  final compactModuleHeader =
      bookingDocument || girviDocument || title.contains('PURCHASE');
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Container(height: 2, color: PdfColors.black),
      pw.SizedBox(height: 5),
      pw.Row(
        crossAxisAlignment: compactModuleHeader
            ? pw.CrossAxisAlignment.center
            : pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                if (!compactModuleHeader)
                  pw.Text(document.title.toUpperCase(),
                      style: pw.TextStyle(
                          fontSize: 9,
                          color: PdfColors.black,
                          fontWeight: pw.FontWeight.bold)),
                pw.Text('TERMS & CONDITIONS',
                    style: pw.TextStyle(
                        fontSize: 18,
                        color: PdfColors.black,
                        fontWeight: pw.FontWeight.bold)),
                if (title.contains('PURCHASE'))
                  pw.Text(
                    'Purchase from Customer',
                    style: pw.TextStyle(
                      fontSize: 8,
                      color: PdfColors.black,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
              ],
            ),
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.SizedBox(
                width: 200,
                child: pw.Text(
                    bookingDocument
                        ? 'BOOKING POLICY PAGE'
                        : girviDocument
                            ? 'GIRVI POLICY PAGE'
                            : title.contains('PURCHASE')
                                ? 'PURCHASE POLICY PAGE'
                                : '$title / POLICY PAGE',
                    textAlign: pw.TextAlign.right,
                    style: pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.black,
                        fontWeight: pw.FontWeight.bold)),
              ),
              pw.SizedBox(
                width: 200,
                child: pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: textRenderer.text(
                    'नियम और शर्तें',
                    maxWidth: 70,
                    style: pw.TextStyle(
                      fontSize: 13,
                      color: PdfColors.black,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      pw.SizedBox(height: 5),
      pw.Container(height: 0.8, color: PdfColors.black),
      pw.SizedBox(height: 6),
    ],
  );
}

List<pw.Widget> _standardPolicyBody(
  LotusPrintablePolicySection section,
  LotusPrintTemplateRenderContext context,
) {
  final parsed = _parseStandardPolicy(section.body);
  final bodyFontSize =
      section.title.toUpperCase().contains('GIRVI') ? 9.5 : 9.0;
  final widgets = <pw.Widget>[];
  if (parsed.englishClauses.isNotEmpty || parsed.englishExtras.isNotEmpty) {
    widgets
      ..add(_standardPolicyLanguageBar(section.title.toUpperCase(), 'ENGLISH'))
      ..add(pw.SizedBox(height: 4));
    for (final clause in parsed.englishClauses) {
      widgets.add(_standardEnglishPolicyClause(clause, bodyFontSize));
    }
    for (final line in parsed.englishExtras) {
      widgets.add(_standardPolicyParagraph(line, fontSize: bodyFontSize));
    }
  }
  if (parsed.hindiClauses.isNotEmpty || parsed.hindiExtras.isNotEmpty) {
    widgets
      ..add(pw.SizedBox(height: 3))
      ..add(_standardPolicyLanguageBar(
        section.hindiTitle.trim().isNotEmpty
            ? section.hindiTitle.trim()
            : parsed.hindiHeading.isEmpty
                ? 'नीति और शर्तें'
                : parsed.hindiHeading,
        'HINDI',
        textRenderer: context.textRenderer,
      ))
      ..add(pw.SizedBox(height: 4));
    for (final clause in parsed.hindiClauses) {
      widgets.add(_standardHindiPolicyClause(
        clause,
        context.textRenderer,
        inlineTitleAndBody: section.inlineHindiClauseTitle,
        fontSize: bodyFontSize,
      ));
    }
    for (final line in parsed.hindiExtras) {
      widgets.add(_standardPolicyParagraph(
        line,
        textRenderer: context.textRenderer,
        fontSize: bodyFontSize,
      ));
    }
  }
  return widgets;
}

typedef _StandardPolicyClause = ({String number, String text});
typedef _ParsedStandardPolicy = ({
  List<_StandardPolicyClause> englishClauses,
  List<_StandardPolicyClause> hindiClauses,
  List<String> englishExtras,
  List<String> hindiExtras,
  String hindiHeading,
});

_ParsedStandardPolicy _parseStandardPolicy(String body) {
  final englishClauses = <_StandardPolicyClause>[];
  final hindiClauses = <_StandardPolicyClause>[];
  final englishExtras = <String>[];
  final hindiExtras = <String>[];
  var englishHeadingSeen = false;
  var hindiHeading = '';
  var hindiHeadingSeen = false;
  for (final rawLine
      in body.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    final hindi = LotusPdfTextRenderer.containsDevanagari(line);
    final clauseMatch = RegExp(r'^(\d{1,2})[.)]?\s+(.+)$').firstMatch(line);
    if (clauseMatch != null) {
      final clause = (
        number: clauseMatch.group(1)!,
        text: clauseMatch.group(2)!,
      );
      (hindi ? hindiClauses : englishClauses).add(clause);
    } else if (hindi) {
      if (!hindiHeadingSeen) {
        hindiHeading = line;
        hindiHeadingSeen = true;
      } else {
        hindiExtras.add(line);
      }
    } else if (!englishHeadingSeen) {
      englishHeadingSeen = true;
    } else {
      englishExtras.add(line);
    }
  }
  return (
    englishClauses: englishClauses,
    hindiClauses: hindiClauses,
    englishExtras: englishExtras,
    hindiExtras: hindiExtras,
    hindiHeading: hindiHeading,
  );
}

Iterable<String> _standardPolicyWarmLines(
    LotusPrintableDocument document) sync* {
  if (!document.profile.isStandard) return;
  yield 'नियम और शर्तें';
  for (final section in document.policySections) {
    if (section.hindiTitle.trim().isNotEmpty) {
      yield section.hindiTitle.trim();
    }
    final parsed = _parseStandardPolicy(section.body);
    if (parsed.hindiHeading.isNotEmpty) yield parsed.hindiHeading;
    for (final clause in parsed.hindiClauses) {
      if (section.inlineHindiClauseTitle) {
        yield clause.text;
      } else {
        final delimiter = clause.text.indexOf('। ');
        if (delimiter < 0) {
          yield clause.text;
        } else {
          yield clause.text.substring(0, delimiter + 1);
          yield clause.text.substring(delimiter + 2);
        }
      }
    }
    yield* parsed.hindiExtras;
  }
}
