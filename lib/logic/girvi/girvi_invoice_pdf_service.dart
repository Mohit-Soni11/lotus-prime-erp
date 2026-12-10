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

enum GirviInvoiceFormat {
  a4,
  compactA5;

  String get label => this == a4 ? 'A4 Size' : '80 mm Girvi Receipt';

  String get subtitle =>
      this == a4 ? 'Premium full-page invoice' : '80 mm roll counter copy';

  PdfPageFormat get pageFormat =>
      this == a4 ? PdfPageFormat.a4 : PdfPageFormat.a5.landscape;
}

class GirviInvoicePdfService {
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
              buildForeground: draft.recoveryDisposition != null
                  ? (_) => girviRecoveryWatermark(draft.recoveryDisposition!)
                  : _shouldShowReleasedWatermark(draft)
                      ? (_) => girviReleaseWatermark(
                            delivered: draft.deliveredAt != null,
                          )
                      : null,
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
            buildForeground: draft.recoveryDisposition != null
                ? (_) => girviRecoveryWatermark(draft.recoveryDisposition!)
                : _shouldShowReleasedWatermark(draft)
                    ? (_) => girviReleaseWatermark(
                          delivered: draft.deliveredAt != null,
                        )
                    : null,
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

  Future<void> _warmPolicyText(
    GirviBillingModel settings,
    LotusPdfTextRenderer textRenderer,
    GirviInvoiceFormat format,
  ) async {
    final policySettings = settings.withGirviSafePolicyCopy();
    final compact = format == GirviInvoiceFormat.compactA5;
    final lines = <String>[
      policySettings.termsAndConditions,
      policySettings.termsAndConditionsHindi,
      policySettings.customerDeclaration,
      policySettings.customerDeclarationHindi,
      policySettings.footerMessage,
    ]
        .expand(
          (body) => body
              .replaceAll('\r\n', '\n')
              .replaceAll('\r', '\n')
              .split('\n')
              .map((line) => line.trimRight()),
        )
        .toSet();

    await textRenderer.warmTextLines(
      lines,
      specs: [
        LotusPdfTextSpec(
          fontSize: compact ? 7.2 : 8.5,
          color: _navySoft,
          bold: false,
          maxWidth: compact ? 430 : 470,
        ),
        LotusPdfTextSpec(
          fontSize: compact ? 7.4 : 8.8,
          color: _navySoft,
          bold: false,
          maxWidth: compact ? 430 : 500,
        ),
        const LotusPdfTextSpec(
          fontSize: 8,
          color: _muted,
          bold: false,
          maxWidth: 500,
        ),
      ],
    );
  }

  pw.MemoryImage? _loadBrandLogo(GirviInvoiceBranding branding) {
    final path = branding.logoPath?.trim() ?? '';
    if (path.isEmpty) return null;
    final file = File(path);
    if (!file.existsSync()) return null;
    try {
      return pw.MemoryImage(file.readAsBytesSync());
    } catch (_) {
      return null;
    }
  }

  static PrintTemplateDefinition _resolveTemplate(String templateId) {
    final template = PrintTemplateRegistry.byId(templateId);
    if (template.supports(PrintTemplateDocumentType.girviReceipt)) {
      return template;
    }
    return PrintTemplateRegistry.lotusClassic;
  }

  static String _documentDateLabel(GirviInvoiceDraft draft) {
    switch (draft.mode) {
      case GirviReceiptMode.pledge:
        return 'Issue Date';
      case GirviReceiptMode.interest:
        return 'Receipt Date';
      case GirviReceiptMode.release:
        return 'Release Date';
    }
  }

  static String _documentDateValue(GirviInvoiceDraft draft) {
    switch (draft.mode) {
      case GirviReceiptMode.pledge:
      case GirviReceiptMode.interest:
        return _dateFormat.format(draft.createdAt);
      case GirviReceiptMode.release:
        return _dateFormat.format(draft.releaseDate ?? draft.createdAt);
    }
  }

  static List<String> _girviHeaderLines(GirviInvoiceBranding branding) {
    return branding.printHeaderLines
        .where((line) => !line.trim().toUpperCase().contains('GSTIN'))
        .toList(growable: false);
  }

