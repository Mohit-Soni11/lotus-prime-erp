import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/print_templates/data/print_template_repository.dart';
import 'package:lotus_erp/features/print_templates/domain/print_template_registry.dart';
import 'package:lotus_erp/models/setting/billing_setup/sales_billing_model.dart';
import 'package:lotus_erp/repositories/setting/billing_setup/girvi_billing_repo.dart';
import 'package:lotus_erp/repositories/setting/billing_setup/purchase_billing_repo.dart';
import 'package:lotus_erp/repositories/setting/billing_setup/sales_billing_repo.dart';

void main() {
  test('shared default reflects saved billing settings and mixed choices',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final sales = SalesBillingRepo(db: db);
    final repository = PrintTemplateRepository(
      salesRepo: sales,
      purchaseRepo: PurchaseBillingRepo(db: db),
      girviRepo: GirviBillingRepo(db: db),
    );
    try {
      expect(await repository.loadSharedDefaultTemplateId(),
          PrintTemplateRegistry.defaultTemplateId);
      await repository.applyDefaultTemplate(
        templateId: PrintTemplateRegistry.lotusSignature.id,
      );
      expect(await repository.loadSharedDefaultTemplateId(),
          PrintTemplateRegistry.lotusSignature.id);
      for (final type in PrintTemplateDocumentType.values) {
        expect(
          await repository.loadDefaultForDocument(type),
          PrintTemplateRegistry.lotusSignature.id,
          reason: '${type.label} should use the selected shared default',
        );
      }

      final metal = BillingMetal.all.first;
      final current = await sales.fetchForMetal(metal);
      expect(
        await sales.saveForMetal(current.copyWith(
            selectedTemplate: PrintTemplateRegistry.lotusEconomy.id)),
        isTrue,
      );
      expect(await repository.loadSharedDefaultTemplateId(), isNull);
    } finally {
      await db.close();
    }
  });
}
