part of 'customer_metal_purchase_ledger_drift_repository.dart';

extension _CustomerMetalPurchaseLedgerDriftLedgerEntries
    on DriftCustomerMetalPurchaseLedgerRepository {
  Future<void> _appendSalesTradeInEntries(
    List<CustomerMetalPurchaseEntry> entries, {
    required DateTime? startDate,
    required DateTime? endDate,
  }) async {
    final query = _db.select(_db.billTradeInItems).join([
      innerJoin(_db.bills, _db.bills.id.equalsExp(_db.billTradeInItems.billId)),
      leftOuterJoin(
        _db.customers,
        _db.customers.id.equalsExp(_db.bills.customerId),
      ),
    ]);

    query.where(_db.bills.status
        .upper()
        .isNotIn(const ['VOID', 'VOIDED', 'CANCELLED', 'CANCELED', 'DRAFT']));
    if (startDate != null && endDate != null) {
      query.where(_db.bills.billDate.isBetweenValues(startDate, endDate));
    }

    final rows = await query.get();
    for (final row in rows) {
      final item = row.readTable(_db.billTradeInItems);
      final bill = row.readTable(_db.bills);
      final customer = row.readTableOrNull(_db.customers);
      final customerName =
          customer?.name ?? bill.customerName ?? 'Walk-in Customer';
      final customerId =
          customer?.id ?? await _findCustomerIdByName(customerName);
      final amount = item.lineAmount;

      entries.add(
        CustomerMetalPurchaseEntry(
          id: item.id,
          customerId: customerId,
          sourceDocumentId: bill.id,
          date: bill.billDate,
          source: _salesSettlementSource(item.settlementType),
          referenceNo: bill.billNo,
          customerName: customerName,
          metalType: item.metalType,
          itemDescription: item.itemDescription,
          grossWeight: item.grossWeight,
          netWeight: item.netWeight,
          purity: item.purity,
          fineWeight: item.fineWeight,
          rate: item.rate,
          amount: amount,
          paidAmount: amount,
          pendingAmount: 0,
          paymentStatus: 'PAID',
          mobile: customer?.mobile,
        ),
      );
    }
  }

  String _salesSettlementSource(String value) {
    final normalized = value.trim().toUpperCase();
    if (normalized ==
        CustomerMetalSettlementType.purchaseFromCustomer.storageValue) {
      return CustomerMetalSettlementType.purchaseFromCustomer.ledgerSource;
    }
    return CustomerMetalSettlementType.exchangeAdjustment.ledgerSource;
  }

  Future<void> _appendDirectPurchaseEntries(
    List<CustomerMetalPurchaseEntry> entries, {
    required DateTime? startDate,
    required DateTime? endDate,
  }) async {
    var sql = '''
      SELECT
        pvi.id,
        pv.id AS voucher_id,
        pv.customer_id,
        pv.created_at,
        pv.voucher_no,
        pv.mobile,
        pv.cash_paid,
        pv.upi_paid,
        pv.bank_paid,
        pv.card_paid,
        pv.total_paid,
        pv.balance_due,
        pv.promise_date,
        pv.payment_status,
        pv.payment_meta,
        pv.seller_photo_path,
        pv.grand_total,
        COALESCE(c.name, pv.party_name, 'Walk-in Customer') AS customer_name,
        pvi.metal_type,
        pvi.item_description,
        pvi.gross_weight,
        pvi.net_weight,
        pvi.purity,
        pvi.fine_weight,
        pvi.rate,
        pvi.line_amount
      FROM purchase_voucher_items pvi
      INNER JOIN purchase_vouchers pv ON pvi.purchase_voucher_id = pv.id
      LEFT JOIN customers c ON pv.customer_id = c.id
      WHERE pv.source_type = 'CUSTOMER'
        AND pv.status <> 'CANCELLED'
    ''';

    final variables = <Variable>[];
    if (startDate != null && endDate != null) {
      sql += ' AND pv.created_at BETWEEN ? AND ?';
      variables.add(Variable.withInt(startDate.millisecondsSinceEpoch));
      variables.add(Variable.withInt(endDate.millisecondsSinceEpoch));
    }

    final rows = await _db.customSelect(sql, variables: variables).get();
    for (final row in rows) {
      final customerName = row.read<String>('customer_name');
      final customerId = row.readNullable<int>('customer_id') ??
          await _findCustomerIdByName(customerName);
      final lineAmount = _readDouble(row, 'line_amount');
      final grandTotal = _readDouble(row, 'grand_total');
      final totalPaid = _readDouble(row, 'total_paid');
      final balanceDue = _readDouble(row, 'balance_due');
      final ratio = grandTotal <= 0 ? 1.0 : lineAmount / grandTotal;
      final allocatedPaid = _roundMoney(totalPaid * ratio).clamp(0, lineAmount);
      final allocatedPending = _roundMoney(
        (balanceDue > 0 ? balanceDue : 0) * ratio,
      );
      final commitmentMs = row.readNullable<int>('promise_date');

      entries.add(
        CustomerMetalPurchaseEntry(
          id: row.read<int>('id'),
          customerId: customerId,
          sourceDocumentId: row.read<int>('voucher_id'),
          date:
              DateTime.fromMillisecondsSinceEpoch(row.read<int>('created_at')),
          source: _directPurchaseSource(
            row.readNullable<String>('payment_meta'),
          ),
          referenceNo: row.read<String>('voucher_no'),
          customerName: customerName,
          metalType: row.read<String>('metal_type'),
          itemDescription: row.read<String>('item_description'),
          grossWeight: row.read<double>('gross_weight'),
          netWeight: row.read<double>('net_weight'),
          purity: row.read<double>('purity'),
          fineWeight: row.read<double>('fine_weight'),
          rate: row.read<double>('rate'),
          amount: lineAmount,
          paidAmount: allocatedPaid.toDouble(),
          pendingAmount: allocatedPending,
          cashPaid: _roundMoney(_readDouble(row, 'cash_paid') * ratio),
          upiPaid: _roundMoney(_readDouble(row, 'upi_paid') * ratio),
          bankPaid: _roundMoney(_readDouble(row, 'bank_paid') * ratio),
          cardPaid: _roundMoney(_readDouble(row, 'card_paid') * ratio),
          paymentStatus: row.readNullable<String>('payment_status') ?? 'PAID',
          mobile: row.readNullable<String>('mobile'),
          commitmentDate: commitmentMs == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(commitmentMs),
          sellerPhotoPath: row.readNullable<String>('seller_photo_path'),
        ),
      );
    }
  }

  String _directPurchaseSource(String? paymentMeta) {
    final normalized = paymentMeta?.trim().toUpperCase() ?? '';
    if (normalized.startsWith('BOOKING_ADVANCE_METAL|')) {
      return 'Booking Advance Metal';
    }
    return 'Direct Purchase';
  }

  double _readDouble(QueryRow row, String column) {
    final value = row.readNullable<double>(column);
    return value ?? 0.0;
  }

  double _roundMoney(double value) {
    return double.parse(value.toStringAsFixed(2));
  }
}