  static ShopPrintDocumentProfile _shopProfileFromBranding(
    GirviInvoiceBranding branding,
  ) {
    final fields = branding.printFields.isNotEmpty
        ? branding.printFields
            .where((field) => field.id.trim().toLowerCase() != 'gstin')
            .toList(growable: false)
        : <ShopPrintDocumentField>[
            ShopPrintDocumentField(
              id: 'shop_name',
              label: 'Shop Name',
              value: branding.shopName,
              group: ShopPrintFieldGroup.identity,
            ),
            if (branding.shopAddress.trim().isNotEmpty)
              ShopPrintDocumentField(
                id: 'business_address',
                label: 'Business Address',
                value: branding.shopAddress.trim(),
                group: ShopPrintFieldGroup.address,
              ),
            if (branding.shopMobile.trim().isNotEmpty)
              ShopPrintDocumentField(
                id: 'mobile_number',
                label: 'Business Mobile',
                value: branding.shopMobile.trim(),
                group: ShopPrintFieldGroup.contact,
              ),
            if (branding.shopAlternateMobile.trim().isNotEmpty)
              ShopPrintDocumentField(
                id: 'whatsapp_number',
                label: 'Help Desk Number',
                value: branding.shopAlternateMobile.trim(),
                group: ShopPrintFieldGroup.contact,
              ),
          ];

    return ShopPrintDocumentProfile(
      tenantId: '',
      fields: fields,
      logoPath: branding.logoPath,
      logoShape: branding.logoShape,
      signaturePath: branding.signaturePath,
      signatureShape: branding.signatureShape,
    );
  }

  LotusPrintableDocument _printableDocument({
    required ShopPrintDocumentProfile shopProfile,
    required GirviInvoiceDraft draft,
    required GirviBillingModel settings,
    required PrintTemplateDefinition template,
  }) {
    final policySettings = settings.withGirviSafePolicyCopy();
    final invoiceDraft = draft.copyWith(
      mode: GirviReceiptMode.pledge,
      clearLifecycleFields: true,
    );
    final profile = PrintTemplatePdfProfile.forTemplate(template.id);

    return LotusPrintableDocument(
      shopProfile: shopProfile,
      template: template,
      profile: profile,
      title: 'GIRVI INVOICE',
      subtitle: 'CUSTOMER COPY',
      documentNumberLabel: 'Invoice No.',
      documentNumber: invoiceDraft.ticketNo,
      documentDateLabel: '',
      documentDate: '',
      badgeLabel: invoiceDraft.mode.badgeLabel,
      primaryPanel: _printableCustomerPanel(invoiceDraft, settings),
      secondaryPanel: _printableLoanPanel(invoiceDraft, settings),
      itemTable: _printableItemTable(invoiceDraft.items, settings),
      settlementPanels: _printableSettlementPanels(invoiceDraft, settings),
      policySections: _printablePolicySections(policySettings),
      customerDeclaration: _customerAcknowledgement(invoiceDraft),
      customerDeclarationTitle: 'CUSTOMER ACKNOWLEDGEMENT',
      footerMessage: _firstPageFooterMessage(policySettings, shopProfile),
      showHeaderDocumentMeta: false,
      showHeaderBadge: false,
      useFallbackShopName: false,
      renderPolicySectionsAsPages: true,
      startPolicySectionsOnNewPage: true,
      showLegalSignatureFooter: _showGirviLegalFooter(policySettings),
      showCustomerSignature: true,
      policyPageChrome: profile.isStandard,
    );
  }

  static LotusPrintablePanel _printableCustomerPanel(
    GirviInvoiceDraft draft,
    GirviBillingModel settings,
  ) {
    return LotusPrintablePanel(
      title: 'CUSTOMER DETAILS',
      details: [
        LotusPrintableDetail(
          iconKey: 'customer',
          label: 'Customer',
          value: _fallback(draft.customerName, 'Walk-in Customer'),
          highlight: true,
        ),
        if (settings.showCustomerMobile)
          LotusPrintableDetail(
            iconKey: 'phone',
            label: 'Mobile',
            value: _fallback(draft.customerMobile, '--'),
          ),
        if (settings.showCustomerCity)
          LotusPrintableDetail(
            iconKey: 'location',
            label: 'Address',
            value: draft.displayCustomerAddress,
            multiline: true,
          ),
      ],
    );
  }

