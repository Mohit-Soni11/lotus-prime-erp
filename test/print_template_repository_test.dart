import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/print_templates/data/print_template_repository.dart';
import 'package:lotus_erp/features/print_templates/domain/print_template_registry.dart';
import 'package:lotus_erp/models/setting/billing_setup/sales_billing_model.dart';
import 'package:lotus_erp/models/setting/billing_setup/purchase_billing_model.dart';
import 'package:lotus_erp/repositories/setting/billing_setup/girvi_billing_repo.dart';
import 'package:lotus_erp/repositories/setting/billing_setup/purchase_billing_repo.dart';
import 'package:lotus_erp/repositories/setting/billing_setup/sales_billing_repo.dart';

void main() {
  test('shared default reflects saved billing settings and mixed choices',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final sales = SalesBillingRepo(db: db);
    final repository = PrintTemplateRepository(
      db: db,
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

  test('failed default change rolls back every billing module', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final purchase = _FailingPurchaseBillingRepo(db);
    final repository = PrintTemplateRepository(
      db: db,
      salesRepo: SalesBillingRepo(db: db),
      purchaseRepo: purchase,
      girviRepo: GirviBillingRepo(db: db),
    );
    try {
      await purchase.seedDefaults();
      purchase.failNextSave = true;
      await expectLater(
        repository.applyDefaultTemplate(
          templateId: PrintTemplateRegistry.lotusSignature.id,
        ),
        throwsStateError,
      );
      expect(
        await repository.loadSharedDefaultTemplateId(),
        PrintTemplateRegistry.defaultTemplateId,
      );
      for (final type in PrintTemplateDocumentType.values) {
        expect(
          await repository.loadDefaultForDocument(type),
          PrintTemplateRegistry.defaultTemplateId,
        );
      }
    } finally {
      await db.close();
    }
  });

  test('Lotus Standard default reaches every document family', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final repository = PrintTemplateRepository(db: db);
    try {
      await repository.applyDefaultTemplate(
        templateId: PrintTemplateRegistry.lotusStandard.id,
      );
      expect(await repository.loadSharedDefaultTemplateId(),
          PrintTemplateRegistry.lotusStandard.id);
      for (final type in PrintTemplateDocumentType.values) {
        expect(await repository.loadDefaultForDocument(type),
            PrintTemplateRegistry.lotusStandard.id);
      }
    } finally {
      await db.close();
    }
  });

  test('unknown template cannot change billing settings', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final repository = PrintTemplateRepository(
      db: db,
      salesRepo: SalesBillingRepo(db: db),
      purchaseRepo: PurchaseBillingRepo(db: db),
      girviRepo: GirviBillingRepo(db: db),
    );
    try {
      await expectLater(
        repository.applyDefaultTemplate(templateId: 'missing_template'),
        throwsArgumentError,
      );
      expect(
        await repository.loadSharedDefaultTemplateId(),
        PrintTemplateRegistry.defaultTemplateId,
      );
    } finally {
      await db.close();
    }
  });

  test('purchase display save preserves a newly selected global template',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final purchase = PurchaseBillingRepo(db: db);
    final repository = PrintTemplateRepository(db: db);
    try {
      final stale = await purchase.fetchForMetal(BillingMetal.silver);
      await repository.applyDefaultTemplate(
        templateId: PrintTemplateRegistry.lotusSignature.id,
      );
      expect(
        await purchase.saveForMetal(
          stale.copyWith(showRate: false),
          preserveSelectedTemplate: true,
        ),
        isTrue,
      );
      final saved = await purchase.fetchForMetal(BillingMetal.silver);
      expect(saved.showRate, isFalse);
      expect(saved.selectedTemplate, PrintTemplateRegistry.lotusSignature.id);
      expect(
        await repository.loadDefaultForDocument(
          PrintTemplateDocumentType.purchaseVoucher,
          metal: BillingMetal.silver,
        ),
        PrintTemplateRegistry.lotusSignature.id,
      );
    } finally {
      await db.close();
    }
  });
}

class _FailingPurchaseBillingRepo extends PurchaseBillingRepo {
  _FailingPurchaseBillingRepo(AppDatabase db) : super(db: db);

  bool failNextSave = false;

  @override
  Future<bool> saveForMetal(
    PurchaseBillingModel model, {
    bool preserveSelectedTemplate = false,
  }) async {
    if (failNextSave) {
      failNextSave = false;
      return false;
    }
    return super.saveForMetal(
      model,
      preserveSelectedTemplate: preserveSelectedTemplate,
    );
  }
}
