part of 'metal_valuation_repository.dart';

int _readInt(QueryRow row, String key) {
  final value = row.data[key];
  if (value is num) return value.toInt();
  return int.tryParse('$value') ?? 0;
}

int? _readNullableInt(QueryRow row, String key) {
  final value = row.data[key];
  if (value == null) return null;
  if (value is num) return value.toInt();
  return int.tryParse('$value');
}

double _readDouble(QueryRow row, String key) {
  final value = row.data[key];
  if (value is num) return value.toDouble();
  return double.tryParse('$value') ?? 0;
}

String _readString(QueryRow row, String key) {
  return (row.data[key] ?? '').toString().trim();
}

DateTime? _readDateTime(QueryRow row, String key) {
  final value = row.data[key];
  if (value is DateTime) return value;
  if (value is int) {
    if (value > 100000000000000) {
      return DateTime.fromMicrosecondsSinceEpoch(value);
    }
    if (value < 10000000000) {
      return DateTime.fromMillisecondsSinceEpoch(value * 1000);
    }
    return DateTime.fromMillisecondsSinceEpoch(value);
  }
  if (value is String && value.trim().isNotEmpty) {
    return DateTime.tryParse(value);
  }
  return null;
}

extension _MetalValuationStockRows on MetalValuationRepository {
  Future<List<AvailableValuationRow>> _readAvailableRows(
    MetalValuationFilter filter,
  ) async {
    final rows = await _db.customSelect(
      '''
          SELECT
            upper(trim(u.metal_type)) AS metal_type,
            COALESCE(NULLIF(trim(u.batch_code), ''), 'Not recorded') AS batch_code,
            COALESCE(NULLIF(u.item_type, ''), 'Not recorded') AS item_type,
            u.item_name AS item_name,
            COALESCE(NULLIF(u.company_name, ''), 'Unbranded') AS company_name,
            COALESCE(NULLIF(u.huid, ''), '') AS huid,
            u.unit_code AS unit_code,
            ${valuationAvailableDisplayQuantityExpression(unitAlias: 'u', stockAlias: 's')} AS balance_quantity,
            u.net_weight AS balance_weight,
            u.unit_cost AS balance_cost,
            CASE
              WHEN (
                pvi.id IS NOT NULL
                AND (
                  (
                    LOWER(COALESCE(u.unit_code, '')) LIKE '%lot%'
                    AND TRIM(COALESCE(u.huid, '')) = ''
                  )
                  OR LOWER(COALESCE(NULLIF(TRIM(s.quantity_mode), ''), '')) IN ('packet', 'pack', 'lot', 'bulk')
                )
              )
                THEN COALESCE(NULLIF(pvi.quantity, 0), 1)
              ELSE 1
            END AS quantity,
            COALESCE(NULLIF(s.quantity_mode, ''), 'PCS') AS quantity_mode,
            CAST(
              CASE
                WHEN (
                  pvi.id IS NOT NULL
                  AND (
                    (
                      LOWER(COALESCE(u.unit_code, '')) LIKE '%lot%'
                      AND TRIM(COALESCE(u.huid, '')) = ''
                    )
                    OR LOWER(COALESCE(NULLIF(TRIM(s.quantity_mode), ''), '')) IN ('packet', 'pack', 'lot', 'bulk')
                  )
                )
                  THEN COALESCE(NULLIF(pvi.gross_weight, 0.0), u.gross_weight)
                ELSE u.gross_weight
              END AS REAL
            ) AS gross_weight,
            CAST(
              CASE
                WHEN (
                  pvi.id IS NOT NULL
                  AND (
                    (
                      LOWER(COALESCE(u.unit_code, '')) LIKE '%lot%'
                      AND TRIM(COALESCE(u.huid, '')) = ''
                    )
                    OR LOWER(COALESCE(NULLIF(TRIM(s.quantity_mode), ''), '')) IN ('packet', 'pack', 'lot', 'bulk')
                  )
                )
                  THEN COALESCE(NULLIF(pvi.net_weight, 0.0), u.net_weight)
                ELSE u.net_weight
              END AS REAL
            ) AS net_weight,
            CAST(
              CASE
                WHEN (
                  pvi.id IS NOT NULL
                  AND (
                    (
                      LOWER(COALESCE(u.unit_code, '')) LIKE '%lot%'
                      AND TRIM(COALESCE(u.huid, '')) = ''
                    )
                    OR LOWER(COALESCE(NULLIF(TRIM(s.quantity_mode), ''), '')) IN ('packet', 'pack', 'lot', 'bulk')
                  )
                )
                  THEN COALESCE(NULLIF(pvi.fine_weight, 0.0), u.actual_fine_weight)
                ELSE u.actual_fine_weight
              END AS REAL
            ) AS actual_fine_weight,
            CAST(
              CASE
                WHEN (
                  pvi.id IS NOT NULL
                  AND (
                    (
                      LOWER(COALESCE(u.unit_code, '')) LIKE '%lot%'
                      AND TRIM(COALESCE(u.huid, '')) = ''
                    )
                    OR LOWER(COALESCE(NULLIF(TRIM(s.quantity_mode), ''), '')) IN ('packet', 'pack', 'lot', 'bulk')
                  )
                )
                  THEN COALESCE(NULLIF(pvi.purity, 0.0), u.purity_percent, 0.0)
                ELSE COALESCE(NULLIF(u.purity_percent, 0.0), NULLIF(pvi.purity, 0.0), 0.0)
              END AS REAL
            ) AS purity_percent,
            CAST(
              CASE
                WHEN (
                  pvi.id IS NOT NULL
                  AND (
                    (
                      LOWER(COALESCE(u.unit_code, '')) LIKE '%lot%'
                      AND TRIM(COALESCE(u.huid, '')) = ''
                    )
                    OR LOWER(COALESCE(NULLIF(TRIM(s.quantity_mode), ''), '')) IN ('packet', 'pack', 'lot', 'bulk')
                  )
                )
                  THEN COALESCE(pvi.wastage_percent, u.wastage_percent, 0.0)
                ELSE COALESCE(u.wastage_percent, 0.0)
              END AS REAL
            ) AS wastage_percent,
            CAST(
              CASE
                WHEN (
                  (
                    pvi.id IS NOT NULL
                    AND (
                      (
                        LOWER(COALESCE(u.unit_code, '')) LIKE '%lot%'
                        AND TRIM(COALESCE(u.huid, '')) = ''
                      )
                      OR LOWER(COALESCE(NULLIF(TRIM(s.quantity_mode), ''), '')) IN ('packet', 'pack', 'lot', 'bulk')
                    )
                  )
                )
                  THEN COALESCE(NULLIF(pvi.valuation_fine_weight, 0.0), u.valuation_fine_weight, 0.0)
                ELSE COALESCE(NULLIF(u.valuation_fine_weight, 0.0), pvi.valuation_fine_weight, 0.0)
              END AS REAL
            ) AS valuation_fine_weight,
            CAST(
              CASE
                WHEN (
                  pvi.id IS NOT NULL
                  AND (
                    (
                      LOWER(COALESCE(u.unit_code, '')) LIKE '%lot%'
                      AND TRIM(COALESCE(u.huid, '')) = ''
                    )
                    OR LOWER(COALESCE(NULLIF(TRIM(s.quantity_mode), ''), '')) IN ('packet', 'pack', 'lot', 'bulk')
                  )
                )
                  THEN COALESCE(NULLIF(pvi.rate, 0.0), u.rate_per_gram, 0.0)
                ELSE COALESCE(NULLIF(u.rate_per_gram, 0.0), pvi.rate, 0.0)
              END AS REAL
            ) AS rate_per_gram,
            COALESCE(NULLIF(s.making_charge_type, ''), 'Amount') AS making_charge_type,
            CAST(
              CASE
                WHEN (
                  pvi.id IS NOT NULL
                  AND (
                    (
                      LOWER(COALESCE(u.unit_code, '')) LIKE '%lot%'
                      AND TRIM(COALESCE(u.huid, '')) = ''
                    )
                    OR LOWER(COALESCE(NULLIF(TRIM(s.quantity_mode), ''), '')) IN ('packet', 'pack', 'lot', 'bulk')
                  )
                )
                  THEN MAX(
                    COALESCE(pvi.line_amount, 0.0) -
                    (
                      COALESCE(NULLIF(pvi.valuation_fine_weight, 0.0), pvi.fine_weight + pvi.wastage_fine_weight, 0.0) *
                      COALESCE(NULLIF(pvi.rate, 0.0), u.rate_per_gram, 0.0)
                    ),
                    0.0
                  )
                ELSE COALESCE(u.making_amount, 0.0)
              END AS REAL
            ) AS making_amount,
            CAST(
              CASE
                WHEN (
                  pvi.id IS NOT NULL
                  AND (
                    (
                      LOWER(COALESCE(u.unit_code, '')) LIKE '%lot%'
                      AND TRIM(COALESCE(u.huid, '')) = ''
                    )
                    OR LOWER(COALESCE(NULLIF(TRIM(s.quantity_mode), ''), '')) IN ('packet', 'pack', 'lot', 'bulk')
                  )
                )
                  THEN COALESCE(NULLIF(pvi.line_amount, 0.0), u.unit_cost, 0.0)
                ELSE COALESCE(NULLIF(u.unit_cost, 0.0), pvi.line_amount, 0.0)
              END AS REAL
            ) AS unit_cost
          FROM stock_item_units u
          LEFT JOIN purchase_voucher_items pvi
            ON pvi.id = u.purchase_voucher_item_id
          LEFT JOIN stock_items s
            ON s.id = u.stock_item_id
          WHERE u.status = 'Available' ${_metalWhereClause(filter, alias: 'u')}
          ${_batchWhere('u.batch_code')}
          ORDER BY u.created_at DESC, u.id DESC
          ''',
      variables: _detailVariables(filter),
    ).get();

    return rows
        .map(
          (row) => AvailableValuationRow(
            metalType: _readString(row, 'metal_type'),
            batchCode: _readString(row, 'batch_code'),
            itemType: _readString(row, 'item_type'),
            itemName: _readString(row, 'item_name'),
            companyName: _readString(row, 'company_name'),
            huid: _readString(row, 'huid'),
            unitCode: _readString(row, 'unit_code'),
            quantity: _readInt(row, 'quantity'),
            balanceQuantity: _readInt(row, 'balance_quantity'),
            balanceWeight: _readDouble(row, 'balance_weight'),
            balanceCost: _readDouble(row, 'balance_cost'),
            quantityMode: _readString(row, 'quantity_mode'),
            grossWeight: _readDouble(row, 'gross_weight'),
            netWeight: _readDouble(row, 'net_weight'),
            actualFine: _readDouble(row, 'actual_fine_weight'),
            purityPercentValue: _readDouble(row, 'purity_percent'),
            wastagePercent: _readDouble(row, 'wastage_percent'),
            valuationFine: _readDouble(row, 'valuation_fine_weight'),
            ratePerGram: _readDouble(row, 'rate_per_gram'),
            makingAmount: _readDouble(row, 'making_amount'),
            makingChargeType: _readString(row, 'making_charge_type'),
            unitCost: _readDouble(row, 'unit_cost'),
          ),
        )
        .toList();
  }