  LotusPrintablePanel _printableLoanPanel(
    GirviInvoiceDraft draft,
    GirviBillingModel settings,
  ) {
    return LotusPrintablePanel(
      title: 'LOAN DETAILS',
      details: [
        LotusPrintableDetail(
          iconKey: 'invoice',
          label: 'Invoice No.',
          value: draft.ticketNo,
          highlight: true,
        ),
        LotusPrintableDetail(
          iconKey: 'calendar',
          label: _documentDateLabel(draft),
          value: _documentDateValue(draft),
        ),
        if (settings.showStartDate)
          LotusPrintableDetail(
            iconKey: 'calendar',
            label: 'Start Date',
            value: _dateFormat.format(draft.startDate),
          ),
        LotusPrintableDetail(
          iconKey: 'calendar',
          label: 'Maturity Date',
          value: _dateFormat.format(draft.maturityDate),
          danger: true,
          highlight: true,
        ),
        if (draft.isReleaseReceipt && draft.releaseDate != null)
          LotusPrintableDetail(
            iconKey: 'calendar',
            label: 'Release Date',
            value: _dateFormat.format(draft.releaseDate!),
            danger: true,
            highlight: true,
          ),
        if (settings.showInterestRate)
          LotusPrintableDetail(
            iconKey: 'amount',
            label: 'Monthly Interest Rate',
            value: '${draft.interestRate.toStringAsFixed(2)}%',
          ),
        if (draft.lastInterestPaidDate != null)
          LotusPrintableDetail(
            iconKey: 'calendar',
            label: 'Interest Paid Till',
            value: _dateFormat.format(draft.lastInterestPaidDate!),
          ),
      ],
    );
  }

  LotusPrintableTable _printableItemTable(
    List<GirviInvoiceItemDraft> items,
    GirviBillingModel settings,
  ) {
    final itemSettings = _combinedItemSettings(items, settings);
    final columns = [
      ..._visibleColumns(itemSettings),
    ];

    return LotusPrintableTable(
      title: 'PLEDGED ITEMS',
      headers: columns.map((column) => column.header).toList(growable: false),
      rows: [
        for (final item in items)
          [
            for (final column in columns) column.value(item),
          ],
      ],
    );
  }

