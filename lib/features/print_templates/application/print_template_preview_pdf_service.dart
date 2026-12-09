import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/pdf/lotus_pdf_text_renderer.dart';
import '../../../core/pdf/lotus_pdf_theme.dart';
import '../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import '../../sales_pos/application/pdf/pos_invoice_pdf_builder.dart';
import '../../settings/billing_setup/shop_info/domain/shop_print_information.dart';
import '../domain/print_template_registry.dart';
import 'global/lotus_print_template_renderer_registry.dart';
import 'preview/print_template_preview_fixtures.dart';

/// Builds sample documents through the same renderers used for issued PDFs.
class PrintTemplatePreviewPdfService {
  Future<Uint8List> build({
    required PrintTemplateDefinition template,
    required PrintTemplateDocumentType documentType,
    PdfPageFormat pageFormat = PdfPageFormat.a4,
    ShopPrintDocumentProfile? shopProfile,
  }) async {
    if (!template.supports(documentType)) {
      throw ArgumentError.value(documentType, 'documentType',
          '${template.shortName} does not support this document');
    }

    final profile = shopProfile ?? ShopPrintDocumentProfile.empty;
    if (documentType == PrintTemplateDocumentType.salesInvoice) {
      final invoice = PrintTemplatePreviewFixtures.salesInvoice(profile);
      try {
        return await const PosInvoicePdfBuilder().build(
          invoice: invoice,
          options: PosInvoicePdfBuildOptions(
            format: PrintFormat.a4,
            copies: 1,
            includeDuplicateStamp: false,
            metalPrintSettings: PrintTemplatePreviewFixtures.salesPrintSettings,
            templateId: template.id,
          ),
        );
      } finally {
        for (final item in invoice.saleItems) {
          item.dispose();
        }
      }
    }

    final document = PrintTemplatePreviewFixtures.document(
      template: template,
      documentType: documentType,
      shopProfile: profile,
    );
    final textRenderer = await LotusPdfTextRenderer.create();
    await LotusPrintTemplateRendererRegistry.warmPolicyText(
      document,
      textRenderer,
    );
    final pdf = pw.Document(
      theme: await LotusPdfTheme.reportTheme(),
      title: '${template.shortName} ${documentType.label} preview',
      author: profile.primaryName.isEmpty ? 'Lotus ERP' : profile.primaryName,
      creator: 'Lotus ERP',
    );
    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: pageFormat,
          margin: document.profile.isStandard
              ? const pw.EdgeInsets.fromLTRB(22, 23, 22, 23)
              : const pw.EdgeInsets.all(24),
        ),
        header: (context) {
          if (!document.profile.isStandard ||
              !document.policyPageChrome ||
              context.pageNumber <= 1) {
            return pw.SizedBox();
          }
          return LotusPrintTemplateRendererRegistry.standardPolicyPageHeader(
            document,
            textRenderer,
          );
        },
        footer: (context) {
          if (!document.profile.isStandard ||
              !document.policyPageChrome ||
              context.pageNumber <= 1) {
            return pw.SizedBox();
          }
          return LotusPrintTemplateRendererRegistry.standardPolicyPageFooter(
            document,
            context,
          );
        },
        build: (_) => LotusPrintTemplateRendererRegistry.buildA4(
          templateId: template.id,
          context: LotusPrintTemplateRenderContext(
            document: document,
            textRenderer: textRenderer,
          ),
          isDuplicateCopy: false,
        ),
      ),
    );
    return pdf.save();
  }
}
