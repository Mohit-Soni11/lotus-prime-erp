import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/formatting/invoice_address_formatter.dart';
import '../../core/pdf/lotus_pdf_theme.dart';
import '../../core/pdf/lotus_pdf_text_renderer.dart';
import '../../core/pdf/standard_amount_words.dart';
import '../../features/print_templates/application/global/lotus_print_template_renderer_registry.dart';
import '../../features/print_templates/application/global/lotus_printable_document.dart';
import '../../features/print_templates/domain/print_template_pdf_profile.dart';
import '../../features/print_templates/domain/print_template_registry.dart';
import '../../features/settings/billing_setup/shop_info/data/shop_print_information_repository.dart';
import '../../features/settings/billing_setup/shop_info/domain/shop_print_information.dart';
import '../../models/purchase/purchase_entry/purchase_item_model.dart';
import '../../models/purchase/purchase_enums/purchase_enums.dart';
import '../../models/setting/billing_setup/purchase_billing_model.dart';
import '../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import 'purchase_entry_controller.dart';
part 'purchase_invoice/printable_purchase.dart';
part 'purchase_invoice/thermal_purchase.dart';
part 'purchase_invoice/purchase_formatting.dart';

class CustomerMetalPurchaseInvoiceLine {
  final String metalKey;
  final String metalName;
  final String description;
  final double grossWeight;
  final double lessWeight;
  final double netWeight;
  final double purity;
  final double fineWeight;
  final double rate;
  final double totalValue;

  const CustomerMetalPurchaseInvoiceLine({
    this.metalKey = '',
    required this.metalName,
    required this.description,
    required this.grossWeight,
    required this.lessWeight,
    required this.netWeight,
    required this.purity,
    required this.fineWeight,
    required this.rate,
    required this.totalValue,
  });

  factory CustomerMetalPurchaseInvoiceLine.fromItem(PurchaseItemModel item) {
    return CustomerMetalPurchaseInvoiceLine(
      metalKey: item.metal.name,
      metalName: item.metal.displayName,
      description: item.descCtrl.text,
      grossWeight: item.grossWt,
      lessWeight: item.lessWt,
      netWeight: item.netWt,
      purity: item.purity,
      fineWeight: item.fineWt,
      rate: item.rate,
      totalValue: item.totalValue,
    );
  }
}

class CustomerMetalPurchaseInvoiceData {
  final String purchaseNo;
  final String sellerName;
  final String sellerMobile;
  final String sellerAddress;
  final String sellerPanOrAadhaar;
  final String sellerPhotoPath;
  final DateTime? payoutCommitmentDate;
  final List<CustomerMetalPurchaseInvoiceLine> lineItems;
  final double grossPurchaseAmount;
  final double sellerPayable;
  final double cashPaid;
  final double upiPaid;
  final double cardPaid;
  final double totalPaid;
  final double balanceDue;
  final bool hasPendingSellerPayout;
  final bool hasSellerPayoutExcess;

  const CustomerMetalPurchaseInvoiceData({
    required this.purchaseNo,
    required this.sellerName,
    required this.sellerMobile,
    required this.sellerAddress,
    required this.sellerPanOrAadhaar,
    this.sellerPhotoPath = '',
    required this.payoutCommitmentDate,
    required this.lineItems,
    required this.grossPurchaseAmount,
    required this.sellerPayable,
    required this.cashPaid,
    required this.upiPaid,
    required this.cardPaid,
    required this.totalPaid,
    required this.balanceDue,
    required this.hasPendingSellerPayout,
    required this.hasSellerPayoutExcess,
  });

  factory CustomerMetalPurchaseInvoiceData.fromController(
    PurchaseEntryController controller,
  ) {
    return CustomerMetalPurchaseInvoiceData(
      purchaseNo: controller.formattedPurchaseNo,
      sellerName: controller.nameCtrl.text,
      sellerMobile: controller.mobileCtrl.text,
      sellerAddress: controller.cityCtrl.text,
      sellerPanOrAadhaar: controller.panCtrl.text,
      sellerPhotoPath: controller.sellerPhotoPath ?? '',
      payoutCommitmentDate: controller.payoutCommitmentDate,
      lineItems: controller.items
          .where((item) => item.hasContent)
          .map(CustomerMetalPurchaseInvoiceLine.fromItem)
          .toList(growable: false),
      grossPurchaseAmount: controller.grossPurchaseAmount,
      sellerPayable: controller.grandTotal,
      cashPaid: controller.cashPaid,
      upiPaid: controller.upiPaid,
      cardPaid: controller.cardPaid,
      totalPaid: controller.totalPaid,
      balanceDue: controller.balanceDue,
      hasPendingSellerPayout: controller.hasPendingSellerPayout,
      hasSellerPayoutExcess: controller.hasSellerPayoutExcess,
    );
  }

