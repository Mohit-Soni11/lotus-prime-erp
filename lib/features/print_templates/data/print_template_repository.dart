import '../../../models/setting/billing_setup/sales_billing_model.dart';
import '../../../repositories/setting/billing_setup/girvi_billing_repo.dart';
import '../../../repositories/setting/billing_setup/purchase_billing_repo.dart';
import '../../../repositories/setting/billing_setup/sales_billing_repo.dart';
import '../domain/print_template_registry.dart';

class PrintTemplateRepository {
  final SalesBillingRepo _salesRepo;
  final PurchaseBillingRepo _purchaseRepo;
  final GirviBillingRepo _girviRepo;

  PrintTemplateRepository({
    SalesBillingRepo? salesRepo,
    PurchaseBillingRepo? purchaseRepo,
    GirviBillingRepo? girviRepo,
  })  : _salesRepo = salesRepo ?? SalesBillingRepo(),
        _purchaseRepo = purchaseRepo ?? PurchaseBillingRepo(),
        _girviRepo = girviRepo ?? GirviBillingRepo();

  Future<String?> loadSharedDefaultTemplateId() async {
    final selected = <String>{};
    for (final metal in BillingMetal.all) {
      selected.add(PrintTemplateRegistry.byId(
        (await _salesRepo.fetchForMetal(metal)).selectedTemplate,
      ).id);
      selected.add(PrintTemplateRegistry.byId(
        (await _purchaseRepo.fetchForMetal(metal)).selectedTemplate,
      ).id);
    }
    selected.add(PrintTemplateRegistry.byId(
      (await _girviRepo.fetch()).selectedTemplate,
    ).id);
    return selected.length == 1 ? selected.single : null;
  }

  Future<String> loadDefaultForDocument(
    PrintTemplateDocumentType documentType, {
    String metal = BillingMetal.gold,
  }) async {
    final configured = switch (documentType) {
      PrintTemplateDocumentType.salesInvoice ||
      PrintTemplateDocumentType.salesReturn ||
      PrintTemplateDocumentType.bookingAdvance =>
        (await _salesRepo.fetchForMetal(metal)).selectedTemplate,
      PrintTemplateDocumentType.purchaseVoucher ||
      PrintTemplateDocumentType.purchaseReturn =>
        (await _purchaseRepo.fetchForMetal(metal)).selectedTemplate,
      PrintTemplateDocumentType.girviReceipt =>
        (await _girviRepo.fetch()).selectedTemplate,
    };
    final resolved = PrintTemplateRegistry.byId(configured);
    return resolved.supports(documentType)
        ? resolved.id
        : PrintTemplateRegistry.forDocument(documentType).first.id;
  }

  Future<void> applyDefaultTemplate({
    String templateId = PrintTemplateRegistry.defaultTemplateId,
  }) async {
    await _salesRepo.seedDefaults();
    await _purchaseRepo.seedDefaults();
    await _girviRepo.seedDefault();

    for (final metal in BillingMetal.all) {
      final sales = await _salesRepo.fetchForMetal(metal);
      final salesSaved = await _salesRepo.saveForMetal(
        sales.copyWith(selectedTemplate: templateId),
      );
      if (!salesSaved) throw StateError('Sales template could not be saved.');

      final purchase = await _purchaseRepo.fetchForMetal(metal);
      final purchaseSaved = await _purchaseRepo.saveForMetal(
        purchase.copyWith(selectedTemplate: templateId),
      );
      if (!purchaseSaved) {
        throw StateError('Purchase template could not be saved.');
      }
    }

    final girvi = await _girviRepo.fetch();
    final girviSaved =
        await _girviRepo.save(girvi.copyWith(selectedTemplate: templateId));
    if (!girviSaved) throw StateError('Girvi template could not be saved.');
  }
}
