part of 'stock_search_controller.dart';

extension _StockSearchStockQuery on StockSearchController {
  _SearchWhere _buildWhere() {
    final clauses = <String>[];
    final variables = <drift.Variable>[];

    if (_statusFilter != 'All') {
      clauses.add('LOWER(u.status) = ?');
      variables.add(drift.Variable<String>(_statusFilter.toLowerCase()));
    }

    if (_metalFilter != 'All') {
      clauses.add('LOWER(u.metal_type) = ?');
      variables.add(drift.Variable<String>(_metalFilter.toLowerCase()));
    }

    if (_trackingFilter == 'HUID Linked') {
      clauses.add("TRIM(COALESCE(u.huid, '')) <> ''");
    } else if (_trackingFilter == 'Weight Tracked') {
      clauses.add("TRIM(COALESCE(u.huid, '')) = ''");
    }

    final query = _searchText.trim().toLowerCase();
    if (query.isNotEmpty) {
      final pattern = '%$query%';
      clauses.add('''
      (
        LOWER(COALESCE(u.huid, '')) LIKE ? OR
        LOWER(COALESCE(u.unit_code, '')) LIKE ? OR
        LOWER(COALESCE(u.batch_code, '')) LIKE ? OR
        LOWER(COALESCE(s.sku, '')) LIKE ? OR
        LOWER(COALESCE(u.item_name, '')) LIKE ? OR
        LOWER(COALESCE(u.item_type, '')) LIKE ? OR
        LOWER(COALESCE(u.segment, '')) LIKE ? OR
        LOWER(COALESCE(s.sub_category, '')) LIKE ? OR
        LOWER(COALESCE(u.status, '')) LIKE ? OR
        LOWER(COALESCE(u.metal_type, '')) LIKE ? OR
        LOWER(COALESCE(u.company_name, s.company_name, '')) LIKE ? OR
        LOWER(COALESCE(u.supplier_name, '')) LIKE ? OR
        LOWER(COALESCE(pv.party_name, '')) LIKE ? OR
        LOWER(COALESCE(pv.voucher_no, '')) LIKE ? OR
        LOWER(COALESCE(pv.supplier_invoice_no, '')) LIKE ? OR
        LOWER(COALESCE(sale.bill_no, '')) LIKE ? OR
        LOWER(COALESCE(sale.customer_name, '')) LIKE ? OR
        CAST(COALESCE(u.net_weight, 0) AS TEXT) LIKE ?
      )
      ''');
      for (var index = 0; index < 18; index++) {
        variables.add(drift.Variable<String>(pattern));
      }
    }

    return _SearchWhere(
      clauses.isEmpty ? '' : 'WHERE ${clauses.join(' AND ')}',
      variables,
    );
  }

  String _searchPriorityOrder() {
    final query = _searchText.trim().toLowerCase().replaceAll("'", "''");
    if (query.isEmpty) return '';
    return '''
          CASE
            WHEN LOWER(COALESCE(u.huid, '')) = '$query' THEN 0
            WHEN LOWER(COALESCE(u.unit_code, '')) = '$query' THEN 1
            WHEN LOWER(COALESCE(u.batch_code, '')) = '$query' THEN 2
            WHEN LOWER(COALESCE(pv.supplier_invoice_no, '')) = '$query' THEN 3
            WHEN LOWER(COALESCE(sale.bill_no, '')) = '$query' THEN 4
            WHEN LOWER(COALESCE(s.sku, '')) = '$query' THEN 5
            WHEN LOWER(COALESCE(u.item_name, '')) LIKE '$query%' THEN 6
            WHEN LOWER(COALESCE(u.item_type, '')) LIKE '$query%' THEN 7
            ELSE 9
          END,
    ''';
  }

  String _latestSaleJoin() {
    return '''
        LEFT JOIN (
          SELECT *
          FROM (
            SELECT
              bi.linked_stock_unit_id,
              bi.linked_stock_item_id,
              bi.linked_stock_sku,
              bi.huid,
              bi.stock_profit_amount,
              b.bill_no,
              b.customer_name,
              b.bill_date,
              b.final_amount,
              ROW_NUMBER() OVER (
                PARTITION BY
                  COALESCE(
                    CAST(bi.linked_stock_unit_id AS TEXT),
                    CAST(bi.linked_stock_item_id AS TEXT),
                    NULLIF(LOWER(COALESCE(bi.linked_stock_sku, '')), ''),
                    NULLIF(LOWER(COALESCE(bi.huid, '')), '')
                  )
                ORDER BY b.bill_date DESC, b.id DESC
              ) AS sale_rank
            FROM bill_items bi
            INNER JOIN bills b ON b.id = bi.bill_id
            WHERE UPPER(COALESCE(b.status, 'ACTIVE')) <> 'VOID'
          ) ranked_sale
          WHERE sale_rank = 1
        ) sale ON (
          sale.linked_stock_unit_id = u.id OR
          sale.linked_stock_item_id = u.stock_item_id OR
          LOWER(COALESCE(sale.linked_stock_sku, '')) = LOWER(COALESCE(u.unit_code, '')) OR
          (
            TRIM(COALESCE(u.huid, '')) <> '' AND
            LOWER(COALESCE(sale.huid, '')) = LOWER(COALESCE(u.huid, ''))
          )
        )
    ''';
  }

