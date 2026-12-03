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
