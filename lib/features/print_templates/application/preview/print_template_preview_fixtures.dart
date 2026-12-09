import 'package:intl/intl.dart';
import 'package:lotus_erp/core/pdf/standard_amount_words.dart';

import '../../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import '../../../../models/sales_orders/sales_pos_models/sales_pos_models.dart';
import '../../../sales_pos/application/pdf/pos_invoice_print_config.dart';
import '../../../settings/billing_setup/shop_info/domain/shop_print_information.dart';
import '../../../../models/setting/billing_setup/booking_advance_billing_model.dart';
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
    final isBooking = documentType == PrintTemplateDocumentType.bookingAdvance;
    final title = isBooking ? 'BOOKING INVOICE' : documentType.label;
    final date = DateFormat('dd MMM yyyy').format(DateTime.now());
    const number = 'PREVIEW-001';
    final isPurchase =
        documentType == PrintTemplateDocumentType.purchaseVoucher ||
            documentType == PrintTemplateDocumentType.purchaseReturn;
    final isGirvi = documentType == PrintTemplateDocumentType.girviReceipt;
    final partyLabel = isPurchase ? 'Seller' : 'Customer';
    final amountLabel = isGirvi ? 'Loan Amount' : 'Total Amount';
    final amount = isGirvi ? 'Rs. 20,000.00' : 'Rs. 33,000.00';

    return LotusPrintableDocument(
      shopProfile: shopProfile,
      template: template,
      profile: PrintTemplatePdfProfile.forTemplate(template.id),
      title: title,
      subtitle:
          isBooking ? 'CUSTOMER COPY' : 'Sample document for template preview',
      documentNumberLabel: 'Document No',
      documentNumber: number,
      documentDateLabel: 'Date',
      documentDate: date,
      badgeLabel: 'PREVIEW',
      showHeaderBadge: !isBooking,
      showHeaderDocumentMeta: !isBooking,
      showShopGstin: !isBooking,
      primaryPanel: LotusPrintablePanel(
        title: '$partyLabel DETAILS',
        prominentFirstDetailValue: isBooking,
        details: [
          LotusPrintableDetail(
            iconKey: 'customer',
            label: isBooking ? '' : partyLabel,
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
        title: isBooking ? 'INVOICE DETAILS' : 'DOCUMENT DETAILS',
        details: [
          const LotusPrintableDetail(
            iconKey: 'invoice',
            label: 'Invoice No.',
            value: number,
            highlight: true,
          ),
          LotusPrintableDetail(
            iconKey: 'calendar',
            label: isBooking ? 'Invoice Date' : 'Date',
            value: date,
          ),
          if (isBooking)
            const LotusPrintableDetail(
              iconKey: 'calendar',
              label: 'Delivery Date',
              value: '24 Dec 2026',
            ),
          LotusPrintableDetail(
            iconKey: 'items',
            label: isBooking ? 'Rate Type' : 'Type',
            value: isBooking ? 'LOCKED RATE' : title,
          ),
        ],
      ),
      itemTable: LotusPrintableTable(
        title: isBooking ? 'BOOKING DETAILS' : 'ITEM DETAILS',
        headers: isBooking
            ? const [
                'S.No.',
                'Item Description',
                'Metal',
                'Purity',
                'Approx. Wt.',
                'Rate Type',
                'Delivery Date',
                'Estimate',
                'Advance',
              ]
            : const ['#', 'Description', 'Metal', 'Weight', 'Amount'],
        rows: [
          isBooking
              ? const [
                  '1',
                  'Gold Ring',
                  'Gold',
                  '22KT',
                  '5.000 g',
                  'LOCKED',
                  '24 Dec 2026',
                  'Rs. 33,000.00',
                  'Rs. 20,000.00',
                ]
              : [
                  '1',
                  isGirvi ? 'Pledged Gold Ring' : 'Gold Ring',
                  'Gold',
                  '5.000 g',
                  amount,
                ],
        ],
      ),
      settlementPanels: isBooking
          ? [
              const LotusPrintablePanel(
                title: 'ADVANCE PAYMENT DETAILS',
                details: [
                  LotusPrintableDetail(
                    iconKey: 'payment',
                    label: 'Advance Received',
                    value: 'Rs. 20,000.00',
                    highlight: true,
                  ),
                  LotusPrintableDetail(
                    iconKey: 'items',
                    label: 'Payment Entries',
                    value: '1',
                  ),
                ],
              ),
              const LotusPrintablePanel(
                title: 'BOOKING SUMMARY',
                details: [
                  LotusPrintableDetail(
                    iconKey: 'amount',
                    label: 'Estimated Booking Value',
                    value: 'Rs. 33,000.00',
                    highlight: true,
                  ),
                  LotusPrintableDetail(
                    iconKey: 'payment',
                    label: 'Advance Applied',
                    value: 'Rs. 20,000.00',
                  ),
                  LotusPrintableDetail(
                    iconKey: 'amount',
                    label: 'Balance Due',
                    value: 'Rs. 13,000.00',
                    highlight: true,
                  ),
                ],
              ),
            ]
          : [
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
                    label: 'Paid',
                    value: amount,
                  ),
                ],
              ),
            ],
      policySections: isBooking
          ? const [
              LotusPrintablePolicySection(
                title: 'ADVANCE BOOKING POLICY',
                hindiTitle: 'एडवांस बुकिंग नीति',
                body: BookingAdvanceBillingModel.defaultTermsAndConditions,
                inlineHindiClauseTitle: true,
              ),
            ]
          : const [],
      footerMessage: 'Sample preview. No transaction has been created.',
      amountInWords: isBooking ? StandardAmountWords.rupees(20000) : '',
      renderPolicySectionsAsPages: isBooking,
      startPolicySectionsOnNewPage: true,
      showLegalSignatureFooter: true,
      policyPageChrome:
          isBooking && template.id == PrintTemplateRegistry.lotusStandard.id,
    );
  }

  static String _fallback(String value, String fallback) =>
      value.trim().isEmpty ? fallback : value.trim();
}