  CustomerMetalPurchaseInvoiceData scopedToMetal(String? metalKey) {
    final normalized = metalKey?.trim().toLowerCase() ?? '';
    if (normalized.isEmpty) return this;

    final scopedItems = lineItems
        .where((item) =>
            item.metalKey.trim().toLowerCase() == normalized ||
            item.metalName.trim().toLowerCase() == normalized)
        .toList(growable: false);
    if (scopedItems.isEmpty || scopedItems.length == lineItems.length) {
      return this;
    }

    final scopedGross = scopedItems.fold<double>(
      0,
      (sum, item) => sum + item.totalValue,
    );
    final ratio = grossPurchaseAmount.abs() <= 0.005
        ? 0.0
        : scopedGross / grossPurchaseAmount;
    final scopedPayable = _roundCurrency(sellerPayable * ratio);
    final scopedCashPaid = _roundCurrency(cashPaid * ratio);
    final scopedUpiPaid = _roundCurrency(upiPaid * ratio);
    final scopedCardPaid = _roundCurrency(cardPaid * ratio);
    final scopedTotalPaid =
        _roundCurrency(scopedCashPaid + scopedUpiPaid + scopedCardPaid);
    final scopedBalanceDue = _roundCurrency(scopedPayable - scopedTotalPaid);

    return CustomerMetalPurchaseInvoiceData(
      purchaseNo: purchaseNo,
      sellerName: sellerName,
      sellerMobile: sellerMobile,
      sellerAddress: sellerAddress,
      sellerPanOrAadhaar: sellerPanOrAadhaar,
      sellerPhotoPath: sellerPhotoPath,
      payoutCommitmentDate: payoutCommitmentDate,
      lineItems: scopedItems,
      grossPurchaseAmount: _roundCurrency(scopedGross),
      sellerPayable: scopedPayable,
      cashPaid: scopedCashPaid,
      upiPaid: scopedUpiPaid,
      cardPaid: scopedCardPaid,
      totalPaid: scopedTotalPaid,
      balanceDue: scopedBalanceDue,
      hasPendingSellerPayout: scopedBalanceDue > 0.005,
      hasSellerPayoutExcess: scopedBalanceDue < -0.005,
    );
  }

  static double _roundCurrency(double value) {
    return double.parse(value.toStringAsFixed(2));
  }
}

class _PurchaseInvoiceColumn {
  final String key;
  final String label;
  final double width;
  final bool alignRight;

  const _PurchaseInvoiceColumn({
    required this.key,
    required this.label,
    required this.width,
    this.alignRight = true,
  });
}

class CustomerMetalPurchaseInvoiceService {
  CustomerMetalPurchaseInvoiceService._();

  static final NumberFormat _amountFormat =
      NumberFormat('#,##,##0.00', 'en_IN');
  static final DateFormat _dateFormat = DateFormat('dd MMM yyyy');
  static final ShopPrintInformationRepository _shopProfileRepository =
      ShopPrintInformationRepository();

  static const PdfColor _ink = PdfColor.fromInt(0xFF111827);
  static const PdfColor _muted = PdfColor.fromInt(0xFF4B5563);
  static const PdfColor _line = PdfColor.fromInt(0xFFD8DEE8);
  static const PdfColor _gold = PdfColor.fromInt(0xFFC89421);
  static const PdfColor _goldSoft = PdfColor.fromInt(0xFFFBF6E9);

  static Future<void> printInvoice(PurchaseEntryController controller) async {
    final invoice = CustomerMetalPurchaseInvoiceData.fromController(controller);
    final bytes = await buildInvoiceBytesForData(invoice);
    await Printing.layoutPdf(
      name: _fileName(invoice),
      onLayout: (_) async => bytes,
    );
  }

  static Future<Uint8List> buildInvoiceBytes(
    PurchaseEntryController controller, {
    ShopPrintDocumentProfile? shopProfileOverride,
    DateTime? invoiceDate,
    String templateId = PrintTemplateRegistry.defaultTemplateId,
    PrintFormat format = PrintFormat.a4,
    Map<String, PurchaseBillingModel> displaySettings =
        const <String, PurchaseBillingModel>{},
    int copies = 1,
    bool includeDuplicateStamp = false,
    String? metalScope,
  }) async {
    return buildInvoiceBytesForData(
      CustomerMetalPurchaseInvoiceData.fromController(controller),
      shopProfileOverride: shopProfileOverride,
      invoiceDate: invoiceDate,
      templateId: templateId,
      format: format,
      displaySettings: displaySettings,
      copies: copies,
      includeDuplicateStamp: includeDuplicateStamp,
      metalScope: metalScope,
    );
  }