  List<LotusPrintablePanel> _printableSettlementPanels(
    GirviInvoiceDraft draft,
    GirviBillingModel settings,
  ) {
    final totalDisbursed =
        draft.payments.fold<double>(0, (sum, payment) => sum + payment.amount);
    final hasPaymentBreakdown = draft.payments.isNotEmpty;
    final disbursementSummary = draft.disbursementSummary.trim();
    final hasDisbursementSummary = disbursementSummary.isNotEmpty;
    final pledgedItemPhotoPath = _firstPledgedItemPhotoPath(draft, settings);
    final panels = <LotusPrintablePanel>[
      LotusPrintablePanel(
        title: 'LOAN DISBURSEMENT SUMMARY',
        photoPath: pledgedItemPhotoPath,
        photoLabel: 'Pledged Item Photo',
        extractPhotoProof: false,
        alignPhotoTitleWithPanel: true,
        compactDetailDividers: true,
        details: [
          if (settings.showLoanAmount)
            LotusPrintableDetail(
              iconKey: 'amount',
              label: 'Loan Amount',
              value: _amount(draft.loanAmount),
              highlight: true,
            ),
          if (hasPaymentBreakdown)
            ...draft.payments.map(
              (payment) => LotusPrintableDetail(
                iconKey: 'payment',
                label: _paidLabel(payment.label),
                value: _amount(payment.amount),
              ),
            )
          else if (hasDisbursementSummary)
            LotusPrintableDetail(
              iconKey: 'payment',
              label: 'Payment Mode',
              value: disbursementSummary,
              multiline: true,
            ),
          if (hasPaymentBreakdown || hasDisbursementSummary)
            LotusPrintableDetail(
              iconKey: 'amount',
              label: 'Total Disbursed',
              value: _amount(
                hasPaymentBreakdown ? totalDisbursed : draft.loanAmount,
              ),
              highlight: true,
            ),
          LotusPrintableDetail(
            iconKey: 'status',
            label: 'Loan Tenure',
            value: '${draft.durationMonths} months',
          ),
          LotusPrintableDetail(
            iconKey: 'calendar',
            label: 'Maturity Date',
            value: _dateFormat.format(draft.maturityDate),
            danger: true,
            highlight: true,
          ),
          if (settings.showMonthlyInterest)
            LotusPrintableDetail(
              iconKey: 'amount',
              label:
                  'Monthly ${draft.interestQuote.currentMonthlyInterestType} Interest',
              value: _amount(draft.interestQuote.currentMonthlyInterest),
            ),
          if (settings.showTotalInterest)
            LotusPrintableDetail(
              iconKey: 'amount',
              label: 'Total Interest',
              value: _amount(draft.totalInterest),
            ),
          if (settings.showTotalDue && draft.isReleaseReceipt)
            LotusPrintableDetail(
              iconKey: 'amount',
              label: 'Accrued Principal + Interest',
              value: _amount(draft.totalDue),
              highlight: true,
            ),
        ],
      ),
    ];

    if (draft.isInterestReceipt && draft.lastInterestPaidDate != null) {
      panels.add(
        LotusPrintablePanel(
          title: 'INTEREST STATUS',
          details: [
            LotusPrintableDetail(
              iconKey: 'calendar',
              label: 'Interest Paid Till',
              value: _dateFormat.format(draft.lastInterestPaidDate!),
              highlight: true,
            ),
            LotusPrintableDetail(
              iconKey: 'amount',
              label: 'Principal Outstanding',
              value: _amount(draft.principalOutstanding ?? draft.loanAmount),
            ),
            LotusPrintableDetail(
              iconKey: 'amount',
              label: 'Estimated Interest Outstanding',
              value: _amount(draft.interestOutstanding ?? draft.totalInterest),
            ),
            LotusPrintableDetail(
              iconKey: 'amount',
              label: 'Estimated Total Outstanding',
              value: _amount(draft.totalOutstanding),
              highlight: true,
            ),
          ],
        ),
      );
    }

    if (draft.isReleaseReceipt) {
      panels.add(
        LotusPrintablePanel(
          title: 'RELEASE SETTLEMENT',
          details: [
            if (draft.releaseDate != null)
              LotusPrintableDetail(
                iconKey: 'calendar',
                label: 'Release Date',
                value: _dateFormat.format(draft.releaseDate!),
                highlight: true,
              ),
            if ((draft.releasePrincipal ?? 0) > 0)
              LotusPrintableDetail(
                iconKey: 'amount',
                label: 'Principal Settled',
                value: _amount(draft.releasePrincipal!),
              ),
            if ((draft.releaseInterest ?? 0) > 0)
              LotusPrintableDetail(
                iconKey: 'amount',
                label: 'Interest Settled',
                value: _amount(draft.releaseInterest!),
              ),
            if ((draft.releasePenalty ?? 0) > 0)
              LotusPrintableDetail(
                iconKey: 'amount',
                label: 'Penalty / Charges',
                value: _amount(draft.releasePenalty!),
              ),
            if ((draft.releaseDiscount ?? 0) > 0)
              LotusPrintableDetail(
                iconKey: 'amount',
                label: 'Discount Allowed',
                value: _amount(draft.releaseDiscount!),
              ),
            if ((draft.releaseTotalAmount ?? 0) > 0)
              LotusPrintableDetail(
                iconKey: 'amount',
                label: 'Total Received',
                value: _amount(draft.releaseTotalAmount!),
                highlight: true,
              ),
            if ((draft.releasePaymentMode ?? '').trim().isNotEmpty)
              LotusPrintableDetail(
                iconKey: 'payment',
                label: 'Release Payment Mode',
                value: draft.releasePaymentMode!.trim(),
              ),
            if ((draft.releasedBy ?? '').trim().isNotEmpty)
              LotusPrintableDetail(
                iconKey: 'customer',
                label: 'Released By',
                value: draft.releasedBy!.trim(),
              ),
          ],
        ),
      );
    }

    final custodyDetails = <LotusPrintableDetail>[
      if (draft.expectedDeliveryDate != null)
        LotusPrintableDetail(
          iconKey: 'calendar',
          label: 'Expected Delivery',
          value: _dateFormat.format(draft.expectedDeliveryDate!),
        ),
      if (draft.deliveredAt != null)
        LotusPrintableDetail(
          iconKey: 'calendar',
          label: 'Delivered At',
          value: _dateFormat.format(draft.deliveredAt!),
          highlight: true,
        ),
      if ((draft.releaseNotes ?? '').trim().isNotEmpty)
        LotusPrintableDetail(
          iconKey: 'notes',
          label: 'Release Notes',
          value: draft.releaseNotes!.trim(),
          multiline: true,
        ),
    ];
    if (custodyDetails.isNotEmpty) {
      panels.add(
        LotusPrintablePanel(
          title: 'DELIVERY & CUSTODY',
          details: custodyDetails,
        ),
      );
    }

    final complianceDetails = <LotusPrintableDetail>[
      if (settings.showKycDetails &&
          (draft.idProofType ?? '').trim().isNotEmpty)
        LotusPrintableDetail(
          iconKey: 'customer',
          label: 'ID Proof',
          value: draft.idProofType!.trim(),
        ),
      if (settings.showKycDetails &&
          (draft.idProofNumber ?? '').trim().isNotEmpty)
        LotusPrintableDetail(
          iconKey: 'invoice',
          label: 'Document No',
          value: draft.idProofNumber!.trim(),
        ),
      if (settings.showNotes && (draft.notes ?? '').trim().isNotEmpty)
        LotusPrintableDetail(
          iconKey: 'notes',
          label: 'Remarks',
          value: draft.notes!.trim(),
          multiline: true,
        ),
    ];
    if (complianceDetails.isNotEmpty ||
        (settings.showKycPhoto && (draft.idProofImagePath ?? '').isNotEmpty)) {
      panels.add(
        LotusPrintablePanel(
          title: 'KYC & REMARKS',
          photoPath: settings.showKycPhoto ? draft.idProofImagePath ?? '' : '',
          photoLabel: 'KYC Document',
          details: complianceDetails,
        ),
      );
    }

    return panels;
  }

