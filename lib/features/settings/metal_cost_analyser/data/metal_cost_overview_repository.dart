import 'package:lotus_erp/database/db/app_database.dart';
import 'package:drift/drift.dart' show QueryRow;

class MetalCostOverviewRepository {
  final AppDatabase db;
  MetalCostOverviewRepository({AppDatabase? database})
      : db = database ?? AppDatabase();
  Future<MetalCostAnalyserData> load() async {
    final available = await db.customSelect('''
      SELECT
        COUNT(*) AS units,
        COALESCE(SUM(unit_cost), 0) AS cost,
        COALESCE(SUM(actual_fine_weight), 0) AS actual_fine,
        COALESCE(SUM(valuation_fine_weight), 0) AS valuation_fine
      FROM stock_item_units
      WHERE status = 'Available'
    ''').getSingle();

    final sold = await db.customSelect('''
      SELECT
        COUNT(*) AS units,
        COALESCE(SUM(stock_unit_cost), 0) AS cost,
        COALESCE(SUM(item_total), 0) AS sales,
        COALESCE(SUM(stock_profit_amount), 0) AS profit
      FROM bill_items
      WHERE stock_unit_cost > 0
    ''').getSingle();

    final recentSoldRows = await db.customSelect('''
      SELECT
        b.bill_no AS bill_no,
        b.bill_date AS bill_date,
        i.item_name AS item_name,
        i.huid AS huid,
        i.linked_stock_sku AS unit_code,
        i.stock_unit_cost AS cost,
        i.item_total AS sale,
        i.stock_profit_amount AS profit
      FROM bill_items i
      INNER JOIN bills b ON b.id = i.bill_id
      WHERE i.stock_unit_cost > 0
      ORDER BY b.bill_date DESC, i.id DESC
      LIMIT 80
    ''').get();

    final availableRows = await db.customSelect('''
      SELECT
        batch_code,
        item_name,
        huid,
        unit_code,
        net_weight,
        actual_fine_weight,
        valuation_fine_weight,
        unit_cost
      FROM stock_item_units
      WHERE status = 'Available'
      ORDER BY created_at DESC, id DESC
      LIMIT 80
    ''').get();

    return MetalCostAnalyserData(
      availableUnits: available.read<int>('units'),
      availableCost: available.read<double>('cost'),
      availableActualFine: available.read<double>('actual_fine'),
      availableValuationFine: available.read<double>('valuation_fine'),
      soldUnits: sold.read<int>('units'),
      soldCost: sold.read<double>('cost'),
      soldValue: sold.read<double>('sales'),
      soldProfit: sold.read<double>('profit'),
      recentSold: recentSoldRows.map(SoldCostRow.fromRow).toList(),
      availableStock: availableRows.map(AvailableCostRow.fromRow).toList(),
    );
  }
}

class MetalCostAnalyserData {
  final int availableUnits;
  final double availableCost;
  final double availableActualFine;
  final double availableValuationFine;
  final int soldUnits;
  final double soldCost;
  final double soldValue;
  final double soldProfit;
  final List<SoldCostRow> recentSold;
  final List<AvailableCostRow> availableStock;

  const MetalCostAnalyserData({
    required this.availableUnits,
    required this.availableCost,
    required this.availableActualFine,
    required this.availableValuationFine,
    required this.soldUnits,
    required this.soldCost,
    required this.soldValue,
    required this.soldProfit,
    required this.recentSold,
    required this.availableStock,
  });
}

class AvailableCostRow {
  final String batchCode;
  final String itemName;
  final String huid;
  final String unitCode;
  final double netWeight;
  final double actualFine;
  final double valuationFine;
  final double cost;

  const AvailableCostRow({
    required this.batchCode,
    required this.itemName,
    required this.huid,
    required this.unitCode,
    required this.netWeight,
    required this.actualFine,
    required this.valuationFine,
    required this.cost,
  });

  factory AvailableCostRow.fromRow(QueryRow row) {
    return AvailableCostRow(
      batchCode: row.readNullable<String>('batch_code') ?? '',
      itemName: row.read<String>('item_name'),
      huid: row.readNullable<String>('huid') ?? '',
      unitCode: row.read<String>('unit_code'),
      netWeight: row.read<double>('net_weight'),
      actualFine: row.read<double>('actual_fine_weight'),
      valuationFine: row.read<double>('valuation_fine_weight'),
      cost: row.read<double>('unit_cost'),
    );
  }
}

class SoldCostRow {
  final String billNo;
  final String itemName;
  final String huid;
  final String unitCode;
  final double cost;
  final double sale;
  final double profit;

  const SoldCostRow({
    required this.billNo,
    required this.itemName,
    required this.huid,
    required this.unitCode,
    required this.cost,
    required this.sale,
    required this.profit,
  });

  factory SoldCostRow.fromRow(QueryRow row) {
    return SoldCostRow(
      billNo: row.read<String>('bill_no'),
      itemName: row.read<String>('item_name'),
      huid: row.readNullable<String>('huid') ?? '',
      unitCode: row.readNullable<String>('unit_code') ?? '',
      cost: row.read<double>('cost'),
      sale: row.read<double>('sale'),
      profit: row.read<double>('profit'),
    );
  }
}
