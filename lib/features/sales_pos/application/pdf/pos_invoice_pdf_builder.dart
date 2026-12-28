import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../core/pdf/lotus_pdf_theme.dart';
import '../../../../features/print_templates/domain/print_template_registry.dart';
import '../../../../features/sales_pos/domain/services/pos_invoice_file_naming.dart';
import '../../../../features/sales_pos/domain/services/pos_payment_labels.dart';
import '../../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import '../../../../models/sales_orders/sales_pos_models/sales_pos_models.dart';
import '../services/pos_invoice_scope_service.dart';
import 'pos_invoice_details.dart';
import 'pos_invoice_financial_breakdown.dart';
import 'pos_invoice_policy_copy.dart';
import 'pos_invoice_policy_style.dart';
import 'pos_invoice_quantity_text.dart';
import 'pos_invoice_print_config.dart';
import 'pos_invoice_pdf_text_renderer.dart';
import 'pos_invoice_pdf_value_formatter.dart';
import 'pos_invoice_shop_print_blocks.dart';
import 'pos_invoice_shop_header_details.dart';
import 'pos_invoice_tax_display_policy.dart';
import 'pos_invoice_template_renderer_registry.dart';
import 'signature/signature_style.dart';
import 'standard/standard_invoice_footer.dart';
import 'standard/standard_policy_pdf_layout.dart';
part 'document/policy_assets.dart';
part 'document/page_layout.dart';
part 'document/a4_items.dart';
part 'document/purity_format.dart';
part 'document/payments.dart';
part 'document/policy_pages.dart';
part 'document/thermal_items.dart';
part 'document/thermal_totals.dart';

class PosInvoicePdfBuildOptions {
  final PrintFormat format;
  final int copies;
  final bool includeDuplicateStamp;
  final MetalType? activeMetal;
  final bool includeAllMetals;
  final String templateId;
  final Map<MetalType, BillSettings> metalPrintSettings;
  final String watermarkText;
  final PdfColor watermarkColor;
  final bool suppressPaymentSettlement;

  const PosInvoicePdfBuildOptions({
    required this.format,
    required this.copies,
    required this.includeDuplicateStamp,
    required this.metalPrintSettings,
    this.templateId = PrintTemplateRegistry.defaultTemplateId,
    this.activeMetal,
    this.includeAllMetals = false,
    this.watermarkText = '',
    this.watermarkColor = PdfColors.red,
    this.suppressPaymentSettlement = false,
  });
}

class PosInvoicePdfBuilder {
  final PosInvoiceScopeService _scopeService;

  const PosInvoicePdfBuilder({
    PosInvoiceScopeService scopeService = const PosInvoiceScopeService(),
  }) : _scopeService = scopeService;

  Future<Uint8List> build({
    required PosInvoiceModel invoice,
    required PosInvoicePdfBuildOptions options,
  }) async {
    final textRenderer = await PosInvoicePdfTextRenderer.create();
    return _PosInvoicePdfDocumentBuilder(
      scopeService: _scopeService,
      options: options,
      textRenderer: textRenderer,
    ).build(invoice);
  }
}

class _PosInvoicePdfDocumentBuilder {
  static const PdfColor _pdfTextColor = PdfColors.black;
  static const PdfColor _pdfMutedTextColor = PdfColors.black;
  static const PdfColor _pdfBorderColor = PdfColors.grey600;
  static const PdfColor _pdfLightBorderColor = PdfColors.grey500;
  static const PdfColor _pdfSoftFillColor = PdfColors.grey100;
  static const PdfColor _pdfHeaderFillColor = PdfColors.grey200;
  static const double _pdfShopTitleSize = 22;
  static const double _pdfTitleSize = 15;
  static const double _pdfCustomerNameSize = 13.5;
  static const double _pdfBodySize = 10.5;
  static const double _pdfLabelSize = 9.5;
  static const double _pdfTableHeaderSize = 9.2;
  static const double _pdfTableCellSize = 9;
  static const double _pdfTotalSize = 10.5;
  static const double _pdfGrandLabelSize = 12.5;
  static const double _pdfGrandValueSize = 13.5;
  static const double _pdfPolicyTitleSize = 12.6;
  static const double _pdfPolicyBodySize = 11.7;

  final PosInvoiceScopeService scopeService;
  final PosInvoicePdfBuildOptions options;
  final PosInvoicePdfTextRenderer textRenderer;

  const _PosInvoicePdfDocumentBuilder({
    required this.scopeService,
    required this.options,
    required this.textRenderer,
  });

  Future<Uint8List> build(PosInvoiceModel invoice) async {
    final doc = pw.Document(
      title: PosInvoiceFileNaming.pdfBaseName(invoice),
      author: invoice.shopName,
      creator: 'Lotus ERP',
      subject: 'Sales invoice ${invoice.invoiceNumber}',
      theme: await LotusPdfTheme.reportTheme(),
    );
    final pageFormat = _pageFormatFor(options.format);
    final scopedInvoices = options.includeAllMetals
        ? scopeService.scopedInvoicesForAllMetals(invoice)
        : [
            scopeService.scopedInvoiceForMetal(
              invoice,
              options.activeMetal,
            ),
          ];
    await _warmPolicyText(scopedInvoices, pageFormat);

    for (int i = 0; i < options.copies; i++) {
      for (final scopedInvoice in scopedInvoices) {
        _addInvoicePage(
          doc,
          scopedInvoice,
          options.format,
          pageFormat,
          copyIndex: i,
        );
      }
    }
    return doc.save();
  }
}