  static List<LotusPrintablePolicySection> _printablePolicySections(
    GirviBillingModel settings,
  ) {
    final policySettings = settings.withGirviSafePolicyCopy();
    final sections = <LotusPrintablePolicySection>[];
    final terms = _joinedBilingualBody(
      policySettings.termsAndConditions,
      policySettings.termsAndConditionsHindi,
    );
    final declaration = _joinedBilingualBody(
      policySettings.customerDeclaration,
      policySettings.customerDeclarationHindi,
    );

    if (policySettings.printTermsAndConditions && terms.isNotEmpty) {
      sections.add(
        LotusPrintablePolicySection(
          title: _pledgeTermsTitle,
          hindiTitle: 'गिरवी नीति',
          body: terms,
          inlineHindiClauseTitle: true,
        ),
      );
    }
    if (policySettings.printCustomerDeclaration && declaration.isNotEmpty) {
      sections.add(
        LotusPrintablePolicySection(
          title: _customerConsentTitle,
          body: declaration,
        ),
      );
    }
    return sections;
  }

  static bool _showGirviLegalFooter(GirviBillingModel settings) {
    return settings.printTermsAndConditions ||
        settings.printCustomerDeclaration ||
        (settings.printFooterMessage &&
            settings.footerMessage.trim().isNotEmpty);
  }

  static String _firstPageFooterMessage(
    GirviBillingModel settings,
    ShopPrintDocumentProfile shopProfile,
  ) {
    if (!settings.printFooterMessage) return '';
    final saved = settings.footerMessage.trim();
    if (saved.isNotEmpty && saved != GirviBillingModel.defaultFooterMessage) {
      return saved;
    }
    final shopName = shopProfile.primaryName.trim();
    return [
      shopName.isEmpty
          ? 'Thank you for choosing us.'
          : 'Thank you for choosing $shopName.',
      'Your Trust. Our Commitment.',
      GirviBillingModel.defaultFooterMessage,
    ].join('\n');
  }

