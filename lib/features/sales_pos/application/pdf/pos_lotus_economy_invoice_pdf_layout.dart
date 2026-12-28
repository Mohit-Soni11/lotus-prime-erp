import 'pos_jewellery_invoice_pdf_layout.dart';

class PosLotusEconomyInvoicePdfLayout extends PosJewelleryInvoicePdfLayout {
  const PosLotusEconomyInvoicePdfLayout({
    required super.scopeService,
    required super.metalPrintSettings,
    super.suppressPaymentSettlement,
    super.textRenderer,
  });

  @override
  bool get isEconomy => true;
}
