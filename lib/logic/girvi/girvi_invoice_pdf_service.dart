import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/pdf/girvi_recovery_watermark.dart';
import '../../core/pdf/girvi_release_watermark.dart';
import '../../core/pdf/lotus_pdf_theme.dart';
import '../../core/pdf/lotus_pdf_text_renderer.dart';
import '../../features/print_templates/application/global/lotus_print_template_renderer_registry.dart';
import '../../features/print_templates/application/global/lotus_printable_document.dart';
import '../../features/print_templates/domain/print_template_pdf_profile.dart';
import '../../features/print_templates/domain/print_template_registry.dart';
import '../../features/settings/billing_setup/shop_info/domain/shop_print_information.dart';
import '../../models/girvi/girvi_invoice_draft.dart';
import '../../models/girvi/girvi_invoice_branding.dart';
import '../../models/girvi/girvi_interest_calculator.dart';
import '../../models/girvi/girvi_loan_model.dart';
import '../../models/setting/billing_setup/girvi_billing_model.dart';
import 'girvi_interest_period_text.dart';
import 'girvi_receipt_financial_summary.dart';

part 'girvi_invoice_pdf_render_sections.dart';
part 'girvi_invoice_pdf_table_sections.dart';
part 'girvi_invoice_pdf_detail_sections.dart';
part 'girvi_invoice_pdf_media_sections.dart';
part 'girvi_invoice_pdf_appendix_pages.dart';
part 'girvi_invoice_pdf_standard_receipts.dart';
part 'girvi_invoice_pdf_interest_sections.dart';
part 'girvi_invoice_pdf_release_sections.dart';
part 'girvi_invoice_pdf_models.dart';
part 'loan_invoice/policy_and_branding.dart';
part 'loan_invoice/loan_panels.dart';
part 'loan_invoice/document_layout.dart';
part 'girvi_invoice_pdf_render_sections_loan_details.dart';

enum GirviInvoiceFormat {
  a4,
  compactA5;

  String get label => this == a4 ? 'A4 Size' : 'A5 Landscape Receipt';

  String get subtitle =>
      this == a4 ? 'Premium full-page invoice' : 'Compact A5 sheet copy';

  PdfPageFormat get pageFormat =>
      this == a4 ? PdfPageFormat.a4 : PdfPageFormat.a5.landscape;
}

class GirviInvoicePdfService {
  /// The document assembler applies the closure stamp after merging pages.
  Future<Uint8List> buildLifecycleAppendix({
    required GirviInvoiceDraft draft,
    String templateId = PrintTemplateRegistry.defaultTemplateId,
  }) =>
      buildLifecycleAppendixWithBranding(
        draft: draft,
        templateId: templateId,
        branding: GirviInvoiceBranding.fallback,
        settings: GirviBillingModel.defaults,
      );

  Future<Uint8List> buildLifecycleAppendixWithBranding({
    required GirviInvoiceDraft draft,
    required String templateId,
    required GirviInvoiceBranding branding,
    GirviBillingModel settings = const GirviBillingModel(),
  }) async {
    final pdf = pw.Document(theme: await LotusPdfTheme.reportTheme());
    final textRenderer = await LotusPdfTextRenderer.create();
    _appendLifecycleReceiptPages(
      pdf: pdf,
      draft: draft,
      profile: PrintTemplatePdfProfile.forTemplate(templateId),
      duplicateCopy: false,
      shopProfile: _shopProfileFromBranding(branding),
      textRenderer: textRenderer,
      settings: settings,
      includeWatermark: false,
    );
    return pdf.save();
  }

  static final _amountFormat = NumberFormat('#,##,##0.00', 'en_IN');
  static final _wholeAmountFormat = NumberFormat('#,##,##0', 'en_IN');
  static final _compactAmountFormat = NumberFormat('#,##,##0', 'en_IN');
  static final _dateFormat = DateFormat('dd MMM yyyy');

  static const _navy = PdfColor.fromInt(0xFF172437);
  static const _navySoft = PdfColor.fromInt(0xFF22344E);
  static const _gold = PdfColor.fromInt(0xFFC89421);
  static const _goldLight = PdfColor.fromInt(0xFFFBF6E9);
  static const _ink = PdfColor.fromInt(0xFF172033);
  static const _muted = PdfColor.fromInt(0xFF111111);
  static const _line = PdfColor.fromInt(0xFFD8DEE8);
  static const _surface = PdfColor.fromInt(0xFFF6F8FB);
  static const _pledgeTermsTitle = 'GIRVI POLICY';
  static const _customerConsentTitle = 'Customer Consent';

  static const customerItemHeaders = <String>[
    'S.No',
    'Metal',
    'Item',
    'Pcs',
    'HUID',
    'Purity',
    'Gross Wt.',
    'Less Wt.',
    'Net Wt.',
  ];

