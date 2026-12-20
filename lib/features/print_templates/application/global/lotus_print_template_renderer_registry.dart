import 'dart:io';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../core/formatting/invoice_address_formatter.dart';
import '../../../../core/printing/standard_signature_image.dart';
import '../../../../core/pdf/lotus_pdf_text_renderer.dart';
import '../../../../core/logging/app_logger.dart';
import '../../domain/print_template_registry.dart';
import '../../domain/print_template_pdf_profile.dart';
import '../standard/lotus_standard_header_primitives.dart';
import 'lotus_printable_document.dart';

part 'layout/headers.dart';
part 'layout/panels.dart';
part 'layout/policy.dart';
part 'layout/footers.dart';
part 'layout/details.dart';
part 'layout/assets.dart';
part 'layout/lotus_standard.dart';
part 'layout/lotus_standard_interest_receipt.dart';
part 'layout/lotus_standard_release_receipt.dart';
part 'layout/policy_clauses.dart';
part 'layout/policy_body.dart';
part 'layout/panels_signature_proof.dart';
part 'layout/footers_legal_text.dart';

const _lotusDetailDangerTextColor = PdfColor.fromInt(0xFFB91C1C);

class LotusPrintTemplateRenderContext {
  final LotusPrintableDocument document;
  final LotusPdfTextRenderer textRenderer;

  const LotusPrintTemplateRenderContext({
    required this.document,
    required this.textRenderer,
  });
}

typedef LotusPrintTemplateRenderer = List<pw.Widget> Function(
  LotusPrintTemplateRenderContext context, {
  required bool isDuplicateCopy,
});

class LotusPrintTemplateRendererRegistry {
  LotusPrintTemplateRendererRegistry._();

  static final Map<String, LotusPrintTemplateRenderer> _a4Renderers = {
    PrintTemplateRegistry.defaultTemplateId:
        _LotusDocumentLayoutEngine.buildStandard,
    PrintTemplateRegistry.lotusEconomy.id:
        _LotusDocumentLayoutEngine.buildStandard,
    PrintTemplateRegistry.lotusSignature.id:
        _LotusDocumentLayoutEngine.buildSignature,
    PrintTemplateRegistry.lotusStandard.id: _buildLotusStandard,
  };

  static Future<void> warmPolicyText(
    LotusPrintableDocument document,
    LotusPdfTextRenderer textRenderer,
  ) async {
    final footerLines = document.footerMessage
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .split('\n');
    final lines = [
      ...document.policySections.expand((section) => section.body.split('\n')),
      ..._standardPolicyWarmLines(document),
      ...document.customerDeclaration.split('\n'),
      ...footerLines,
    ].map((line) => line.trimRight()).where((line) => line.isNotEmpty).toSet();
    if (lines.isEmpty) return;
    final specs = <LotusPdfTextSpec>[
      LotusPdfTextSpec(
        fontSize: document.profile.policyFontSize,
        color: document.profile.bodyTextColor,
        bold: false,
        maxWidth: 500,
      ),
      LotusPdfTextSpec(
        fontSize: _LotusDocumentLayoutEngine._policyEnglishFontSize,
        color: document.profile.bodyTextColor,
        bold: true,
        maxWidth: 456,
      ),
      LotusPdfTextSpec(
        fontSize: _LotusDocumentLayoutEngine._policyHindiFontSize,
        color: document.profile.bodyTextColor,
        bold: true,
        maxWidth: 456,
      ),
      LotusPdfTextSpec(
        fontSize: _LotusDocumentLayoutEngine._legalFooterFontSize,
        color: document.profile.bodyTextColor,
        bold: false,
        maxWidth: 500,
      ),
    ];
    if (document.profile.isStandard) {
      specs.add(const LotusPdfTextSpec(
        fontSize: 9,
        color: PdfColors.black,
        bold: true,
        maxWidth: 500,
      ));
      specs.add(const LotusPdfTextSpec(
        fontSize: 9,
        color: PdfColors.black,
        bold: true,
        maxWidth: 520,
      ));
      specs.add(const LotusPdfTextSpec(
        fontSize: 9.5,
        color: PdfColors.black,
        bold: true,
        maxWidth: 520,
      ));
      specs.addAll(const [
        LotusPdfTextSpec(
          fontSize: 9,
          color: PdfColors.black,
          bold: true,
          maxWidth: 474,
        ),
        LotusPdfTextSpec(
          fontSize: 13,
          color: PdfColors.black,
          bold: true,
          maxWidth: 400,
        ),
        LotusPdfTextSpec(
          fontSize: 13,
          color: PdfColors.black,
          bold: true,
          maxWidth: 70,
        ),
        LotusPdfTextSpec(
          fontSize: 13,
          color: PdfColors.black,
          bold: true,
          maxWidth: 180,
        ),
        LotusPdfTextSpec(
          fontSize: 8.7,
          color: PdfColors.black,
          bold: true,
          maxWidth: 500,
        ),
        LotusPdfTextSpec(
          fontSize: 9.1,
          color: PdfColors.black,
          bold: true,
          maxWidth: 500,
        ),
      ]);
    }
    await textRenderer.warmTextLines(
      lines,
      specs: specs,
    );
  }

  static List<pw.Widget> buildA4({
    required String templateId,
    required LotusPrintTemplateRenderContext context,
    required bool isDuplicateCopy,
  }) {
    final resolvedTemplate = PrintTemplateRegistry.byId(templateId);
    final renderer = _a4Renderers[resolvedTemplate.id] ??
        _a4Renderers[PrintTemplateRegistry.defaultTemplateId]!;
    return renderer(context, isDuplicateCopy: isDuplicateCopy);
  }

