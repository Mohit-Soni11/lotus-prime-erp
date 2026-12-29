import 'dart:convert';
import '../domain/entities/metal_dispatch.dart';
import 'package:drift/drift.dart';

import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/domain/entities/customer_metal_purchase_entry.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/domain/entities/customer_metal_purchase_voucher_detail.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/domain/repositories/customer_metal_purchase_ledger_repository.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../domain/entities/melting_batch.dart';
import 'customer_metal_stock_disposition.dart';
part 'melting_workflow.dart';
part 'metal_dispatch_store.dart';
part 'customer_metal_purchase_ledger_drift_ledger_entries.dart';
part 'customer_metal_purchase_ledger_drift_processing.dart';
part 'customer_metal_recovery.dart';

class DriftCustomerMetalPurchaseLedgerRepository
    with _MeltingWorkflow, _DispatchArchive
    implements CustomerMetalPurchaseLedgerRepository {
  factory DriftCustomerMetalPurchaseLedgerRepository.standard() =>
      DriftCustomerMetalPurchaseLedgerRepository(AppDatabase());

  @override
  final AppDatabase _db;
  @override
  Future<void> _prepareMelting() async {
    await _ensureMeltingTables();
    await _ensureReceipts();
  }

  DriftCustomerMetalPurchaseLedgerRepository(this._db);

  @override
  Future<List<CustomerMetalPurchaseEntry>> fetchLedger({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    await _ensureReturnTable();
    await _ensureMeltingTables();
    await _ensurePurchaseVoucherReportColumns();
    await _db.ensureSalesCustomerMetalSettlementSchema();
    final entries = <CustomerMetalPurchaseEntry>[];
    final normalizedStart = startDate == null ? null : _startOfDay(startDate);
    final normalizedEnd = endDate == null ? null : _endOfDay(endDate);

    await _appendSalesTradeInEntries(
      entries,
      startDate: normalizedStart,
      endDate: normalizedEnd,
    );
    await _appendDirectPurchaseEntries(
      entries,
      startDate: normalizedStart,
      endDate: normalizedEnd,
    );

    entries.sort((a, b) => b.date.compareTo(a.date));
    final returnedApplied = await _applyReturnStatus(entries);
    return _applyMeltingStatus(returnedApplied);
  }

  @override
  Future<CustomerMetalPurchaseVoucherDetail?> fetchVoucherDetail(
    int voucherId,
  ) async {
    await _ensurePurchaseVoucherReportColumns();

    final voucherRow = await _db.customSelect(
      '''
      SELECT
        id,
        voucher_no,
        sequence_no,
        customer_id,
        party_name,
        mobile,
        city,
        pan_number,
        created_at,
        tax_type,
        gross_amount,
        discount_amount,
        taxable_amount,
        gst_amount,
        grand_total,
        cash_paid,
        upi_paid,
        bank_paid,
        card_paid,
        total_paid,
        balance_due,
        payment_status,
        promise_date,
        seller_photo_path
      FROM purchase_vouchers
      WHERE id = ?
        AND source_type = 'CUSTOMER'
        AND status <> 'CANCELLED'
      LIMIT 1
      ''',
      variables: [Variable.withInt(voucherId)],
    ).getSingleOrNull();

    if (voucherRow == null) {
      return null;
    }

    final lineRows = await _db.customSelect(
      '''
      SELECT
        id,
        line_no,
        metal_type,
        item_description,
        gross_weight,
        less_weight,
        net_weight,
        purity,
        fine_weight,
        rate,
        quantity,
        line_amount
      FROM purchase_voucher_items
      WHERE purchase_voucher_id = ?
      ORDER BY line_no ASC, id ASC
      ''',
      variables: [Variable.withInt(voucherId)],
    ).get();

    final promiseDateMs = voucherRow.readNullable<int>('promise_date');

    return CustomerMetalPurchaseVoucherDetail(
      id: voucherRow.read<int>('id'),
      voucherNo: voucherRow.read<String>('voucher_no'),
      sequenceNo: voucherRow.read<int>('sequence_no'),
      customerId: voucherRow.readNullable<int>('customer_id'),
      partyName: voucherRow.read<String>('party_name'),
      mobile: voucherRow.readNullable<String>('mobile'),
      city: voucherRow.readNullable<String>('city'),
      panNumber: voucherRow.readNullable<String>('pan_number'),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        voucherRow.read<int>('created_at'),
      ),
      taxType: voucherRow.read<String>('tax_type'),
      grossAmount: _readDouble(voucherRow, 'gross_amount'),
      discountAmount: _readDouble(voucherRow, 'discount_amount'),
      taxableAmount: _readDouble(voucherRow, 'taxable_amount'),
      gstAmount: _readDouble(voucherRow, 'gst_amount'),
      grandTotal: _readDouble(voucherRow, 'grand_total'),
      cashPaid: _readDouble(voucherRow, 'cash_paid'),
      upiPaid: _readDouble(voucherRow, 'upi_paid'),
      bankPaid: _readDouble(voucherRow, 'bank_paid'),
      cardPaid: _readDouble(voucherRow, 'card_paid'),
      totalPaid: _readDouble(voucherRow, 'total_paid'),
      balanceDue: _readDouble(voucherRow, 'balance_due'),
      paymentStatus: voucherRow.readNullable<String>('payment_status') ?? '',
      promiseDate: promiseDateMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(promiseDateMs),
      sellerPhotoPath: voucherRow.readNullable<String>('seller_photo_path'),
      lines: [
        for (final row in lineRows)
          CustomerMetalPurchaseVoucherLine(
            id: row.read<int>('id'),
            lineNo: row.read<int>('line_no'),
            metalType: row.read<String>('metal_type'),
            itemDescription:
                row.readNullable<String>('item_description') ?? 'Old Metal',
            grossWeight: _readDouble(row, 'gross_weight'),
            lessWeight: _readDouble(row, 'less_weight'),
            netWeight: _readDouble(row, 'net_weight'),
            purity: _readDouble(row, 'purity'),
            fineWeight: _readDouble(row, 'fine_weight'),
            rate: _readDouble(row, 'rate'),
            quantity: row.read<int>('quantity'),
            lineAmount: _readDouble(row, 'line_amount'),
          ),
      ],
    );
  }

  Future<void> _requireAvailable(List<CustomerMetalPurchaseEntry> selected,
      {String? metal}) async {
    final keys = <String>{};
    final current = {
      for (final entry in await fetchLedger())
        _entryKey(entry.source, entry.id): entry
    };
    for (final entry in selected) {
      final key = _entryKey(entry.source, entry.id);
      final row = current[key];
      if (!keys.add(key) ||
          row == null ||
          !entry.isAvailable ||
          !row.isAvailable ||
          row.sourceDocumentId != entry.sourceDocumentId ||
          row.referenceNo != entry.referenceNo ||
          row.metalType != entry.metalType ||
          row.grossWeight != entry.grossWeight ||
          row.date != entry.date ||
          row.netWeight != entry.netWeight ||
          row.purity != entry.purity ||
          row.pendingAmount != entry.pendingAmount ||
          row.paidAmount != entry.paidAmount ||
          row.itemDescription != entry.itemDescription ||
          row.customerId != entry.customerId ||
          row.fineWeight != entry.fineWeight ||
          row.amount != entry.amount ||
          (metal != null &&
              row.metalType.toUpperCase() != metal.trim().toUpperCase())) {
        throw StateError(
            'Customer metal changed or already processed. Refresh and select available items of one metal.');
      }
    }
  }

  @override
  Future<void> markReturned(CustomerMetalPurchaseEntry entry) async {
    throw StateError(
        'Old metal is final. Use the Return Desk for an exception after full recovery.');
  }

  Future<void> _recordReturned(CustomerMetalPurchaseEntry entry) async {
    await _ensureReturnTable();
    final now = DateTime.now().millisecondsSinceEpoch;

    await _db.transaction(() async {
      await _requireAvailable([entry]);
      await _db.customStatement(
        '''
      INSERT INTO customer_metal_purchase_returns (
        source,
        source_entry_id,
        reference_no,
        metal_type,
        customer_name,
        gross_weight,
        fine_weight,
        amount,
        reason,
        returned_at,
        created_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
        [
          entry.source,
          entry.id,
          entry.referenceNo,
          entry.metalType,
          entry.customerName,
          entry.grossWeight,
          entry.fineWeight,
          entry.amount,
          'Customer item returned',
          now,
          now,
        ],
      );
      await CustomerMetalStockDisposition(_db).markReturned(entry);
    });
  }

  @override
  Future<String> createMeltingBatch({
    required String metalType,
    required List<CustomerMetalPurchaseEntry> entries,
  }) async {
    await _prepareMelting();
    final metal = metalType.trim().toUpperCase();
    if (!const ['GOLD', 'SILVER', 'PLATINUM'].contains(metal)) {
      throw StateError(
          'Only gold, silver and platinum can be sent for melting.');
    }
    final availableEntries = List<CustomerMetalPurchaseEntry>.of(entries);
    if (availableEntries.isEmpty) {
      throw ArgumentError('Select at least one available item.');
    }

    final now = DateTime.now();
    final nowMs = now.millisecondsSinceEpoch;
    late final String batchNo;
    int mg(double g) => (g * 1000).round();
    if (availableEntries.any((e) =>
        !e.netWeight.isFinite ||
        e.netWeight <= 0 ||
        mg(e.netWeight) <= 0 ||
        mg(e.netWeight) > mg(e.grossWeight) ||
        e.fineWeight < 0 ||
        mg(e.fineWeight) > mg(e.netWeight))) {
      throw StateError(
          'Check the net and fine weights before sending this batch.');
    }
    final inputMg =
        availableEntries.fold<int>(0, (sum, e) => sum + mg(e.netWeight));
    final expectedFineMg =
        availableEntries.any((e) => e.fineWeight <= 0 || e.purity <= 0)
            ? null
            : availableEntries.fold<int>(0, (sum, e) => sum + mg(e.fineWeight));
    final grossWeight = availableEntries.fold<double>(
      0,
      (sum, entry) => sum + entry.grossWeight,
    );
    final fineWeight = availableEntries.fold<double>(
      0,
      (sum, entry) => sum + entry.fineWeight,
    );
    final amount = availableEntries.fold<double>(
      0,
      (sum, entry) => sum + entry.amount,
    );

    await _db.transaction(() async {
      await _requireAvailable(availableEntries, metal: metal);
      batchNo = await _buildMeltingBatchNo(now);
      await _db.customStatement(
        '''
        INSERT INTO customer_metal_melting_batches (
          batch_no,
          metal_type,
          item_count,
          gross_weight,
          fine_weight,
          amount,
          status,
          created_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        [
          batchNo,
          metal,
          availableEntries.length,
          grossWeight,
          fineWeight,
          amount,
          MeltingStage.sent.code,
          nowMs,
        ],
      );

      final batchRow = await _db
          .customSelect('SELECT last_insert_rowid() AS id')
          .getSingle();
      final batchId = batchRow.read<int>('id');

      await _db.customStatement('''
        INSERT INTO customer_metal_melting_receipts (batch_no,input_mg,expected_fine_mg) VALUES (?,?,?)
      ''', [batchNo, inputMg, expectedFineMg]);
      for (final entry in availableEntries) {
        await _db.customStatement(
          '''
          INSERT INTO customer_metal_melting_batch_lines (
            batch_id,
            batch_no,
            source,
            source_entry_id,
            reference_no,
            customer_name,
            metal_type,
            item_description,
            gross_weight,
            fine_weight,
            amount,
            transferred_at
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
          ''',
          [
            batchId,
            batchNo,
            entry.source,
            entry.id,
            entry.referenceNo,
            entry.customerName,
            entry.metalType,
            entry.itemDescription,
            entry.grossWeight,
            entry.fineWeight,
            entry.amount,
            nowMs,
          ],
        );
        await CustomerMetalStockDisposition(_db).sendForMelting(entry, batchNo);
      }
    });

    return batchNo;
  }
}

class _MeltingTransferSnapshot {
  final String batchNo;
  final DateTime transferredAt;
  final String status;

  const _MeltingTransferSnapshot({
    required this.batchNo,
    required this.transferredAt,
    required this.status,
  });
}