  static Future<Uint8List> buildInvoiceBytesForData(
    CustomerMetalPurchaseInvoiceData invoice, {
    ShopPrintDocumentProfile? shopProfileOverride,
    DateTime? invoiceDate,
    String templateId = PrintTemplateRegistry.defaultTemplateId,
    PrintFormat format = PrintFormat.a4,
    Map<String, PurchaseBillingModel> displaySettings =
        const <String, PurchaseBillingModel>{},
    int copies = 1,
    bool includeDuplicateStamp = false,
    String? metalScope,
  }) async {
    final scopedInvoice = invoice.scopedToMetal(metalScope);

    if (scopedInvoice.lineItems.isEmpty) {
      throw StateError(
          'Add at least one metal item before generating invoice.');
    }

    final shopProfile = shopProfileOverride ??
        await _shopProfileRepository.loadDocumentProfile();
    final resolvedTemplate = PrintTemplateRegistry.byId(templateId);
    final printableDocument = format == PrintFormat.a4
        ? _printableDocument(
            shopProfile: shopProfile,
            invoice: scopedInvoice,
            invoiceDate: invoiceDate ?? DateTime.now(),
            templateId: resolvedTemplate.id,
            displaySettings: displaySettings,
          )
        : null;
    final textRenderer =
        printableDocument == null ? null : await LotusPdfTextRenderer.create();
    if (printableDocument != null && textRenderer != null) {
      await LotusPrintTemplateRendererRegistry.warmPolicyText(
        printableDocument,
        textRenderer,
      );
    }

    final document = pw.Document(
      title: 'Customer Metal Purchase ${invoice.purchaseNo}',
      author: _shopName(shopProfile),
      creator: 'Lotus ERP',
      subject:
          'Customer Metal Purchase Invoice (${PrintTemplateRegistry.labelFor(templateId)})',
      theme: await _documentTheme(),
    );

    final normalizedCopies = copies.clamp(1, 5).toInt();
    for (var copyIndex = 0; copyIndex < normalizedCopies; copyIndex++) {
      final duplicate = includeDuplicateStamp && copyIndex > 0;
      document.addPage(
        pw.MultiPage(
          pageFormat: _pageFormatFor(format),
          margin: _pageMarginFor(
            format,
            lotusStandard: printableDocument?.profile.isStandard ?? false,
          ),
          header: (context) {
            if (format != PrintFormat.a4 ||
                printableDocument?.profile.isStandard != true ||
                printableDocument?.policyPageChrome != true ||
                context.pageNumber <= 1) {
              return pw.SizedBox();
            }
            return LotusPrintTemplateRendererRegistry.standardPolicyPageHeader(
              printableDocument!,
              textRenderer!,
            );
          },
          footer: (context) {
            if (format != PrintFormat.a4 ||
                printableDocument?.profile.isStandard != true ||
                printableDocument?.policyPageChrome != true ||
                context.pageNumber <= 1) {
              return pw.SizedBox();
            }
            return LotusPrintTemplateRendererRegistry.standardPolicyPageFooter(
              printableDocument!,
              context,
            );
          },
          build: (_) {
            if (format == PrintFormat.a4 &&
                printableDocument != null &&
                textRenderer != null) {
              return LotusPrintTemplateRendererRegistry.buildA4(
                templateId: resolvedTemplate.id,
                context: LotusPrintTemplateRenderContext(
                  document: printableDocument,
                  textRenderer: textRenderer,
                ),
                isDuplicateCopy: duplicate,
              );
            }

            final content = _thermalContent(
              shopProfile,
              scopedInvoice,
              invoiceDate ?? DateTime.now(),
              format,
              displaySettings,
            );
            return [
              if (duplicate) _duplicateStamp(format),
              ...content,
            ];
          },
        ),
      );
    }

    return document.save();
  }

  @visibleForTesting
  static LotusPrintableDocument buildPrintableDocumentForTesting(
    CustomerMetalPurchaseInvoiceData invoice, {
    ShopPrintDocumentProfile shopProfile = ShopPrintDocumentProfile.empty,
    DateTime? invoiceDate,
    String templateId = PrintTemplateRegistry.defaultTemplateId,
    Map<String, PurchaseBillingModel> displaySettings =
        const <String, PurchaseBillingModel>{},
    String? metalScope,
  }) {
    final scopedInvoice = invoice.scopedToMetal(metalScope);
    return _printableDocument(
      shopProfile: shopProfile,
      invoice: scopedInvoice,
      invoiceDate: invoiceDate ?? DateTime.now(),
      templateId: PrintTemplateRegistry.byId(templateId).id,
      displaySettings: displaySettings,
    );
  }

  static const String _legalSellerDeclarationText =
      'The seller confirms lawful ownership of the listed metal item(s), voluntary sale to the business, and acceptance of the verified weight, purity, value, payout mode and commitment date, if any.\n'
      'विक्रेता listed metal item(s) के lawful ownership, business को voluntary sale, verified weight, purity, value, payout mode और commitment date, यदि कोई हो, को स्वीकार करता/करती है.\n'
      'The seller declares that the item(s) are free from theft, dispute, pledge, loan, lien, police case or third-party claim, and accepts full responsibility for any false declaration or future claim.\n'
      'विक्रेता घोषणा करता/करती है कि item(s) theft, dispute, pledge, loan, lien, police case या third-party claim से मुक्त हैं और false declaration या future claim की पूरी जिम्मेदारी स्वीकार करता/करती है.\n'
      'After the agreed payout is released or recorded, ownership and possession rights of the item(s) stand transferred to the business.\n'
      'Agreed payout release या record होने के बाद item(s) का ownership और possession rights business को transfer माना जाएगा.';
}