  String _customerAcknowledgement(GirviInvoiceDraft draft) {
    final paidAmount = draft.payments.isNotEmpty
        ? draft.payments.fold<double>(
            0,
            (total, payment) => total + payment.amount,
          )
        : draft.loanAmount;
    final amount = _amount(paidAmount);
    final rate = '${draft.interestRate.toStringAsFixed(2)}%';
    final tenure = '${draft.durationMonths} months';
    final maturity = _dateFormat.format(draft.maturityDate);
    return [
      'I confirm that I have verified the pledged item details, loan amount received ($amount), monthly interest rate ($rate), loan tenure ($tenure) and maturity date ($maturity). I accept all the policy terms mentioned in this invoice.',
      'ग्राहक की स्वीकृति',
      'मैं पुष्टि करता/करती हूं कि मैंने इनवॉइस में गिरवी रखे गहने का विवरण, प्राप्त ऋण राशि ($amount), मासिक ब्याज दर ($rate), ऋण अवधि (${draft.durationMonths} महीने) और छुड़ाने की अंतिम तारीख ($maturity) जांच ली है। मैं इस इनवॉइस में लिखी सभी नीति और शर्तें स्वीकार करता/करती हूं।',
    ].join('\n');
  }

  static String _joinedBilingualBody(String english, String hindi) {
    return pairBilingualLines(english, hindi)
        .expand((line) => [line.english, line.hindi])
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .join('\n');
  }

