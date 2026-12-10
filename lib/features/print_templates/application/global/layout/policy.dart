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

pw.Widget _standardPolicyLanguageBar(
  String title,
  String language, {
  LotusPdfTextRenderer? textRenderer,
}) =>
    pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: const pw.BoxDecoration(
        border:
            pw.Border(bottom: pw.BorderSide(color: PdfColors.black, width: 1)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          textRenderer == null
              ? pw.Text(title,
                  style: pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.black,
                    fontWeight: pw.FontWeight.bold,
                  ))
              : textRenderer.text(
                  title,
                  maxWidth: 400,
                  style: pw.TextStyle(
                    fontSize: 13,
                    color: PdfColors.black,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
          pw.Text(language,
              style: pw.TextStyle(
                fontSize: 9,
                color: PdfColors.black,
                fontWeight: pw.FontWeight.bold,
              )),
        ],
      ),
    );

pw.Widget _standardEnglishPolicyClause(
    _StandardPolicyClause clause, double fontSize) {
  final delimiter = clause.text.indexOf('. ');
  final title = delimiter < 0 ? '' : clause.text.substring(0, delimiter + 1);
  final content =
      delimiter < 0 ? clause.text : clause.text.substring(delimiter + 2);
  return pw.Padding(
    padding: pw.EdgeInsets.zero,
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _standardPolicyNumber(clause.number, fontSize),
        pw.SizedBox(width: 7),
        pw.Expanded(
          child: pw.RichText(
            text: pw.TextSpan(
              style: pw.TextStyle(
                fontSize: fontSize,
                color: PdfColors.black,
                fontWeight: pw.FontWeight.bold,
              ),
              children: [
                if (title.isNotEmpty) pw.TextSpan(text: '$title '),
                pw.TextSpan(text: content),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

pw.Widget _standardHindiPolicyClause(
  _StandardPolicyClause clause,
  LotusPdfTextRenderer textRenderer, {
  bool inlineTitleAndBody = false,
  double fontSize = 9,
}) {
  final delimiter = clause.text.indexOf('। ');
  final title = delimiter < 0 ? '' : clause.text.substring(0, delimiter + 1);
  final content =
      delimiter < 0 ? clause.text : clause.text.substring(delimiter + 2);
  return pw.Padding(
    padding: pw.EdgeInsets.zero,
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _standardPolicyNumber(clause.number, fontSize),
        pw.SizedBox(width: 7),
        pw.Expanded(
          child: inlineTitleAndBody
              ? textRenderer.text(
                  clause.text,
                  maxWidth: 520,
                  style: pw.TextStyle(
                    fontSize: fontSize,
                    color: PdfColors.black,
                    fontWeight: pw.FontWeight.bold,
                  ),
                )
              : pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    if (title.isNotEmpty)
                      textRenderer.text(
                        title,
                        maxWidth: 520,
                        style: pw.TextStyle(
                          fontSize: fontSize,
                          color: PdfColors.black,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    textRenderer.text(
                      content,
                      maxWidth: 520,
                      style: pw.TextStyle(
                        fontSize: fontSize,
                        color: PdfColors.black,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    ),
  );
}

pw.Widget _standardPolicyNumber(String number, double fontSize) => pw.SizedBox(
      width: 22,
      child: pw.Text(number,
          style: pw.TextStyle(
            fontSize: fontSize,
            color: PdfColors.black,
            fontWeight: pw.FontWeight.bold,
          )),
    );

pw.Widget _standardPolicyParagraph(
  String text, {
  LotusPdfTextRenderer? textRenderer,
  double fontSize = 9,
}) {
  final style = pw.TextStyle(
    fontSize: fontSize,
    color: PdfColors.black,
    fontWeight: pw.FontWeight.bold,
  );
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 2.5),
    child: textRenderer == null
        ? pw.Text(text, style: style)
        : textRenderer.text(text, maxWidth: 520, style: style),
  );
}

pw.Widget _standardPolicyPageFooter(
  LotusPrintableDocument document,
  pw.Context context,
) {
  final pageNote = 'This page forms part of the '
      '${document.title.trim().toLowerCase()}.';
  final footerTextStyle = pw.TextStyle(
    fontSize: 9,
    color: PdfColors.black,
    fontWeight: pw.FontWeight.bold,
  );
  final signature =
      StandardSignatureImage.load(document.shopProfile.signaturePath);
  final shopName = document.shopProfile.primaryName.trim();
  final girviDocument = document.title.toUpperCase().contains('GIRVI');
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Container(height: 0.7, color: PdfColors.black),
      pw.SizedBox(height: 8),
      _standardSignatureRow(document, signature),
      pw.SizedBox(height: 5),
      pw.Container(height: 0.7, color: PdfColors.black),
      pw.SizedBox(height: 4),
      pw.Center(
        child: pw.Column(
          children: [
            pw.Text(
                shopName.isEmpty
                    ? 'Thank you for choosing us.'
                    : 'Thank you for choosing $shopName.',
                style: footerTextStyle),
            pw.Text('Your Trust. Our Commitment.', style: footerTextStyle),
            pw.Text(
              girviDocument
                  ? 'Please retain this Girvi receipt for interest payments and redemption.'
                  : 'Please retain this invoice for future transactions.',
              style: footerTextStyle,
            ),
          ],
        ),
      ),
      pw.SizedBox(height: 4),
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(pageNote, style: footerTextStyle),
          pw.Text('Page ${context.pageNumber} of ${context.pagesCount}',
              style: footerTextStyle),
        ],
      ),
    ],
  );
}

pw.Widget _policyPageHeader(LotusPrintableDocument document) {
  final profile = document.profile;
  final shopName = _shopName(document);
  final isGirviDocument = _isGirviDocument(document);
  final headerTitle = isGirviDocument
      ? 'PLEDGE TERMS & CUSTOMER CONSENT'
      : 'METAL PURCHASE POLICY';
  return pw.Container(
    width: double.infinity,
    padding: const pw.EdgeInsets.fromLTRB(14, 12, 14, 12),
    decoration: pw.BoxDecoration(
      color: profile.policyPanelColor,
      border: pw.Border.all(color: profile.accentColor, width: 0.9),
      borderRadius: pw.BorderRadius.circular(8),
    ),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        _iconBadge('policy', profile, size: 28, padding: 4),
        pw.SizedBox(width: 10),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                headerTitle,
                style: pw.TextStyle(
                  fontSize: 15,
                  fontWeight: pw.FontWeight.bold,
                  color: profile.bodyTextColor,
                  letterSpacing: 0.2,
                ),
              ),
              if (!isGirviDocument && shopName.isNotEmpty) ...[
                pw.SizedBox(height: 2),
                pw.Text(
                  shopName,
                  style: pw.TextStyle(
                    fontSize: 9.8,
                    color: profile.bodyTextColor,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

List<pw.Widget> _policySectionBlocks(
  LotusPrintablePolicySection section,
  LotusPrintTemplateRenderContext context,
) {
  final profile = context.document.profile;
  final groups = _policyBilingualGroups(section.body);
  if (groups.isEmpty) return const [];
  final leadingGroups = groups.take(1).toList(growable: false);
  final remainingGroups = groups.skip(1).toList(growable: false);
  final remainingChunks = _policyBodyChunks(remainingGroups);
  final hasRemainingChunks = remainingChunks.isNotEmpty;

  return [
    pw.Inseparable(
      child: pw.Column(
        children: [
          _policySectionHeader(section.title, profile),
          _policyBodyBlock(
            leadingGroups,
            context,
            isLastChunk: !hasRemainingChunks,
          ),
        ],
      ),
    ),
    for (var index = 0; index < remainingChunks.length; index++)
      _policyBodyBlock(
        remainingChunks[index],
        context,
        isLastChunk: index == remainingChunks.length - 1,
      ),
  ];
}

pw.Widget _policySectionHeader(String title, PrintTemplatePdfProfile profile) {
  return pw.Container(
    width: double.infinity,
    padding: const pw.EdgeInsets.fromLTRB(11, 8, 11, 8),
    decoration: pw.BoxDecoration(
      color: profile.policyPanelColor,
      border: pw.Border.all(color: profile.accentColor, width: 0.85),
      borderRadius: const pw.BorderRadius.only(
        topLeft: pw.Radius.circular(8),
        topRight: pw.Radius.circular(8),
      ),
    ),
    child: pw.Row(
      children: [
        _iconBadge(_sectionIconKey(title), profile, size: 24, padding: 4),
        pw.SizedBox(width: 10),
        pw.Expanded(
          child: pw.Text(
            title.toUpperCase(),
            maxLines: 1,
            overflow: pw.TextOverflow.clip,
            style: pw.TextStyle(
              fontSize: 13.4,
              fontWeight: pw.FontWeight.bold,
              color: profile.bodyTextColor,
              letterSpacing: 0.25,
            ),
          ),
        ),
      ],
    ),
  );
}

pw.Widget _policyBodyBlock(
  List<List<String>> groups,
  LotusPrintTemplateRenderContext context, {
  required bool isLastChunk,
}) {
  final profile = context.document.profile;
  return pw.Container(
    width: double.infinity,
    padding: const pw.EdgeInsets.fromLTRB(12, 8, 12, 7),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: profile.accentColor, width: 0.85),
      borderRadius: isLastChunk
          ? const pw.BorderRadius.only(
              bottomLeft: pw.Radius.circular(8),
              bottomRight: pw.Radius.circular(8),
            )
          : null,
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: groups
          .map((group) => _policyBulletGroup(group, context))
          .toList(growable: false),
    ),
  );
}

pw.Widget _policyBulletGroup(
  List<String> lines,
  LotusPrintTemplateRenderContext context,
) {
  final profile = context.document.profile;
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 4.5),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(
          width: 3.8,
          height: 3.8,
          margin: const pw.EdgeInsets.only(top: 6.2, right: 8),
          decoration: pw.BoxDecoration(
            color: profile.accentColor,
            shape: pw.BoxShape.circle,
          ),
        ),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              for (var index = 0; index < lines.length; index++)
                pw.Padding(
                  padding: pw.EdgeInsets.only(top: index == 0 ? 0 : 2),
                  child: context.textRenderer.text(
                    lines[index],
                    maxWidth: 456,
                    style: pw.TextStyle(
                      fontSize: _containsDevanagari(lines[index])
                          ? _LotusDocumentLayoutEngine._policyHindiFontSize
                          : _LotusDocumentLayoutEngine._policyEnglishFontSize,
                      color: profile.bodyTextColor,
                      fontWeight: pw.FontWeight.bold,
                      lineSpacing: 1.05,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

List<List<String>> _policyBilingualGroups(String body) {
  final groups = <List<String>>[];
  var current = <String>[];

  void flush() {
    if (current.isEmpty) return;
    groups.add(current);
    current = <String>[];
  }

  for (final rawLine in _policyLines(body)) {
    final line = rawLine.trim();
    if (line.isEmpty) {
      flush();
      continue;
    }

    final isTranslationLine = _containsDevanagari(line);
    final currentHasTranslation = current.any(_containsDevanagari);
    final shouldStartNewGroup = current.isEmpty ||
        (!isTranslationLine && current.isNotEmpty) ||
        (isTranslationLine && currentHasTranslation);

    if (shouldStartNewGroup) {
      flush();
    }
    current.add(line);
  }

  flush();
  return groups;
}

List<String> _policyLines(String value) {
  return value
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n')
      .map((line) => line.trimRight())
      .toList(growable: false);
}

List<List<List<String>>> _policyBodyChunks(List<List<String>> groups) {
  const groupsPerChunk = 12;
  final chunks = <List<List<String>>>[];
  for (var start = 0; start < groups.length; start += groupsPerChunk) {
    final end = (start + groupsPerChunk).clamp(0, groups.length);
    chunks.add(groups.sublist(start, end));
  }
  return chunks;
}

bool _containsDevanagari(String value) {
  return RegExp(r'[\u0900-\u097F]').hasMatch(value);
}

List<pw.Widget> _policyBody(
  String body,
  LotusPrintTemplateRenderContext context,
) {
  final profile = context.document.profile;
  final textStyle = pw.TextStyle(
    fontSize: profile.policyFontSize,
    color: profile.bodyTextColor,
    lineSpacing: 1.3,
  );
  return [
    for (final line
        in body.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n'))
      if (line.trim().isEmpty)
        pw.SizedBox(height: 4)
      else
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 2.5),
          child: context.textRenderer.text(
            line.trimRight(),
            style: textStyle,
            maxWidth: 500,
          ),
        ),
  ];
}
