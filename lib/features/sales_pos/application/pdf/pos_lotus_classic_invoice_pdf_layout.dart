import 'pos_jewellery_invoice_pdf_layout.dart';

class PosLotusClassicInvoicePdfLayout extends PosJewelleryInvoicePdfLayout {
  const PosLotusClassicInvoicePdfLayout({
    required super.scopeService,
    required super.metalPrintSettings,
    super.suppressPaymentSettlement,
    super.textRenderer,
  });

  @override
  bool get isEconomy => false;
}