  String _sortOrder() {
    switch (_sortMode) {
      case 'Newest':
        return 'u.created_at DESC, u.id DESC';
      case 'Weight High':
        return 'u.net_weight DESC, u.created_at DESC, u.id DESC';
      case 'Fine High':
        return 'u.actual_fine_weight DESC, u.created_at DESC, u.id DESC';
      case 'Value High':
        return 'u.unit_cost DESC, u.created_at DESC, u.id DESC';
      default:
        return '''
          CASE WHEN LOWER(u.status) = 'available' THEN 0 ELSE 1 END,
          u.created_at DESC,
          u.id DESC
        ''';
    }
  }

  StockSearchResult _mapResult(drift.QueryRow row) {
    return StockSearchResult(
      id: _readInt(row, 'id'),
      stockItemId: _readNullableInt(row, 'stock_item_id'),
      purchaseVoucherId: _readNullableInt(row, 'purchase_voucher_id'),
      batchCode: _readString(row, 'batch_code'),
      unitCode: _readString(row, 'unit_code'),
      pieceNo: _readInt(row, 'piece_no'),
      metalType: _readString(row, 'metal_type'),
      itemType: _readString(row, 'item_type'),
      segment: _readString(row, 'segment'),
      itemName: _readString(row, 'item_name'),
      huid: _readString(row, 'huid'),
      grossWeight: _readDouble(row, 'gross_weight'),
      lessWeight: _readDouble(row, 'less_weight'),
      netWeight: _readDouble(row, 'net_weight'),
      purityPercent: _readDouble(row, 'purity_percent'),
      actualFineWeight: _readDouble(row, 'actual_fine_weight'),
      valuationFineWeight: _readDouble(row, 'valuation_fine_weight'),
      ratePerGram: _readDouble(row, 'rate_per_gram'),
      makingAmount: _readDouble(row, 'making_amount'),
      unitCost: _readDouble(row, 'unit_cost'),
      supplierId: _readNullableInt(row, 'supplier_id'),
      supplierName: _firstNonEmpty([
        _readString(row, 'supplier_name'),
        _readString(row, 'company_name'),
      ]),
      status: _readString(row, 'status').isEmpty
          ? 'Available'
          : _readString(row, 'status'),
      createdAt: _readDate(row, 'created_at'),
      soldAt: _readDate(row, 'sold_at'),
      voucherNo: _readString(row, 'voucher_no'),
      supplierInvoiceNo: _readString(row, 'supplier_invoice_no'),
      taxType: _readString(row, 'tax_type'),
      soldBillNo: _readString(row, 'sold_bill_no'),
      soldCustomerName: _readString(row, 'sold_customer_name'),
      soldBillDate: _readDate(row, 'sold_bill_date'),
      soldBillAmount: _readDouble(row, 'sold_bill_amount'),
      soldProfitAmount: _readDouble(row, 'sold_profit_amount'),
    );
  }

  int _readInt(drift.QueryRow row, String key) {
    return (row.data[key] as num?)?.toInt() ?? 0;
  }

  int? _readNullableInt(drift.QueryRow row, String key) {
    return (row.data[key] as num?)?.toInt();
  }

  double _readDouble(drift.QueryRow row, String key) {
    return (row.data[key] as num?)?.toDouble() ?? 0;
  }

  String _readString(drift.QueryRow row, String key) {
    return (row.data[key] as String?)?.trim() ?? '';
  }

  DateTime? _readDate(drift.QueryRow row, String key) {
    final raw = row.data[key];
    if (raw is DateTime) return raw;
    final value = (raw as num?)?.toInt();
    if (value == null || value <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(value);
  }

  String _firstNonEmpty(List<String> values) {
    for (final value in values) {
      final clean = value.trim();
      if (clean.isNotEmpty) return clean;
    }
    return '';
  }

  Future<void> _ensureSearchSchema() async {
    await _db.ensureStockInventorySchema();
  }
}
