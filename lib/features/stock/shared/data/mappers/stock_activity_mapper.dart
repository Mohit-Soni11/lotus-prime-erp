import 'package:drift/drift.dart' show QueryRow;
import '../../domain/models/stock_activity/stock_activity_models.dart';

StockMetalActivitySummary mapStockMetalActivitySummary(QueryRow row) {
  return StockMetalActivitySummary(
    metal: row.read<String>('metal_type'),
    inwardQuantity: row.read<int>('inward_quantity'),
    outwardQuantity: row.read<int>('outward_quantity'),
    restoredQuantity: row.read<int>('restored_quantity'),
    inwardWeight: row.read<double>('inward_weight'),
    outwardWeight: row.read<double>('outward_weight'),
    restoredWeight: row.read<double>('restored_weight'),
  );
}

StockActivityBreakdownSummary mapStockActivityBreakdownSummary(QueryRow row) {
  return StockActivityBreakdownSummary(
    metal: row.read<String>('metal_type'),
    groupLabel: row.read<String>('group_label'),
    groupKind: row.read<String>('group_kind'),
    inwardQuantity: row.read<int>('inward_quantity'),
    outwardQuantity: row.read<int>('outward_quantity'),
    restoredQuantity: row.read<int>('restored_quantity'),
    inwardWeight: row.read<double>('inward_weight'),
    outwardWeight: row.read<double>('outward_weight'),
    restoredWeight: row.read<double>('restored_weight'),
    gradeCount: row.read<int>('grade_count'),
    itemTypeCount: row.read<int>('item_type_count'),
    companyCount: row.read<int>('company_count'),
  );
}

StockActivityRecord mapStockActivityRecord(QueryRow row) {
  return StockActivityRecord(
    id: row.read<int>('id'),
    stockItemId: row.read<int>('stock_item_id'),
    movementType: row.read<String>('movement_type'),
    sourceType: row.read<String>('source_type'),
    sourceId: row.read<String>('source_id'),
    sourceNumber: row.readNullable<String>('source_number') ?? '',
    sku: row.read<String>('sku_snapshot'),
    metalType: row.read<String>('metal_type_snapshot'),
    itemName: row.read<String>('item_name_snapshot'),
    batchCode: row.readNullable<String>('batch_code') ?? '',
    unitCode: row.readNullable<String>('unit_code') ?? '',
    huid: row.readNullable<String>('huid') ?? '',
    supplierName: row.readNullable<String>('supplier_name') ?? '',
    taxType: row.readNullable<String>('tax_type') ?? '',
    unitStatus: row.readNullable<String>('unit_status') ?? '',
    quantityDelta: row.read<int>('quantity_delta'),
    grossWeightDelta: row.read<double>('gross_weight_delta'),
    netWeightDelta: row.read<double>('net_weight_delta'),
    fineWeightDelta: row.read<double>('fine_weight_delta'),
    reason: row.readNullable<String>('reason') ?? '',
    occurredAt: row.read<DateTime>('occurred_at'),
  );
}
