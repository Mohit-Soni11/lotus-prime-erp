import 'package:drift/drift.dart';

import '../../../core/logging/app_logger.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import '../../../models/setting/billing_setup/purchase_billing_model.dart';
import '../../../models/setting/billing_setup/sales_billing_model.dart';

class PurchaseBillingRepo {
  final AppDatabase _db;

  PurchaseBillingRepo({AppDatabase? db}) : _db = db ?? AppDatabase();

  Future<PurchaseBillingModel> fetchForMetal(String metal) async {
    await _db.ensureBillingSetupSchema();
    final rows = await (_db.select(_db.purchaseBillingSettings)
          ..where((table) => table.metal.equals(metal))
          ..limit(1))
        .get();

    if (rows.isEmpty) return PurchaseBillingModel.defaultFor(metal);
    final model = _rowToModel(rows.first);
    final isLegacyMetalTerms = switch (metal) {
      BillingMetal.gold => model.termsAndConditions.trim() ==
          PurchaseBillingModel.legacyGoldTermsAndConditions,
      BillingMetal.silver => model.termsAndConditions.trim() ==
          PurchaseBillingModel.legacySilverTermsAndConditions,
      _ => false,
    };
    if (!isLegacyMetalTerms) return model;

    final updated = model.copyWith(
      termsAndConditions:
          PurchaseBillingModel.goldSilverPurchaseTermsAndConditions,
    );
    await saveForMetal(updated, preserveSelectedTemplate: true);
    return updated;
  }

  Future<bool> saveForMetal(
    PurchaseBillingModel model, {
    bool preserveSelectedTemplate = false,
  }) async {
    try {
      await _db.ensureBillingSetupSchema();
      final companion = _toCompanion(
        model,
        preserveSelectedTemplate: preserveSelectedTemplate,
      );
      final existingRows = await (_db.select(_db.purchaseBillingSettings)
            ..where((table) => table.metal.equals(model.metal)))
          .get();

      if (existingRows.isEmpty) {
        await _db.into(_db.purchaseBillingSettings).insert(companion);
      } else {
        await (_db.update(_db.purchaseBillingSettings)
              ..where((table) => table.metal.equals(model.metal)))
            .write(companion);
      }
      return true;
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to save purchase billing settings for ${model.metal}.',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<void> seedDefaults() async {
    await _db.ensureBillingSetupSchema();
    for (final metal in BillingMetal.all) {
      final existing = await (_db.select(_db.purchaseBillingSettings)
            ..where((table) => table.metal.equals(metal)))
          .getSingleOrNull();
      if (existing == null) {
        await saveForMetal(PurchaseBillingModel.defaultFor(metal));
      }
    }
  }

  PurchaseBillingSettingsCompanion _toCompanion(
    PurchaseBillingModel model, {
    bool preserveSelectedTemplate = false,
  }) {
    return PurchaseBillingSettingsCompanion(
      metal: Value(model.metal),
      updatedAt: Value(DateTime.now()),
      showGrossWeight: Value(model.showGrossWeight),
      showLessWeight: Value(model.showLessWeight),
      showNetWeight: Value(model.showNetWeight),
      showPurity: Value(model.showPurity),
      showRate: Value(model.showRate),
      showFineWeight: Value(model.showFineWeight),
      showTotalValue: Value(model.showTotalValue),
      showStoneDetails: Value(model.showStoneDetails),
      showStoneValue: Value(model.showStoneValue),
      showHuid: Value(model.showHuid),
      showSupplierDetails: Value(model.showSupplierDetails),
      showPanNumber: Value(model.showPanNumber),
      showDiamondCarats: Value(model.showDiamondCarats),
      showDiamondClarity: Value(model.showDiamondClarity),
      showCertificationNo: Value(model.showCertificationNo),
      showGstBreakup: Value(model.showGstBreakup),
      showHsnCode: Value(model.showHsnCode),
      returnWindowDays: Value(model.returnWindowDays),
      returnMode: Value(model.returnMode),
      purityDeductPercent: Value(model.purityDeductPercent),
      lateReclaimPenaltyAmount: Value(model.lateReclaimPenaltyAmount),
      highValueReclaimThreshold: Value(model.highValueReclaimThreshold),
      highValueReclaimPenaltyPercent:
          Value(model.highValueReclaimPenaltyPercent),
      termsAndConditions: Value(model.termsAndConditions),
      sellerDeclarationText: Value(model.sellerDeclarationText),
      returnPolicyText: Value(model.returnPolicyText),
      buybackPolicyText: Value(model.buybackPolicyText),
      footerMessage: Value(model.footerMessage),
      selectedTemplate: preserveSelectedTemplate
          ? const Value.absent()
          : Value(model.selectedTemplate),
      printTermsAndConditions: Value(model.printTermsAndConditions),
      printSellerDeclaration: Value(model.printSellerDeclaration),
      printReturnPolicy: Value(model.printReturnPolicy),
      printBuybackPolicy: Value(model.printBuybackPolicy),
      printFooterMessage: Value(model.printFooterMessage),
    );
  }

  PurchaseBillingModel _rowToModel(PurchaseBillingSetting row) {
    return PurchaseBillingModel(
      metal: row.metal,
      showGrossWeight: row.showGrossWeight,
      showLessWeight: row.showLessWeight,
      showNetWeight: row.showNetWeight,
      showPurity: row.showPurity,
      showRate: row.showRate,
      showFineWeight: row.showFineWeight,
      showTotalValue: row.showTotalValue,
      showStoneDetails: row.showStoneDetails,
      showStoneValue: row.showStoneValue,
      showHuid: row.showHuid,
      showSupplierDetails: row.showSupplierDetails,
      showPanNumber: row.showPanNumber,
      showDiamondCarats: row.showDiamondCarats,
      showDiamondClarity: row.showDiamondClarity,
      showCertificationNo: row.showCertificationNo,
      showGstBreakup: row.showGstBreakup,
      showHsnCode: row.showHsnCode,
      returnWindowDays: row.returnWindowDays,
      returnMode: row.returnMode,
      purityDeductPercent: row.purityDeductPercent,
      lateReclaimPenaltyAmount: row.lateReclaimPenaltyAmount,
      highValueReclaimThreshold: row.highValueReclaimThreshold,
      highValueReclaimPenaltyPercent: row.highValueReclaimPenaltyPercent,
      termsAndConditions: row.termsAndConditions,
      sellerDeclarationText: row.sellerDeclarationText,
      returnPolicyText: row.returnPolicyText,
      buybackPolicyText: row.buybackPolicyText,
      footerMessage: row.footerMessage,
      selectedTemplate: row.selectedTemplate,
      printTermsAndConditions: row.printTermsAndConditions,
      printSellerDeclaration: row.printSellerDeclaration,
      printReturnPolicy: row.printReturnPolicy,
      printBuybackPolicy: row.printBuybackPolicy,
      printFooterMessage: row.printFooterMessage,
    );
  }
}