  Future<List<SoldValuationRow>> _readSoldRows(
    MetalValuationFilter filter,
  ) async {
    final costBasis = soldCostBasisExpression();
    final rows = await _db.customSelect(
      '''
          SELECT
            b.id AS bill_id,
            b.customer_id AS customer_id,
            b.bill_no AS bill_no,
            COALESCE(NULLIF(TRIM(b.customer_name), ''), NULLIF(TRIM(c.name), ''), 'Walk-in Customer') AS customer_name,
            b.bill_date AS bill_date,
            COALESCE(NULLIF(trim(u.batch_code), ''), 'Not recorded') AS batch_code,
            upper(trim(i.metal_type)) AS metal_type,
            i.item_name AS item_name,
            COALESCE(NULLIF(i.huid, ''), NULLIF(u.huid, ''), '') AS huid,
            COALESCE(NULLIF(u.unit_code, ''), NULLIF(i.linked_stock_sku, ''), '') AS unit_code,
            i.quantity AS quantity,
            COALESCE(NULLIF(si.quantity_mode, ''), 'PIECES') AS quantity_mode,
            i.net_weight AS net_weight,
            $costBasis AS cost,
            i.net_sale AS sale,
            i.net_sale - $costBasis AS profit
          FROM $valuationSaleLines i
          INNER JOIN bills b ON b.id = i.bill_id
          LEFT JOIN customers c ON c.id = b.customer_id
          LEFT JOIN stock_item_units u ON u.id = i.resolved_unit_id
          LEFT JOIN stock_items si ON si.id = u.stock_item_id
          LEFT JOIN purchase_voucher_items pvi ON pvi.id = u.purchase_voucher_item_id
          WHERE $costBasis > 0
            ${_metalWhereClause(filter, alias: 'i')}
          ${_batchWhere('u.batch_code')}
          ORDER BY b.bill_date DESC, i.id DESC
          ''',
      variables: _detailVariables(filter),
    ).get();

    return rows
        .map(
          (row) => SoldValuationRow(
            billId: _readInt(row, 'bill_id'),
            customerId: _readNullableInt(row, 'customer_id'),
            billNo: _readString(row, 'bill_no'),
            customerName: _readString(row, 'customer_name'),
            billDate: _readDateTime(row, 'bill_date'),
            batchCode: _readString(row, 'batch_code'),
            metalType: _readString(row, 'metal_type'),
            itemName: _readString(row, 'item_name'),
            huid: _readString(row, 'huid'),
            unitCode: _readString(row, 'unit_code'),
            quantity: _readInt(row, 'quantity'),
            quantityMode: _readString(row, 'quantity_mode'),
            netWeight: _readDouble(row, 'net_weight'),
            saleValue: _readDouble(row, 'sale'),
            costBasis: _readDouble(row, 'cost'),
            profit: _readDouble(row, 'profit'),
          ),
        )
        .toList();
  }

  String _batchWhere(String column) => batchCode == null
      ? ''
      : "AND COALESCE(NULLIF(trim($column), ''), 'Not recorded') = ?";

  List<Variable<String>> _detailVariables(MetalValuationFilter filter) => [
        ..._metalVariables(filter),
        if (batchCode != null) Variable.withString(batchCode!),
      ];

  String _metalWhereClause(MetalValuationFilter filter, {String? alias}) {
    if (filter.isAll) return '';
    final prefix = alias == null ? '' : '$alias.';
    return 'AND upper(trim(${prefix}metal_type)) = ?';
  }

  List<Variable<String>> _metalVariables(MetalValuationFilter filter) {
    if (filter.isAll) return const [];
    return [Variable<String>(filter.databaseValue)];
  }
}