  static pw.Widget standardPolicyPageHeader(
    LotusPrintableDocument document,
    LotusPdfTextRenderer textRenderer,
  ) =>
      _standardPolicyPageHeader(document, textRenderer);

  static pw.Widget standardPolicyPageFooter(
    LotusPrintableDocument document,
    pw.Context context,
  ) =>
      _standardPolicyPageFooter(document, context);
}

class _LotusDocumentLayoutEngine {
  static const double _policyEnglishFontSize = 12.6;
  static const double _policyHindiFontSize = 12.0;
  static const double _legalFooterFontSize = 7.6;
  static const double _policyStartMinimumSpace = 190;

  static List<pw.Widget> buildStandard(
    LotusPrintTemplateRenderContext context, {
    required bool isDuplicateCopy,
  }) {
    final document = context.document;
    final profile = document.profile;
    return [
      if (isDuplicateCopy) _duplicateStamp(profile),
      _standardHeader(document),
      if (_hasPanelDetails(document.primaryPanel)) ...[
        pw.SizedBox(height: profile.sectionGap),
        _panel(document.primaryPanel, profile),
      ],
      if (_hasPanelDetails(document.secondaryPanel)) ...[
        pw.SizedBox(height: profile.sectionGap),
        _panel(document.secondaryPanel, profile),
      ],
      pw.SizedBox(height: profile.sectionGap),
      _itemTable(document.itemTable, profile),
      pw.SizedBox(height: profile.sectionGap),
      for (final panel
          in document.settlementPanels.where(_hasPanelDetails)) ...[
        _panel(panel, profile),
        pw.SizedBox(height: profile.sectionGap),
      ],
      ..._policySections(context),
      _footer(context),
    ];
  }

  static List<pw.Widget> buildSignature(
    LotusPrintTemplateRenderContext context, {
    required bool isDuplicateCopy,
  }) {
    final document = context.document;
    final profile = document.profile;
    final proofPhotoPanel = _signatureProofPhotoPanel(document);
    final proofPhotoCard = proofPhotoPanel == null
        ? null
        : _signatureProofPhotoCard(proofPhotoPanel, profile);
    final primaryPanel = _panelWithoutPhoto(document.primaryPanel);
    final secondaryPanel = _panelWithoutPhoto(document.secondaryPanel);
    final hasPrimaryPanel = _hasPanelDetails(primaryPanel);
    final hasSecondaryPanel = _hasPanelDetails(secondaryPanel);
    final settlementPanels = document.settlementPanels
        .where(_hasPanelDetails)
        .toList(growable: false);
    if (document.itemTable.rows.length > 12) {
      return [
        if (isDuplicateCopy) _duplicateStamp(profile),
        pw.Container(
          padding: const pw.EdgeInsets.fromLTRB(14, 16, 14, 12),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: profile.accentColor, width: 0.9),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Column(
            children: [
              _signatureHeader(document),
              pw.SizedBox(height: 14),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  if (hasPrimaryPanel)
                    pw.Expanded(child: _signaturePanel(primaryPanel, profile)),
                  if (hasPrimaryPanel && hasSecondaryPanel)
                    pw.SizedBox(width: 14),
                  if (hasSecondaryPanel)
                    pw.Expanded(
                        child: _signaturePanel(secondaryPanel, profile)),
                ],
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 14),
        _sectionTitle(document.itemTable.title, profile),
        pw.SizedBox(height: 8),
        for (var start = 0;
            start < document.itemTable.rows.length;
            start += 8) ...[
          if (start > 0) pw.SizedBox(height: 7),
          pw.Inseparable(
            child: _itemTable(
              LotusPrintableTable(
                title: document.itemTable.title,
                headers: document.itemTable.headers,
                rows: document.itemTable.rows.sublist(
                  start,
                  start + 8 < document.itemTable.rows.length
                      ? start + 8
                      : document.itemTable.rows.length,
                ),
              ),
              profile,
            ),
          ),
        ],
        pw.SizedBox(height: 14),
        if (settlementPanels.isNotEmpty || proofPhotoCard != null)
          _signatureSettlementAndProofRow(
            settlementPanels.take(2).toList(growable: false),
            proofPhotoCard,
            profile,
          ),
        for (final panel in settlementPanels.skip(2)) ...[
          pw.SizedBox(height: profile.sectionGap),
          _signaturePanel(panel, profile),
        ],
        ..._policySections(context),
        _footer(context),
      ];
    }
    return [
      if (isDuplicateCopy) _duplicateStamp(profile),
      pw.Container(
        padding: const pw.EdgeInsets.fromLTRB(14, 16, 14, 12),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: profile.accentColor, width: 0.9),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _signatureHeader(document),
            pw.SizedBox(height: 14),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                if (hasPrimaryPanel)
                  pw.Expanded(
                    child: _signaturePanel(primaryPanel, profile),
                  ),
                if (hasPrimaryPanel && hasSecondaryPanel)
                  pw.SizedBox(width: 14),
                if (hasSecondaryPanel)
                  pw.Expanded(
                    child: _signaturePanel(secondaryPanel, profile),
                  ),
              ],
            ),
            pw.SizedBox(height: 14),
            _sectionTitle(document.itemTable.title, profile),
            pw.SizedBox(height: 8),
            _itemTable(document.itemTable, profile),
            pw.SizedBox(height: 14),
            if (settlementPanels.isNotEmpty || proofPhotoCard != null)
              _signatureSettlementAndProofRow(
                settlementPanels.take(2).toList(growable: false),
                proofPhotoCard,
                profile,
              ),
          ],
        ),
      ),
      for (final panel in settlementPanels.skip(2)) ...[
        pw.SizedBox(height: profile.sectionGap),
        _signaturePanel(panel, profile),
      ],
      ..._policySections(context),
      _footer(context),
    ];
  }
}