  static String _fallback(String value, String fallback) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? fallback : trimmed;
  }

  static String _paidLabel(String label) {
    final trimmed = label.trim();
    if (trimmed.isEmpty) return 'Paid';
    final normalized = trimmed.toLowerCase();
    if (normalized.endsWith('paid') || normalized.endsWith('disbursed')) {
      return trimmed;
    }
    return '$trimmed Paid';
  }

  static String _firstPledgedItemPhotoPath(
    GirviInvoiceDraft draft,
    GirviBillingModel settings,
  ) {
    for (final item in draft.items) {
      if (!settings.settingsForMetal(item.metal).showItemPhotos) continue;
      for (final path in item.photoPaths) {
        final normalizedPath = _existingLocalImagePath(path);
        if (normalizedPath.isNotEmpty) return normalizedPath;
      }
    }
    return '';
  }

  static String _existingLocalImagePath(String rawPath) {
    final trimmed = rawPath.trim();
    if (trimmed.isEmpty) return '';

    final uri = Uri.tryParse(trimmed);
    final normalizedPath = uri != null && uri.scheme == 'file'
        ? uri.toFilePath(windows: Platform.isWindows)
        : trimmed;
    return File(normalizedPath).existsSync() ? normalizedPath : '';
  }

  List<pw.Widget> _buildDocument(
    GirviInvoiceDraft draft,
    GirviInvoiceFormat format,
    String copyLabel,
    GirviBillingModel settings,
    GirviInvoiceBranding branding,
    pw.MemoryImage? brandLogo,
    pw.Font? devanagariFont,
    LotusPdfTextRenderer textRenderer,
  ) {
    final compact = format == GirviInvoiceFormat.compactA5;
    final sectionGap = compact ? 8.0 : 10.0;
    final itemSettings = _combinedItemSettings(draft.items, settings);
    final policySettings = settings.withGirviSafePolicyCopy();
    final photos = _loadPhotos(draft, settings);
    var nextSection = 1;
    final widgets = <pw.Widget>[
      _buildHeroHeader(
        draft,
        compact,
        copyLabel,
        settings,
        branding,
        brandLogo,
      ),
      pw.SizedBox(height: sectionGap),
      _buildCustomerAndLoanPanel(draft, compact, settings),
    ];
    final paymentStrip = _buildPaymentStrip(draft, settings, compact);
    if (paymentStrip != null) {
      widgets
        ..add(pw.SizedBox(height: compact ? 5 : 7))
        ..add(paymentStrip);
    }
    final lifecycleStrip = _buildLifecycleStrip(draft, compact);
    if (lifecycleStrip != null) {
      widgets
        ..add(pw.SizedBox(height: compact ? 5 : 7))
        ..add(lifecycleStrip);
    }
    final compactMetrics = _buildCompactLoanMetrics(
      draft,
      settings,
      compact,
    );
    if (compactMetrics != null) {
      widgets
        ..add(pw.SizedBox(height: compact ? 5 : 7))
        ..add(compactMetrics);
    }

    if (draft.items.isNotEmpty) {
      widgets
        ..add(pw.SizedBox(height: sectionGap))
        ..add(pw.NewPage(freeSpace: compact ? 110 : 145))
        ..add(
          _buildSectionHeading(
            number: (nextSection++).toString().padLeft(2, '0'),
            title: 'PLEDGED ITEMS',
            subtitle:
                '${draft.items.length} item${draft.items.length == 1 ? '' : 's'} recorded',
            compact: compact,
          ),
        )
        ..add(pw.SizedBox(height: compact ? 7 : 9))
        ..add(
          _buildItemsTable(
            draft.items,
            itemSettings,
            compact,
          ),
        );
    }

    final kycSection = _buildKycSection(draft, settings, compact);
    if (kycSection != null) {
      widgets
        ..add(pw.SizedBox(height: sectionGap))
        ..add(pw.NewPage(freeSpace: compact ? 115 : 150))
        ..add(
          _buildSectionHeading(
            number: (nextSection++).toString().padLeft(2, '0'),
            title: 'CUSTOMER KYC',
            subtitle: 'Identity document recorded with this pledge ticket',
            compact: compact,
          ),
        )
        ..add(pw.SizedBox(height: compact ? 7 : 9))
        ..add(kycSection);
    }

    if (settings.showNotes && (draft.notes?.trim().isNotEmpty ?? false)) {
      widgets
        ..add(pw.SizedBox(height: sectionGap))
        ..add(
          _buildTextSection(
            number: (nextSection++).toString().padLeft(2, '0'),
            title: 'NOTES & REMARKS',
            subtitle: 'Remarks recorded for this Girvi ticket',
            body: draft.notes!.trim(),
            compact: compact,
          ),
        );
    }

    if (photos.isNotEmpty) {
      widgets
        ..add(pw.SizedBox(height: sectionGap))
        ..add(pw.NewPage(freeSpace: compact ? 115 : 145))
        ..add(
          _buildPhotoSection(
            photos,
            compact,
            sectionNumber: (nextSection++).toString().padLeft(2, '0'),
          ),
        );
    }

    if (policySettings.printTermsAndConditions &&
        (policySettings.termsAndConditions.trim().isNotEmpty ||
            policySettings.termsAndConditionsHindi.trim().isNotEmpty)) {
      final terms = pairBilingualLines(
        policySettings.termsAndConditions,
        policySettings.termsAndConditionsHindi,
      );
      widgets
        ..add(pw.SizedBox(height: sectionGap))
        ..add(pw.NewPage(freeSpace: compact ? 105 : 135))
        ..add(
          _buildSectionHeading(
            number: (nextSection++).toString().padLeft(2, '0'),
            title: _pledgeTermsTitle.toUpperCase(),
            subtitle: 'Loan, interest, pledge and release obligations',
            compact: compact,
          ),
        )
        ..add(pw.SizedBox(height: compact ? 7 : 9));
      for (var index = 0; index < terms.length; index++) {
        if (index > 0) widgets.add(pw.SizedBox(height: compact ? 5 : 7));
        widgets.add(
          _buildBilingualTermRow(
            index: index + 1,
            english: terms[index].english,
            hindi: terms[index].hindi,
            compact: compact,
            devanagariFont: devanagariFont,
            textRenderer: textRenderer,
          ),
        );
      }
    }

    if (policySettings.printCustomerDeclaration &&
        (policySettings.customerDeclaration.trim().isNotEmpty ||
            policySettings.customerDeclarationHindi.trim().isNotEmpty)) {
      widgets
        ..add(pw.SizedBox(height: sectionGap))
        ..add(pw.NewPage(freeSpace: compact ? 78 : 105))
        ..add(
          _buildCustomerDeclaration(
            number: (nextSection++).toString().padLeft(2, '0'),
            title: _customerConsentTitle.toUpperCase(),
            english: policySettings.customerDeclaration,
            hindi: policySettings.customerDeclarationHindi,
            compact: compact,
            devanagariFont: devanagariFont,
            textRenderer: textRenderer,
          ),
        );
    }
    widgets
      ..add(pw.SizedBox(height: sectionGap))
      ..add(pw.NewPage(freeSpace: compact ? 68 : 96))
      ..add(_buildDocumentSignoff(compact, settings));
    return widgets;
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
