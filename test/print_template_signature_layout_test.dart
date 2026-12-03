import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/core/pdf/lotus_pdf_text_renderer.dart';
import 'package:lotus_erp/core/pdf/lotus_pdf_theme.dart';
import 'package:lotus_erp/features/print_templates/application/global/lotus_print_template_renderer_registry.dart';
import 'package:lotus_erp/features/print_templates/application/global/lotus_printable_document.dart';
import 'package:lotus_erp/features/print_templates/domain/print_template_pdf_profile.dart';
import 'package:lotus_erp/features/print_templates/domain/print_template_registry.dart';
import 'package:lotus_erp/features/settings/billing_setup/shop_info/domain/shop_print_information.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Signature keeps every settlement panel in the rendered PDF', () async {
    final textRenderer = await LotusPdfTextRenderer.create();
    List<pw.Widget> render(int panelCount) {
      final document = LotusPrintableDocument(
        shopProfile: ShopPrintDocumentProfile.empty,
        template: PrintTemplateRegistry.lotusSignature,
        profile: PrintTemplatePdfProfile.signature,
        title: 'Girvi Receipt',
        subtitle: '',
        documentNumberLabel: 'Receipt No',
        documentNumber: 'GRV-001',
        documentDateLabel: 'Date',
        documentDate: '2 Dec 2026',
        badgeLabel: '',
        primaryPanel: const LotusPrintablePanel(title: '', details: []),
        secondaryPanel: const LotusPrintablePanel(title: '', details: []),
        itemTable: const LotusPrintableTable(
          title: 'Items',
          headers: ['Item'],
          rows: [
            ['Gold ring'],
          ],
        ),
        settlementPanels: List.generate(
          panelCount,
          (index) => LotusPrintablePanel(
            title: 'Settlement ${index + 1}',
            details: [
              LotusPrintableDetail(
                iconKey: 'amount',
                label: 'Amount',
                value: '${index + 1}',
              ),
            ],
          ),
        ),
        policySections: const [],
        footerMessage: '',
      );
      return LotusPrintTemplateRendererRegistry.buildA4(
        templateId: PrintTemplateRegistry.lotusSignature.id,
        context: LotusPrintTemplateRenderContext(
          document: document,
          textRenderer: textRenderer,
        ),
        isDuplicateCopy: false,
      );
    }

    final firstTwo = render(2);
    final allFour = render(4);
    expect(allFour.length, firstTwo.length + 4);

    final pdf = pw.Document(theme: await LotusPdfTheme.reportTheme());
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      build: (_) => allFour,
    ));
    final bytes = await pdf.save();
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  test('Signature still renders when a linked proof photo is missing',
      () async {
    final textRenderer = await LotusPdfTextRenderer.create();
    final document = LotusPrintableDocument(
      shopProfile: ShopPrintDocumentProfile.empty,
      template: PrintTemplateRegistry.lotusSignature,
      profile: PrintTemplatePdfProfile.signature,
      title: 'Girvi Receipt',
      subtitle: '',
      documentNumberLabel: 'Receipt No',
      documentNumber: 'GRV-002',
      documentDateLabel: 'Date',
      documentDate: '2 Dec 2026',
      badgeLabel: '',
      primaryPanel: LotusPrintablePanel(
        title: 'Customer',
        photoPath: 'missing-proof-photo-for-test.jpg',
        photoLabel: 'Identity Proof',
        details: [
          LotusPrintableDetail(
            iconKey: 'customer',
            label: 'Address',
            value: List.filled(45, 'Document address detail').join(' '),
            multiline: true,
          ),
        ],
      ),
      secondaryPanel: const LotusPrintablePanel(title: '', details: []),
      itemTable: const LotusPrintableTable(
        title: 'Items',
        headers: ['Item'],
        rows: [
          ['Gold ring'],
        ],
      ),
      settlementPanels: const [],
      policySections: const [],
      footerMessage: '',
    );
    final pdf = pw.Document(theme: await LotusPdfTheme.reportTheme());
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      build: (_) => LotusPrintTemplateRendererRegistry.buildA4(
        templateId: PrintTemplateRegistry.lotusSignature.id,
        context: LotusPrintTemplateRenderContext(
          document: document,
          textRenderer: textRenderer,
        ),
        isDuplicateCopy: false,
      ),
    ));
    final bytes = await pdf.save();
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
