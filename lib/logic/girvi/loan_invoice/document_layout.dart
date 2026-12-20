part of '../girvi_invoice_pdf_service.dart';

List<LotusPrintablePolicySection> _printablePolicySections(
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
        title: GirviInvoicePdfService._pledgeTermsTitle,
        hindiTitle: 'गिरवी नीति',
        body: terms,
        inlineHindiClauseTitle: true,
      ),
    );
  }
  if (policySettings.printCustomerDeclaration && declaration.isNotEmpty) {
    sections.add(
      LotusPrintablePolicySection(
        title: GirviInvoicePdfService._customerConsentTitle,
        body: declaration,
      ),
    );
  }
  return sections;
}

bool _showGirviLegalFooter(GirviBillingModel settings) {
  return settings.printTermsAndConditions ||
      settings.printCustomerDeclaration ||
      (settings.printFooterMessage && settings.footerMessage.trim().isNotEmpty);
}

String _firstPageFooterMessage(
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

String _joinedBilingualBody(String english, String hindi) {
  return GirviInvoicePdfService.pairBilingualLines(english, hindi)
      .expand((line) => [line.english, line.hindi])
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .join('\n');
}

String _fallback(String value, String fallback) {
  final trimmed = value.trim();
  return trimmed.isEmpty ? fallback : trimmed;
}

String _paidLabel(String label) {
  final trimmed = label.trim();
  if (trimmed.isEmpty) return 'Paid';
  final normalized = trimmed.toLowerCase();
  if (normalized.endsWith('paid') || normalized.endsWith('disbursed')) {
    return trimmed;
  }
  return '$trimmed Paid';
}

String _firstPledgedItemPhotoPath(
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

String _existingLocalImagePath(String rawPath) {
  final trimmed = rawPath.trim();
  if (trimmed.isEmpty) return '';

  final uri = Uri.tryParse(trimmed);
  final normalizedPath = uri != null && uri.scheme == 'file'
      ? uri.toFilePath(windows: Platform.isWindows)
      : trimmed;
  return File(normalizedPath).existsSync() ? normalizedPath : '';
}

extension _DocumentLayout on GirviInvoicePdfService {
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
    final maturity =
        GirviInvoicePdfService._dateFormat.format(draft.maturityDate);
    return [
      'I confirm that I have verified the pledged item details, loan amount received ($amount), monthly interest rate ($rate), loan tenure ($tenure) and maturity date ($maturity). I accept all the policy terms mentioned in this invoice.',
      'ग्राहक की स्वीकृति',
      'मैं पुष्टि करता/करती हूं कि मैंने इनवॉइस में गिरवी रखे गहने का विवरण, प्राप्त ऋण राशि ($amount), मासिक ब्याज दर ($rate), ऋण अवधि (${draft.durationMonths} महीने) और छुड़ाने की अंतिम तारीख ($maturity) जांच ली है। मैं इस इनवॉइस में लिखी सभी नीति और शर्तें स्वीकार करता/करती हूं।',
    ].join('\n');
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
      final terms = GirviInvoicePdfService.pairBilingualLines(
        policySettings.termsAndConditions,
        policySettings.termsAndConditionsHindi,
      );
      widgets
        ..add(pw.SizedBox(height: sectionGap))
        ..add(pw.NewPage(freeSpace: compact ? 105 : 135))
        ..add(
          _buildSectionHeading(
            number: (nextSection++).toString().padLeft(2, '0'),
            title: GirviInvoicePdfService._pledgeTermsTitle.toUpperCase(),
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
            title: GirviInvoicePdfService._customerConsentTitle.toUpperCase(),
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
}
