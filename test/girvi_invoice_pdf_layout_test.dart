import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:lotus_erp/core/girvi/girvi_closure_palette.dart';
import 'package:lotus_erp/features/print_templates/domain/print_template_registry.dart';
import 'package:lotus_erp/logic/girvi/girvi_document_set_service.dart';
import 'package:lotus_erp/logic/girvi/girvi_invoice_document_store.dart';
import 'package:lotus_erp/logic/girvi/girvi_invoice_pdf_service.dart';
import 'package:lotus_erp/logic/girvi/girvi_pdf_document_assembler.dart';
import 'package:lotus_erp/models/girvi/girvi_interest_calculator.dart';
import 'package:lotus_erp/models/girvi/girvi_invoice_branding.dart';
import 'package:lotus_erp/models/girvi/girvi_invoice_draft.dart';
import 'package:lotus_erp/models/girvi/girvi_recovery_disposition.dart';
import 'package:lotus_erp/models/setting/billing_setup/girvi_billing_model.dart';

void main() {
  test('document assembler preserves issued pages before receipt pages',
      () async {
    final original = Uint8List.fromList([1]);
    final receipts = Uint8List.fromList([2]);
    final sources = <Uint8List>[];
    final assembler = GirviPdfDocumentAssembler(
      rasterPages: (bytes, dpi) async* {
        sources.add(bytes);
        expect(dpi, 200);
        final pixels = Uint8List.fromList(
          List<int>.generate(300 * 420 * 4, (_) => 255),
        );
        final count = identical(bytes, original) ? 1 : 2;
        for (var i = 0; i < count; i++) {
          yield PdfRaster(300, 420, pixels);
        }
      },
    );

    final pdf = await assembler.assemble(
      issuedInvoice: original,
      appendix: receipts,
      draft: _releaseDraft,
    );

    expect(sources, [same(original), same(receipts)]);
    expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
    expect(_pdfPageCount(pdf), 3);
  });

  test('account document set starts with the saved issued invoice', () async {
    final original = Uint8List.fromList([1, 2, 3]);
    final appendix = Uint8List.fromList([4, 5]);
    final assembler = _CapturingAssembler();
    final service = GirviDocumentSetService(
      documentStore: _SavedInvoiceStore(original),
      pdfService: _AppendixService(appendix),
      assembler: assembler,
    );

    final result =
        await service.build(_releaseDraft, requireSavedInvoice: true);

    expect(result, [9]);
    expect(assembler.issuedInvoice, same(original));
    expect(assembler.appendix, same(appendix));
  });

  test('delivered document stamps issued and appendix pages in one green',
      () async {
    final original = Uint8List.fromList([1]);
    final appendix = Uint8List.fromList([2]);
    final assembler = GirviPdfDocumentAssembler(
      rasterPages: (bytes, dpi) async* {
        expect(bytes, anyOf(same(original), same(appendix)));
        expect(dpi, 200);
        final pixels = Uint8List(300 * 420 * 4);
        for (var offset = 0; offset < pixels.length; offset += 4) {
          pixels[offset] = 255;
          pixels[offset + 1] = 255;
          pixels[offset + 2] = 255;
          pixels[offset + 3] = 255;
        }
        for (var i = 0; i < 2; i++) {
          yield PdfRaster(300, 420, pixels);
        }
      },
    );

    final pdf = await assembler.assemble(
      issuedInvoice: original,
      appendix: appendix,
      draft: _deliveredDraft,
    );

    expect(_pdfPageCount(pdf), 4);
    expect(_releaseWatermarkCount(pdf), 4);
  });

  test('delivered invoice, policy and receipts share one green stamp',
      () async {
    for (final templateId in [
      PrintTemplateRegistry.lotusStandard.id,
      PrintTemplateRegistry.lotusSignature.id,
    ]) {
      final pdf = await GirviInvoicePdfService().build(
        draft: _deliveredDraft,
        format: GirviInvoiceFormat.a4,
        templateId: templateId,
        settings: GirviBillingModel.defaults.copyWith(
          selectedTemplate: templateId,
          printTermsAndConditions: true,
          printCustomerDeclaration: true,
        ),
      );

      expect(_pdfPageCount(pdf), greaterThanOrEqualTo(4));
      expect(_releaseWatermarkCount(pdf), _pdfPageCount(pdf));
    }
  });

  test('lifecycle appendix is left unstamped for final document assembly',
      () async {
    for (final templateId in [
      PrintTemplateRegistry.lotusStandard.id,
      PrintTemplateRegistry.lotusSignature.id,
    ]) {
      final appendix = await GirviInvoicePdfService().buildLifecycleAppendix(
        draft: _deliveredDraft,
        templateId: templateId,
      );

      expect(_pdfPageCount(appendix), greaterThanOrEqualTo(2));
      expect(_releaseWatermarkCount(appendix), 0);
    }
  });

  test('shared document set includes interest and release pages', () async {
    final bytes = await const GirviDocumentSetService().build(_releaseDraft);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(_pdfPageCount(bytes), greaterThanOrEqualTo(3));
  });

  test('closed recovery invoice renders Sold watermark', () async {
    final draft = GirviInvoiceDraft(
      ticketNo: _simpleDraft.ticketNo,
      createdAt: _simpleDraft.createdAt,
      customerName: _simpleDraft.customerName,
      customerMobile: _simpleDraft.customerMobile,
      customerCity: _simpleDraft.customerCity,
      items: _simpleDraft.items,
      loanAmount: _simpleDraft.loanAmount,
      interestRate: _simpleDraft.interestRate,
      durationMonths: _simpleDraft.durationMonths,
      startDate: _simpleDraft.startDate,
      maturityDate: _simpleDraft.maturityDate,
      payments: _simpleDraft.payments,
      disbursementSummary: _simpleDraft.disbursementSummary,
      accountStatus: 'Closed',
      recoveryDisposition: GirviRecoveryDisposition.sold,
    );
    final bytes = await GirviInvoicePdfService().build(
      draft: draft,
      format: GirviInvoiceFormat.a4,
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(_pdfPageCount(bytes), greaterThanOrEqualTo(1));
    final previewPath = Platform.environment['GIRVI_CLOSED_INVOICE_PREVIEW'];
    if (previewPath != null && previewPath.isNotEmpty) {
      await File(previewPath).writeAsBytes(bytes);
    }
  });

  test('Girvi receipt uses professional original and reissued labels', () {
    expect(
      GirviInvoicePdfService.documentCopyLabel(
        reissued: false,
        copyIndex: 0,
      ),
      'ORIGINAL BILL',
    );
    expect(
      GirviInvoicePdfService.documentCopyLabel(
        reissued: true,
        copyIndex: 0,
      ),
      'REISSUED BILL',
    );
    expect(
      GirviInvoicePdfService.documentCopyLabel(
        reissued: true,
        copyIndex: 1,
      ),
      'ADDITIONAL COPY',
    );
  });

  test('Girvi receipt detects duplicate issue and start dates', () {
    expect(
      GirviInvoicePdfService.sameCalendarDate(
        DateTime(2026, 6, 11, 9),
        DateTime(2026, 6, 11, 18),
      ),
      isTrue,
    );
    expect(
      GirviInvoicePdfService.sameCalendarDate(
        DateTime(2026, 6, 11),
        DateTime(2026, 6, 12),
      ),
      isFalse,
    );
  });

  test('interest receipt uses payment-adjusted monthly basis and timeline',
      () async {
    final collectionDate = DateTime(2026, 10, 19);
    final draft = GirviInvoiceDraft(
      ticketNo: 'GRV-0019',
      createdAt: collectionDate,
      customerName: 'Interest Customer',
      customerMobile: '9000000019',
      customerCity: 'Patna',
      items: _simpleDraft.items,
      loanAmount: 3000,
      interestPrincipal: 3000,
      interestRate: 5,
      durationMonths: 5,
      startDate: DateTime(2025, 5, 5),
      maturityDate: DateTime(2025, 10, 5),
      interestAsOfDate: collectionDate,
      monthlyInterest: 150,
      totalInterest: 3240,
      totalDue: 6240,
      payments: const [
        GirviInvoicePayment(label: 'Cash', amount: 3000),
      ],
      disbursementSummary: 'Cash',
      ledgerEntries: [
        GirviInvoiceLedgerEntry(
          date: collectionDate,
          typeLabel: 'Interest Collection',
          modeLabel: 'Cash',
          amount: 2000,
          interestAmount: 2000,
        ),
        GirviInvoiceLedgerEntry(
          date: collectionDate,
          typeLabel: 'Interest Collection',
          modeLabel: 'Cash',
          amount: 500,
          principalAmount: 500,
        ),
      ],
      interestAdjustments: [
        GirviInterestAdjustment(date: collectionDate, paid: 2000),
      ],
      principalOutstanding: 3000,
      interestOutstanding: 1240,
      mode: GirviReceiptMode.interest,
    );
    final printable = draft.copyWith(mode: GirviReceiptMode.interest);
    expect(printable.interestQuote.currentMonthlyInterestType,
        GirviInterestCalculationType.simple);
    expect(printable.interestQuote.currentMonthlyInterest, 150);
    expect(printable.interestQuote.lastChargedMonthlyInterestType,
        GirviInterestCalculationType.compound);
    expect(printable.interestQuote.lastChargedMonthlyInterest, 240);
    expect(printable.interestQuote.cycles.last.closingAmount, 4240);
    expect(printable.totalOutstanding, 4240);

    final bytes = await GirviInvoicePdfService().build(
      draft: printable,
      format: GirviInvoiceFormat.a4,
    );
    expect(_pdfPageCount(bytes), greaterThanOrEqualTo(2));
    final output = Platform.environment['GIRVI_GRV0019_PREVIEW_OUTPUT'];
    if (output != null && output.isNotEmpty) {
      await File(output).writeAsBytes(bytes);
    }
  });

  test('released account renders reconciled interest and settlement pages',
      () async {
    final day = DateTime(2026, 10, 19);
    final draft = GirviInvoiceDraft(
      ticketNo: 'GRV-0019',
      createdAt: day,
      customerName: 'Release Customer',
      customerMobile: '9000000019',
      customerCity: 'Patna',
      items: _simpleDraft.items,
      loanAmount: 3000,
      interestPrincipal: 3000,
      interestRate: 5,
      durationMonths: 5,
      startDate: DateTime(2025, 5, 5),
      maturityDate: DateTime(2025, 10, 5),
      interestAsOfDate: day,
      payments: const [GirviInvoicePayment(label: 'Cash', amount: 3000)],
      disbursementSummary: 'Cash',
      ledgerEntries: [
        GirviInvoiceLedgerEntry(
          date: day,
          typeLabel: 'Interest Payment',
          modeLabel: 'Cash',
          amount: 2000,
          interestAmount: 2000,
        ),
        GirviInvoiceLedgerEntry(
          date: day,
          typeLabel: 'Final Release',
          modeLabel: 'Cash',
          amount: 4240,
          principalAmount: 3000,
          interestAmount: 1240,
        ),
      ],
      interestAdjustments: [
        GirviInterestAdjustment(date: day, paid: 2000),
        GirviInterestAdjustment(date: day, paid: 1240),
      ],
      mode: GirviReceiptMode.release,
      accountStatus: 'Ready for Delivery',
      releaseDate: day,
      expectedDeliveryDate: day.add(const Duration(days: 1)),
      releasePrincipal: 3000,
      releaseInterest: 1240,
      releaseTotalAmount: 4240,
      releasePaymentMode: 'Cash',
      principalOutstanding: 0,
      interestOutstanding: 0,
    );

    final bytes = await GirviInvoicePdfService().build(
      draft: draft,
      format: GirviInvoiceFormat.a4,
      settings: GirviBillingModel.defaults.copyWith(
        selectedTemplate: PrintTemplateRegistry.lotusSignature.id,
        printTermsAndConditions: true,
        printCustomerDeclaration: true,
      ),
      templateId: PrintTemplateRegistry.lotusSignature.id,
    );
    expect(_pdfPageCount(bytes), greaterThanOrEqualTo(4));
    final output = Platform.environment['GIRVI_RELEASE_RECONCILED_OUTPUT'];
    if (output != null && output.isNotEmpty) {
      await File(output).writeAsBytes(bytes);
    }
  });

  test('Girvi bilingual terms preserve one condition per line', () {
    final rows = GirviInvoicePdfService.pairBilingualLines(
      'First English term.\nSecond English term.',
      'पहली हिंदी शर्त।\nदूसरी हिंदी शर्त।',
    );

    expect(rows, hasLength(2));
    expect(rows.first.english, 'First English term.');
    expect(rows.first.hindi, 'पहली हिंदी शर्त।');
    expect(rows.last.english, 'Second English term.');
    expect(rows.last.hindi, 'दूसरी हिंदी शर्त।');
  });

  test('Girvi customer invoice renders a populated premium layout', () async {
    final photoPath = _previewPhotoPath();
    final outputPath = Platform.environment['GIRVI_PREVIEW_OUTPUT'];
    final photos = photoPath == null ? <String>[] : [photoPath];
    final draft = GirviInvoiceDraft(
      ticketNo: 'GRV-2026-00128',
      createdAt: DateTime(2026, 6, 9),
      customerName: 'Rahul Kumar Sharma',
      customerMobile: '98765 43210',
      customerCity: 'Kolkata, West Bengal',
      customerAddress:
          '22 Park Street, Near City Market, Kolkata, West Bengal 700016',
      items: [
        GirviInvoiceItemDraft(
          serialNo: 1,
          metal: 'Gold',
          description: 'Traditional bridal necklace with pendant',
          purity: '22K',
          pieces: 1,
          grossWeight: 38.75,
          lessWeight: 2.15,
          netWeight: 36.60,
          huid: '6H8K2P',
          photoPaths: photos,
        ),
        GirviInvoiceItemDraft(
          serialNo: 2,
          metal: 'Gold',
          description: 'Pair of designer bangles',
          purity: '22K',
          pieces: 2,
          grossWeight: 24.50,
          lessWeight: 0.80,
          netWeight: 23.70,
          huid: '8B4M7Q',
          photoPaths: photos,
        ),
        GirviInvoiceItemDraft(
          serialNo: 3,
          metal: 'Gold',
          description: 'Ladies ring with stone setting',
          purity: '18K',
          pieces: 1,
          grossWeight: 6.35,
          lessWeight: 0.65,
          netWeight: 5.70,
          huid: '',
          photoPaths: photos,
        ),
        const GirviInvoiceItemDraft(
          serialNo: 4,
          metal: 'Silver',
          description: 'Silver anklet pair',
          purity: '92.5',
          pieces: 2,
          grossWeight: 118.40,
          lessWeight: 1.20,
          netWeight: 117.20,
          huid: '-',
        ),
      ],
      loanAmount: 250000,
      interestRate: 1.50,
      durationMonths: 12,
      startDate: DateTime(2026, 6, 9),
      maturityDate: DateTime(2027, 6, 9),
      monthlyInterest: 3750,
      totalInterest: 45000,
      totalDue: 295000,
      payments: const [
        GirviInvoicePayment(label: 'Cash', amount: 100000),
        GirviInvoicePayment(label: 'UPI', amount: 150000),
      ],
      disbursementSummary: 'Cash + UPI',
      idProofType: 'Aadhaar Card',
      idProofNumber: 'XXXX-XXXX-4182',
      idProofImagePath: photoPath,
      notes: 'Customer requested that all pledged item photos remain attached.',
    );
    final settings = GirviBillingModel.defaults
        .withMetalSettings(
          GirviBillingMetal.gold,
          GirviBillingModel.defaults
              .settingsForMetal(GirviBillingMetal.gold)
              .copyWith(),
        )
        .withMetalSettings(
          GirviBillingMetal.silver,
          GirviBillingModel.defaults
              .settingsForMetal(GirviBillingMetal.silver)
              .copyWith(),
        )
        .copyWith(
          showDuration: true,
          showStartDate: true,
          showMaturityDate: true,
          showMonthlyInterest: true,
          showTotalInterest: true,
          showTotalDue: true,
          showDisbursementDetails: true,
          showKycDetails: true,
          showKycPhoto: true,
          showNotes: true,
          printTermsAndConditions: true,
          printFooterMessage: true,
          termsAndConditions:
              'Interest is charged monthly.\nKeep this receipt for release.',
          termsAndConditionsHindi:
              'ब्याज प्रति माह लिया जाएगा।\nऋण छुड़ाते समय यह रसीद साथ रखें।',
          customerDeclaration:
              'I have verified the pledged items and accepted the loan terms.',
          customerDeclarationHindi:
              'मैंने गिरवी वस्तुओं की जांच कर ली है और ऋण की शर्तें स्वीकार की हैं।',
          printCustomerDeclaration: true,
          footerMessage: 'Please keep this Girvi receipt safely.',
        );

    expect(settings.showCustomerCity, isTrue);
    final bytes = await GirviInvoicePdfService().build(
      draft: draft,
      format: GirviInvoiceFormat.a4,
      settings: settings,
      branding: GirviInvoiceBranding(
        shopName: 'Shree Balaji Jewellers',
        shopAddress: 'Main Road, Gaya, Bihar 823001',
        shopMobile: '9876543210',
        shopAlternateMobile: '9123456789',
        shopGstin: '10ABCDE1234F1Z5',
        logoPath: photoPath,
        logoShape: 'square',
      ),
    );

    expect(bytes, isNotEmpty);
    if (outputPath != null && outputPath.isNotEmpty) {
      await File(outputPath).writeAsBytes(bytes);
    }
  });

  test('Girvi A4 receipt builds every Lotus invoice design', () async {
    final service = GirviInvoicePdfService();
    final standardPreviewPath =
        Platform.environment['GIRVI_STANDARD_PREVIEW_OUTPUT'];
    for (final template in PrintTemplateRegistry.forDocument(
      PrintTemplateDocumentType.girviReceipt,
    )) {
      final bytes = await service.build(
        draft: _simpleDraft,
        format: GirviInvoiceFormat.a4,
        settings: GirviBillingModel.defaults.copyWith(
          selectedTemplate: template.id,
          printTermsAndConditions: true,
          printCustomerDeclaration: true,
        ),
        templateId: template.id,
      );

      expect(bytes.length, greaterThan(1000), reason: template.id);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-', reason: template.id);
      if (standardPreviewPath != null &&
          standardPreviewPath.isNotEmpty &&
          template.id == PrintTemplateRegistry.lotusStandard.id) {
        await File(standardPreviewPath).writeAsBytes(bytes);
      }
    }
  });

  test('Girvi release receipt builds every Lotus invoice design', () async {
    final service = GirviInvoicePdfService();
    final outputPath = Platform.environment['GIRVI_RELEASE_OUTPUT'];
    final outputDir = Platform.environment['GIRVI_RELEASE_OUTPUT_DIR'];
    for (final template in PrintTemplateRegistry.forDocument(
      PrintTemplateDocumentType.girviReceipt,
    )) {
      final bytes = await service.build(
        draft: _releaseDraft,
        format: GirviInvoiceFormat.a4,
        settings: GirviBillingModel.defaults.copyWith(
          selectedTemplate: template.id,
          printTermsAndConditions: false,
          printCustomerDeclaration: false,
        ),
        templateId: template.id,
      );

      expect(bytes.length, greaterThan(1000), reason: template.id);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-', reason: template.id);
      expect(
        _pdfPageCount(bytes),
        greaterThanOrEqualTo(3),
        reason: '${template.id} should include invoice, interest and release',
      );
      if (outputPath != null &&
          outputPath.isNotEmpty &&
          template.id == PrintTemplateRegistry.defaultTemplateId) {
        await File(outputPath).writeAsBytes(bytes);
      }
      if (outputDir != null && outputDir.isNotEmpty) {
        await Directory(outputDir).create(recursive: true);
        await File('$outputDir/girvi_release_${template.id}.pdf')
            .writeAsBytes(bytes);
      }
    }
  });

  test('Lotus Standard interest receipt fits multi-year compound cycles',
      () async {
    final startDate = DateTime(2020, 8, 5);
    final paymentDate = DateTime(2026, 12, 10);
    final quote = GirviInterestCalculator.quoteAt(
      principal: 10000,
      monthlyRatePercent: 5,
      startDate: startDate,
      asOf: paymentDate,
      adjustments: const [],
    );
    final draft = GirviInvoiceDraft(
      ticketNo: 'GRV-COMPOUND-INTEREST',
      createdAt: paymentDate,
      customerName: 'Compound Interest Customer',
      customerMobile: '9304479436',
      customerCity: 'Patna',
      items: _simpleDraft.items,
      loanAmount: 10000,
      interestRate: 5,
      durationMonths: 77,
      startDate: startDate,
      maturityDate: paymentDate,
      payments: const [],
      disbursementSummary: '',
      ledgerEntries: [
        GirviInvoiceLedgerEntry(
          date: paymentDate,
          typeLabel: 'Interest Collection',
          modeLabel: 'Cash',
          amount: quote.grossInterest,
          interestAmount: quote.grossInterest,
          balanceAfter: 10000,
          monthsCovered: quote.chargeableMonths,
          interestFromDate: startDate,
          interestToDate: paymentDate,
        ),
      ],
      mode: GirviReceiptMode.interest,
    );
    expect(quote.cycles, hasLength(7));
    final bytes = await GirviInvoicePdfService().build(
      draft: draft,
      format: GirviInvoiceFormat.a4,
      settings: GirviBillingModel.defaults.copyWith(
        selectedTemplate: PrintTemplateRegistry.lotusStandard.id,
        printTermsAndConditions: false,
        printCustomerDeclaration: false,
      ),
      templateId: PrintTemplateRegistry.lotusStandard.id,
    );
    expect(_pdfPageCount(bytes), 2);
    final output = Platform.environment['GIRVI_STANDARD_COMPOUND_OUTPUT'];
    if (output != null && output.isNotEmpty) {
      await File(output).writeAsBytes(bytes);
    }
  });

  test('Girvi release receipt renders compound interest on interest appendix',
      () async {
    final outputPath = Platform.environment['GIRVI_COMPOUND_RELEASE_OUTPUT'];
    final service = GirviInvoicePdfService();
    final bytes = await service.build(
      draft: _compoundReleaseDraft,
      format: GirviInvoiceFormat.a4,
      settings: GirviBillingModel.defaults.copyWith(
        printTermsAndConditions: false,
        printCustomerDeclaration: false,
      ),
    );

    expect(bytes.length, greaterThan(1000));
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(_pdfPageCount(bytes), greaterThanOrEqualTo(3));
    if (outputPath != null && outputPath.isNotEmpty) {
      await File(outputPath).writeAsBytes(bytes);
    }
  });

  test('Girvi invoice keeps table and photo flow stable across pages',
      () async {
    final photoPath = _previewPhotoPath();
    final outputPath = Platform.environment['GIRVI_STRESS_OUTPUT'];
    final a5OutputPath = Platform.environment['GIRVI_STRESS_A5_OUTPUT'];
    final items = List.generate(
      28,
      (index) => GirviInvoiceItemDraft(
        serialNo: index + 1,
        metal: index % 6 == 0 ? 'Silver' : 'Gold',
        description:
            'Pledged jewellery item ${index + 1} with detailed description',
        purity: index % 4 == 0 ? '18K' : '22K',
        pieces: (index % 3) + 1,
        grossWeight: 5.25 + index,
        lessWeight: 0.15 + (index % 4) * 0.10,
        netWeight: 5.10 + index - (index % 4) * 0.10,
        huid: index % 5 == 0 ? '' : 'HUID${1000 + index}',
        photoPaths: photoPath != null && index < 8 ? [photoPath] : const [],
      ),
    );
    final draft = GirviInvoiceDraft(
      ticketNo: 'GRV-2026-00999',
      createdAt: DateTime(2026, 6, 9),
      customerName: 'Multipage Layout Test Customer',
      customerMobile: '99999 99999',
      customerCity: 'Kolkata, West Bengal',
      items: items,
      loanAmount: 500000,
      interestRate: 1.75,
      durationMonths: 12,
      startDate: DateTime(2026, 6, 9),
      maturityDate: DateTime(2027, 6, 9),
      monthlyInterest: 8750,
      totalInterest: 105000,
      totalDue: 605000,
      payments: const [],
      disbursementSummary: '',
    );
    final service = GirviInvoicePdfService();

    final a4Bytes = await service.build(
      draft: draft,
      format: GirviInvoiceFormat.a4,
    );
    final signatureBytes = await service.build(
      draft: draft,
      format: GirviInvoiceFormat.a4,
      templateId: PrintTemplateRegistry.lotusSignature.id,
    );
    final a5Bytes = await service.build(
      draft: draft,
      format: GirviInvoiceFormat.compactA5,
    );

    expect(a4Bytes, isNotEmpty);
    expect(signatureBytes, isNotEmpty);
    expect(a5Bytes, isNotEmpty);
    expect(
      GirviInvoiceFormat.compactA5.pageFormat.width,
      greaterThan(GirviInvoiceFormat.compactA5.pageFormat.height),
    );
    if (outputPath != null && outputPath.isNotEmpty) {
      await File(outputPath).writeAsBytes(a4Bytes);
    }
    if (a5OutputPath != null && a5OutputPath.isNotEmpty) {
      await File(a5OutputPath).writeAsBytes(a5Bytes);
    }
  });

  test('Girvi final flow supports long terms, A5 and duplicate copies',
      () async {
    final photoPath = _previewPhotoPath();
    final photoPaths = photoPath == null ? <String>[] : [photoPath];
    final englishTerms = List.generate(
      10,
      (index) =>
          '${index + 1}. This condition remains readable when its text wraps '
          'across multiple lines on the printed Girvi customer receipt.',
    ).join('\n');
    final defaultHindiLines =
        GirviBillingModel.defaults.termsAndConditionsHindi.split('\n');
    final hindiTerms = List.generate(
      10,
      (index) => defaultHindiLines[index % defaultHindiLines.length],
    ).join('\n');
    final draft = GirviInvoiceDraft(
      ticketNo: 'GRV-2026-LONG',
      createdAt: DateTime(2026, 6, 11),
      customerName: 'Long Terms Layout Customer',
      customerMobile: '90000 00000',
      customerCity: 'Gaya, Bihar',
      items: List.generate(
        6,
        (index) => GirviInvoiceItemDraft(
          serialNo: index + 1,
          metal: index.isEven ? 'Gold' : 'Silver',
          description: 'Pledged jewellery item ${index + 1}',
          purity: index.isEven ? '22K' : '92.5',
          pieces: 1,
          grossWeight: 10 + index.toDouble(),
          lessWeight: 0.25,
          netWeight: 9.75 + index,
          huid: index.isEven ? 'HUID-${index + 1}' : '-',
          photoPaths: photoPaths,
        ),
      ),
      loanAmount: 200000,
      interestRate: 1.5,
      durationMonths: 12,
      startDate: DateTime(2026, 6, 11),
      maturityDate: DateTime(2027, 6, 11),
      monthlyInterest: 3000,
      totalInterest: 36000,
      totalDue: 236000,
      payments: const [
        GirviInvoicePayment(label: 'Cash', amount: 100000),
        GirviInvoicePayment(label: 'UPI', amount: 100000),
      ],
      disbursementSummary: 'Cash + UPI',
      notes: 'Long-content print-flow verification.',
    );
    final settings = GirviBillingModel.defaults.copyWith(
      showNotes: true,
      printTermsAndConditions: true,
      termsAndConditions: englishTerms,
      termsAndConditionsHindi: hindiTerms,
      printCustomerDeclaration: true,
      printFooterMessage: true,
      footerMessage: 'Please keep this Girvi receipt safely.',
    );
    final service = GirviInvoicePdfService();

    final duplicateA4 = await service.build(
      draft: draft,
      format: GirviInvoiceFormat.a4,
      settings: settings,
      copies: 2,
      duplicateStamp: true,
    );
    final compactA5 = await service.build(
      draft: draft,
      format: GirviInvoiceFormat.compactA5,
      settings: settings,
    );

    expect(duplicateA4.length, greaterThan(10000));
    expect(compactA5.length, greaterThan(10000));

    final duplicateOutput =
        Platform.environment['GIRVI_DUPLICATE_PREVIEW_OUTPUT'];
    if (duplicateOutput != null && duplicateOutput.isNotEmpty) {
      await File(duplicateOutput).writeAsBytes(duplicateA4);
    }
    final compactOutput = Platform.environment['GIRVI_A5_PREVIEW_OUTPUT'];
    if (compactOutput != null && compactOutput.isNotEmpty) {
      await File(compactOutput).writeAsBytes(compactA5);
    }
  });
}

final _simpleDraft = GirviInvoiceDraft(
  ticketNo: 'GRV-TEMPLATE-001',
  createdAt: DateTime(2026, 9, 14),
  customerName: 'Template Test Customer',
  customerMobile: '9304479436',
  customerCity: 'Patna, Bihar',
  customerAddress: 'East Lakshmi Nagar, Khemnichak, Patna, Bihar 800027',
  items: const [
    GirviInvoiceItemDraft(
      serialNo: 1,
      metal: 'Gold',
      description: 'Gold ring',
      purity: '22K',
      pieces: 1,
      grossWeight: 10,
      lessWeight: 0.5,
      netWeight: 9.5,
      huid: 'HUID123',
    ),
  ],
  loanAmount: 40000,
  interestRate: 5,
  durationMonths: 6,
  startDate: DateTime(2026, 9, 14),
  maturityDate: DateTime(2027, 3, 14),
  monthlyInterest: 2000,
  totalInterest: 12000,
  totalDue: 52000,
  payments: const [
    GirviInvoicePayment(label: 'Cash', amount: 40000),
  ],
  disbursementSummary: 'Cash Rs 40,000.00',
);

final _releaseDraft = GirviInvoiceDraft(
  ticketNo: 'GRV-RELEASE-001',
  createdAt: DateTime(2026, 9, 14),
  customerName: 'Release Test Customer',
  customerMobile: '9304479436',
  customerCity: 'Patna, Bihar',
  customerAddress: 'East Lakshmi Nagar, Khemnichak, Patna, Bihar 800027',
  items: _simpleDraft.items,
  loanAmount: 40000,
  interestRate: 5,
  durationMonths: 6,
  startDate: DateTime(2026, 9, 14),
  maturityDate: DateTime(2027, 3, 14),
  monthlyInterest: 2000,
  totalInterest: 12000,
  totalDue: 52000,
  payments: const [
    GirviInvoicePayment(label: 'Cash', amount: 40000),
  ],
  disbursementSummary: 'Cash Rs 40,000.00',
  ledgerEntries: [
    GirviInvoiceLedgerEntry(
      date: DateTime(2026, 10, 14),
      typeLabel: 'Interest Collection',
      modeLabel: 'Cash',
      amount: 2000,
      interestAmount: 2000,
      balanceAfter: 40000,
      monthsCovered: 1,
      interestFromDate: DateTime(2026, 9, 14),
      interestToDate: DateTime(2026, 10, 14),
    ),
    GirviInvoiceLedgerEntry(
      date: DateTime(2026, 11, 14),
      typeLabel: 'Interest Collection',
      modeLabel: 'UPI',
      amount: 2000,
      interestAmount: 2000,
      balanceAfter: 40000,
      monthsCovered: 1,
      interestFromDate: DateTime(2026, 10, 14),
      interestToDate: DateTime(2026, 11, 14),
    ),
    GirviInvoiceLedgerEntry(
      date: DateTime(2026, 11, 20),
      typeLabel: 'Final Release',
      modeLabel: 'Cash',
      amount: 51500,
      principalAmount: 40000,
      interestAmount: 11500,
      discountAmount: 500,
    ),
  ],
  mode: GirviReceiptMode.release,
  accountStatus: 'Ready for Delivery',
  releaseDate: DateTime(2026, 11, 20),
  expectedDeliveryDate: DateTime(2026, 11, 21),
  releasePrincipal: 40000,
  releaseInterest: 11500,
  releaseDiscount: 500,
  releaseTotalAmount: 51500,
  releasePaymentMode: 'Cash',
  releasedBy: 'Test Staff',
);

final _compoundReleaseDraft = GirviInvoiceDraft(
  ticketNo: 'GRV-COMPOUND-001',
  createdAt: DateTime(2026, 9, 21),
  customerName: 'Compound Release Customer',
  customerMobile: '9304479436',
  customerCity: 'Patna, Bihar',
  customerAddress: 'East Lakshmi Nagar, Khemnichak, Patna, Bihar 800027',
  items: _simpleDraft.items,
  loanAmount: 10000,
  interestRate: 5,
  durationMonths: 9,
  startDate: DateTime(2022, 2, 21),
  maturityDate: DateTime(2022, 11, 21),
  monthlyInterest: 500,
  totalInterest: 78474,
  totalDue: 88474,
  payments: const [
    GirviInvoicePayment(label: 'Cash', amount: 10000),
  ],
  disbursementSummary: 'Cash Rs 10,000.00',
  ledgerEntries: [
    GirviInvoiceLedgerEntry(
      date: DateTime(2026, 9, 21),
      typeLabel: 'Girvi Release',
      modeLabel: 'Cash',
      amount: 88474,
      principalAmount: 10000,
      interestAmount: 78474,
      balanceAfter: 10000,
      monthsCovered: 55,
      interestFromDate: DateTime(2022, 2, 21),
      interestToDate: DateTime(2026, 9, 21),
    ),
  ],
  mode: GirviReceiptMode.release,
  accountStatus: 'Ready for Delivery',
  releaseDate: DateTime(2026, 9, 21),
  expectedDeliveryDate: DateTime(2026, 9, 21),
  releasePrincipal: 10000,
  releaseInterest: 78474,
  releaseTotalAmount: 88474,
  releasePaymentMode: 'Cash',
  releasedBy: 'Test Staff',
);

String? _previewPhotoPath() {
  final requested = Platform.environment['GIRVI_PREVIEW_PHOTO'];
  if (requested != null && File(requested).existsSync()) return requested;

  final bundledSample = File('lib/logo/gold.jpeg');
  return bundledSample.existsSync() ? bundledSample.absolute.path : null;
}

final _deliveredDraft = GirviInvoiceDraft(
  ticketNo: 'GRV-DELIVERED-001',
  createdAt: DateTime(2026, 11, 20),
  customerName: 'Delivered Test Customer',
  customerMobile: '9000000020',
  customerCity: 'Patna',
  items: _simpleDraft.items,
  loanAmount: 40000,
  interestRate: 5,
  durationMonths: 6,
  startDate: DateTime(2026, 5, 20),
  maturityDate: DateTime(2026, 11, 20),
  payments: _simpleDraft.payments,
  disbursementSummary: 'Cash',
  ledgerEntries: [
    GirviInvoiceLedgerEntry(
      date: DateTime(2026, 10, 20),
      typeLabel: 'Interest Payment',
      modeLabel: 'Cash',
      amount: 2000,
      interestAmount: 2000,
    ),
    GirviInvoiceLedgerEntry(
      date: DateTime(2026, 11, 20),
      typeLabel: 'Final Release',
      modeLabel: 'Cash',
      amount: 42000,
      principalAmount: 40000,
      interestAmount: 2000,
    ),
  ],
  mode: GirviReceiptMode.release,
  accountStatus: 'Released',
  releaseDate: DateTime(2026, 11, 20),
  deliveredAt: DateTime(2026, 11, 20),
  releasePrincipal: 40000,
  releaseInterest: 2000,
  releaseTotalAmount: 42000,
  releasePaymentMode: 'Cash',
);

int _releaseWatermarkCount(Uint8List bytes) {
  const color = PdfColor.fromInt(GirviClosurePalette.releasedWatermark);
  final stroke = '${color.red.toStringAsFixed(5)} '
      '${color.green.toStringAsFixed(5)} '
      '${color.blue.toStringAsFixed(5)} RG 4 w';
  final source = latin1.decode(bytes);
  var count = 0;
  for (final match in RegExp(r'stream\r?\n').allMatches(source)) {
    final streamEnd = source.indexOf('endstream', match.end);
    if (streamEnd < 0) continue;
    var dataEnd = streamEnd;
    while (dataEnd > match.end &&
        (bytes[dataEnd - 1] == 10 || bytes[dataEnd - 1] == 13)) {
      dataEnd--;
    }
    try {
      final decoded = latin1.decode(
        ZLibDecoder().convert(bytes.sublist(match.end, dataEnd)),
      );
      count += stroke.allMatches(decoded).length;
    } catch (_) {
      // Image and font streams are not page drawing commands.
    }
  }
  return count;
}

int _pdfPageCount(List<int> bytes) {
  final source = String.fromCharCodes(bytes);
  return RegExp(r'/Type\s*/Page\b').allMatches(source).length;
}

class _SavedInvoiceStore extends GirviInvoiceDocumentStore {
  const _SavedInvoiceStore(this.bytes);

  final Uint8List bytes;

  @override
  Future<Uint8List?> readInvoice({
    required int? loanId,
    required String ticketNo,
  }) async =>
      bytes;
}

class _AppendixService extends GirviInvoicePdfService {
  _AppendixService(this.bytes);

  final Uint8List bytes;

  @override
  Future<Uint8List> buildLifecycleAppendix({
    required GirviInvoiceDraft draft,
    String templateId = PrintTemplateRegistry.defaultTemplateId,
  }) async =>
      bytes;
}

class _CapturingAssembler extends GirviPdfDocumentAssembler {
  Uint8List? issuedInvoice;
  Uint8List? appendix;

  @override
  Future<Uint8List> assemble({
    required Uint8List issuedInvoice,
    Uint8List? appendix,
    required GirviInvoiceDraft draft,
  }) async {
    this.issuedInvoice = issuedInvoice;
    this.appendix = appendix;
    return Uint8List.fromList([9]);
  }
}
