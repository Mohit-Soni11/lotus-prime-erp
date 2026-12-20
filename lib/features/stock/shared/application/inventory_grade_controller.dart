import 'package:lotus_erp/database/db/app_database.dart';
import '../data/repositories/inventory_grade_repository.dart';
import '../domain/models/stock_item/stock_enums.dart';
import 'stock_lot_sale_reconciliation_service.dart';
import 'inventory_weight_reconciliation_service.dart';

class InventoryGradeController {
  final AppDatabase _db;
  InventoryGradeController({AppDatabase? database})
      : _db = database ?? AppDatabase();
  late final _repository = InventoryGradeRepository(_db);
  late final reconciliation = InventoryWeightReconciliationService(_db);
  late final Future<void> _ready = _prepare();
  Future<void> _prepare() async {
    await _db.ensureStockInventorySchema();
    await StockLotSaleReconciliationService(_db).reconcile();
  }

  Future<List<InventoryGradeSummary>> summaries(StockCategory metal) async {
    await _ready;
    return _repository.summaries(metal);
  }

  Future<InventoryGradeSummary?> gradeForBatch(
      StockCategory metal, String batchCode) async {
    await _ready;
    return (await _repository.summaries(metal, batchCode: batchCode))
        .firstOrNull;
  }

  Future<List<InventoryGradeUnit>> units(StockCategory metal, String gradeLabel,
          {String? sourceBatchCode, bool includeAllInvoiceItems = false}) =>
      _repository.units(metal, gradeLabel,
          sourceBatchCode: sourceBatchCode,
          includeAllInvoiceItems: includeAllInvoiceItems);
}
