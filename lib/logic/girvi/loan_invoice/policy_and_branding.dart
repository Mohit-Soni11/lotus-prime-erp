part of '../girvi_invoice_pdf_service.dart';

PrintTemplateDefinition _resolveTemplate(String templateId) {
  final template = PrintTemplateRegistry.byId(templateId);
  if (template.supports(PrintTemplateDocumentType.girviReceipt)) {
    return template;
  }
  return PrintTemplateRegistry.lotusClassic;
}

String _documentDateLabel(GirviInvoiceDraft draft) {
  switch (draft.mode) {
    case GirviReceiptMode.pledge:
      return 'Issue Date';
    case GirviReceiptMode.interest:
      return 'Receipt Date';
    case GirviReceiptMode.release:
      return 'Release Date';
  }
}

String _documentDateValue(GirviInvoiceDraft draft) {
  switch (draft.mode) {
    case GirviReceiptMode.pledge:
    case GirviReceiptMode.interest:
      return GirviInvoicePdfService._dateFormat.format(draft.createdAt);
    case GirviReceiptMode.release:
      return GirviInvoicePdfService._dateFormat
          .format(draft.releaseDate ?? draft.createdAt);
  }
}

List<String> _girviHeaderLines(GirviInvoiceBranding branding) {
  return branding.printHeaderLines
      .where((line) => !line.trim().toUpperCase().contains('GSTIN'))
      .toList(growable: false);
}

ShopPrintDocumentProfile _shopProfileFromBranding(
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

extension _PolicyAndBranding on GirviInvoicePdfService {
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
          color: GirviInvoicePdfService._navySoft,
          bold: false,
          maxWidth: compact ? 430 : 470,
        ),
        LotusPdfTextSpec(
          fontSize: compact ? 7.4 : 8.8,
          color: GirviInvoicePdfService._navySoft,
          bold: false,
          maxWidth: compact ? 430 : 500,
        ),
        const LotusPdfTextSpec(
          fontSize: 8,
          color: GirviInvoicePdfService._muted,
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
}