  Future<Uint8List> build({
    required GirviInvoiceDraft draft,
    required GirviInvoiceFormat format,
    GirviBillingModel settings = const GirviBillingModel(),
    GirviInvoiceBranding branding = GirviInvoiceBranding.fallback,
    String templateId = PrintTemplateRegistry.defaultTemplateId,
    int copies = 1,
    bool duplicateStamp = false,
  }) async {
    final textRenderer = await LotusPdfTextRenderer.create();
    final template = _resolveTemplate(templateId);
    final openingInvoiceSettings = settings.copyWith(
      showMonthlyInterest: false,
      showTotalInterest: false,
      showTotalDue: false,
    );
    final printableDocument = format == GirviInvoiceFormat.a4
        ? _printableDocument(
            shopProfile: _shopProfileFromBranding(branding),
            draft: draft,
            settings: openingInvoiceSettings,
            template: template,
          )
        : null;
    if (printableDocument == null) {
      await _warmPolicyText(settings, textRenderer, format);
    } else {
      await LotusPrintTemplateRendererRegistry.warmPolicyText(
        printableDocument,
        textRenderer,
      );
    }
    final devanagariFont = await LotusPdfTheme.loadDevanagariFont();
    final brandLogo = _loadBrandLogo(branding);
    final pdf = pw.Document(
      theme: await LotusPdfTheme.reportTheme(),
      title: '${draft.mode.title} ${draft.ticketNo} (${template.shortName})',
      author: branding.shopName,
      creator: branding.shopName,
      subject: 'Customer ${draft.mode.title.toLowerCase()}',
    );
    final safeCopies = copies.clamp(1, 5);

    for (var copy = 0; copy < safeCopies; copy++) {
      final copyLabel = documentCopyLabel(
        reissued: duplicateStamp,
        copyIndex: copy,
      );
      final compact = format == GirviInvoiceFormat.compactA5;
      final printable = printableDocument;

      if (printable != null) {
        final duplicateCopy = duplicateStamp || copy > 0;
        pdf.addPage(
          pw.MultiPage(
            pageTheme: pw.PageTheme(
              pageFormat: PdfPageFormat.a4,
              margin: const pw.EdgeInsets.fromLTRB(24, 24, 24, 22),
              buildForeground: _girviClosureForeground(draft),
            ),
            header: (context) {
              if (!printable.policyPageChrome || context.pageNumber <= 1) {
                return pw.SizedBox();
              }
              return LotusPrintTemplateRendererRegistry
                  .standardPolicyPageHeader(
                printable,
                textRenderer,
              );
            },
            footer: (context) {
              if (!printable.policyPageChrome || context.pageNumber <= 1) {
                return pw.SizedBox();
              }
              return LotusPrintTemplateRendererRegistry
                  .standardPolicyPageFooter(
                printable,
                context,
              );
            },
            build: (_) => LotusPrintTemplateRendererRegistry.buildA4(
              templateId: template.id,
              context: LotusPrintTemplateRenderContext(
                document: printable,
                textRenderer: textRenderer,
              ),
              isDuplicateCopy: duplicateCopy,
            ),
          ),
        );
        _appendLifecycleReceiptPages(
          pdf: pdf,
          draft: draft,
          profile: printable.profile,
          duplicateCopy: duplicateCopy,
          shopProfile: printable.shopProfile,
          textRenderer: textRenderer,
          settings: settings,
          includeWatermark: true,
        );
        continue;
      }

      pdf.addPage(
        pw.MultiPage(
          pageTheme: pw.PageTheme(
            pageFormat: format.pageFormat,
            margin: pw.EdgeInsets.fromLTRB(
              compact ? 18 : 28,
              compact ? 16 : 24,
              compact ? 18 : 28,
              compact ? 18 : 22,
            ),
            buildForeground: _girviClosureForeground(draft),
          ),
          footer: (context) => _buildPageFooter(
            context,
            draft,
            compact,
          ),
          build: (_) => _buildDocument(
            draft,
            format,
            copyLabel,
            draft.mode == GirviReceiptMode.pledge
                ? openingInvoiceSettings
                : settings,
            branding,
            brandLogo,
            devanagariFont,
            textRenderer,
          ),
        ),
      );
    }

    return pdf.save();
  }

  static List<({String english, String hindi})> pairBilingualLines(
    String english,
    String hindi,
  ) {
    List<String> lines(String value) => value
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trimRight())
        .where((line) => line.trim().isNotEmpty)
        .toList(growable: false);

    final englishLines = lines(english);
    final hindiLines = lines(hindi);
    final count = englishLines.length > hindiLines.length
        ? englishLines.length
        : hindiLines.length;
    return List.generate(
      count,
      (index) => (
        english: index < englishLines.length ? englishLines[index] : '',
        hindi: index < hindiLines.length ? hindiLines[index] : '',
      ),
      growable: false,
    );
  }

  static String documentCopyLabel({
    required bool reissued,
    required int copyIndex,
  }) {
    if (copyIndex > 0) return 'ADDITIONAL COPY';
    return reissued ? 'REISSUED BILL' : 'ORIGINAL BILL';
  }

  static bool sameCalendarDate(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  String _amount(double value) => _formatAmount(value);

  static String _formatAmount(double value) {
    final cents = (value * 100).round();
    if (cents % 100 == 0) {
      return 'Rs ${_wholeAmountFormat.format(cents ~/ 100)}';
    }
    return 'Rs ${_amountFormat.format(cents / 100)}';
  }
}
