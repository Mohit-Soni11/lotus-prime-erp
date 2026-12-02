import 'package:intl/intl.dart';

import '../../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import '../../../../models/sales_orders/sales_pos_models/sales_pos_models.dart';
import '../../../sales_pos/application/pdf/pos_invoice_print_config.dart';
import '../../../settings/billing_setup/shop_info/domain/shop_print_information.dart';
import '../../domain/print_template_pdf_profile.dart';
import '../../domain/print_template_registry.dart';
import '../global/lotus_printable_document.dart';

/// Sample values are confined to previews and never saved as transactions.
class PrintTemplatePreviewFixtures {
  PrintTemplatePreviewFixtures._();

  static Map<MetalType, BillSettings> get salesPrintSettings => {
        MetalType.gold: BillSettings(),
      };

  static PosInvoiceModel salesInvoice(ShopPrintDocumentProfile shopProfile) {
    final item = SaleItemModel(metal: MetalType.gold);
    item.descCtrl.text = 'Gold Ring';
    item.purityCtrl.text = '22KT';
    item.grossCtrl.text = '5.000';
    item.lessCtrl.text = '0';
    item.rateCtrl.text = '6500';
    item.makingCtrl.text = '500';
    final total = item.totalValue;

    return PosInvoiceModel(
      invoiceNumber: 'PREVIEW-001',
      invoiceDate: DateTime.now(),
      billType: BillType.normal,
      billingMode: BillingMode.retail,
      shopName: _fallback(shopProfile.primaryName, 'Lotus Jewellers'),
      shopAddress: shopProfile.primaryAddress,
      shopPhone: shopProfile.primaryPhone,
      shopGstin: shopProfile.gstin,
      shopLogoPath: shopProfile.logoPath ?? '',
      shopLogoShape: shopProfile.logoShape,
      shopPrintFields: shopProfile.fields,
      shopPrintProfileApplied: shopProfile.fields.isNotEmpty,
      shopSignaturePath: shopProfile.signaturePath ?? '',
      shopSignatureShape: shopProfile.signatureShape,
      customerName: 'Sample Customer',
      customerMobile: '9876543210',
      customerCity: 'Sample City',
      customerPan: '',
      customerGstin: '',
      tradeInMode: TradeInAdjustMode.cashAdjust,
      saleItems: [item],
      tradeInItems: const [],
      grossAmount: total,
      discountAmount: 0,
      taxableAmount: total,
      cgst: 0,
      sgst: 0,
      totalGst: 0,
      totalTradeInDeduction: 0,
      grandTotal: total,
      cashPaid: total,
      upiPaid: 0,
      cardPaid: 0,
      advancePaid: 0,
      balanceDue: 0,
      totalMakingCharge: item.makingAmt,
    );
  }

  static LotusPrintableDocument document({
    required PrintTemplateDefinition template,
    required PrintTemplateDocumentType documentType,
    required ShopPrintDocumentProfile shopProfile,
  }) {
    final title = documentType.label;
    final date = DateFormat('dd MMM yyyy').format(DateTime.now());
    const number = 'PREVIEW-001';
    final isPurchase =
        documentType == PrintTemplateDocumentType.purchaseVoucher ||
            documentType == PrintTemplateDocumentType.purchaseReturn;
    final isGirvi = documentType == PrintTemplateDocumentType.girviReceipt;
    final isBooking = documentType == PrintTemplateDocumentType.bookingAdvance;
    final partyLabel = isPurchase ? 'Seller' : 'Customer';
    final amountLabel = isGirvi ? 'Loan Amount' : 'Total Amount';
    final amount = isGirvi ? 'Rs. 20,000.00' : 'Rs. 33,000.00';

    return LotusPrintableDocument(
      shopProfile: shopProfile,
      template: template,
      profile: PrintTemplatePdfProfile.forTemplate(template.id),
      title: title,
      subtitle: 'Sample document for template preview',
      documentNumberLabel: 'Document No',
      documentNumber: number,
      documentDateLabel: 'Date',
      documentDate: date,
      badgeLabel: 'PREVIEW',
      primaryPanel: LotusPrintablePanel(
        title: '$partyLabel DETAILS',
        details: [
          LotusPrintableDetail(
            iconKey: 'customer',
            label: partyLabel,
            value: 'Sample $partyLabel',
            highlight: true,
          ),
          const LotusPrintableDetail(
            iconKey: 'phone',
            label: 'Mobile',
            value: '9876543210',
          ),
        ],
      ),
      secondaryPanel: LotusPrintablePanel(
        title: 'DOCUMENT DETAILS',
        details: [
          const LotusPrintableDetail(
            iconKey: 'invoice',
            label: 'Document No',
            value: number,
            highlight: true,
          ),
          LotusPrintableDetail(
            iconKey: 'calendar',
            label: 'Date',
            value: date,
          ),
          LotusPrintableDetail(
            iconKey: 'items',
            label: 'Type',
            value: title,
          ),
        ],
      ),
      itemTable: LotusPrintableTable(
        title: isBooking ? 'BOOKING DETAILS' : 'ITEM DETAILS',
        headers: const ['#', 'Description', 'Metal', 'Weight', 'Amount'],
        rows: [
          [
            '1',
            isGirvi ? 'Pledged Gold Ring' : 'Gold Ring',
            'Gold',
            '5.000 g',
            amount,
          ],
        ],
      ),
      settlementPanels: [
        LotusPrintablePanel(
          title: isGirvi ? 'LOAN SUMMARY' : 'PAYMENT SUMMARY',
          details: [
            LotusPrintableDetail(
              iconKey: 'amount',
              label: amountLabel,
              value: amount,
              highlight: true,
            ),
            LotusPrintableDetail(
              iconKey: 'payment',
              label: isBooking ? 'Advance Received' : 'Paid',
              value: amount,
            ),
          ],
        ),
      ],
      policySections: const [],
      footerMessage: 'Sample preview. No transaction has been created.',
      showLegalSignatureFooter: true,
    );
  }

  static String _fallback(String value, String fallback) =>
      value.trim().isEmpty ? fallback : value.trim();
}
