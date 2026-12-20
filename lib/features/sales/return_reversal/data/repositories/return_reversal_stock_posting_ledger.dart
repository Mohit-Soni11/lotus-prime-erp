part of 'return_reversal_drift_repository.dart';

extension _ReturnReversalStockPostingLedger on ReturnReversalDriftRepository {
  Future<void> _postMeltingPurchaseLine({
    required String voucherNo,
    required ReturnReversalSourceDocument sourceDocument,
    required ReturnReversalSourceLineItem sourceLine,
    required ReturnReversalProcessLineInput returnLine,
    required ReturnReversalLineValuation valuation,
    required int nowMs,
  }) async {
    final meltingVoucherNo = 'MELT-$voucherNo';
    var row = await _database.customSelect(
      'SELECT id FROM purchase_vouchers WHERE voucher_no = ? LIMIT 1',
      variables: [drift.Variable.withString(meltingVoucherNo)],
    ).getSingleOrNull();

    if (row == null) {
      final sequence = await _nextPurchaseSequence();
      await _database.customStatement(
        '''
        INSERT INTO purchase_vouchers (
          voucher_no,
          sequence_no,
          source_type,
          customer_id,
          party_name,
          mobile,
          tax_type,
          gross_amount,
          taxable_amount,
          grand_total,
          total_paid,
          balance_due,
          payment_status,
          stock_entry_count,
          status,
          created_at,
          updated_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        [
          meltingVoucherNo,
          sequence,
          'CUSTOMER',
          sourceDocument.customerId,
          sourceDocument.customerName,
          sourceDocument.mobile,
          'NORMAL',
          0.0,
          0.0,
          0.0,
          0.0,
          0.0,
          'RETURN_MELTING',
          0,
          'MELTING',
          nowMs,
          nowMs,
        ],
      );
      row = await _database.customSelect(
        'SELECT id FROM purchase_vouchers WHERE voucher_no = ? LIMIT 1',
        variables: [drift.Variable.withString(meltingVoucherNo)],
      ).getSingle();
    }

    final purchaseVoucherId = row.read<int>('id');
    await _database.customStatement(
      '''
      INSERT INTO purchase_voucher_items (
        purchase_voucher_id,
        line_no,
        sku,
        metal_type,
        item_description,
        gross_weight,
        less_weight,
        net_weight,
        purity,
        fine_weight,
        rate,
        quantity,
        quantity_mode,
        line_amount,
        created_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        purchaseVoucherId,
        sourceLine.lineNo,
        '$meltingVoucherNo-L${sourceLine.lineNo.toString().padLeft(3, '0')}',
        _metalDisplayName(sourceLine.metalType),
        '${sourceLine.description} | Return melting ${sourceDocument.documentNo}',
        returnLine.receivedNetWeight,
        0.0,
        returnLine.receivedNetWeight,
        _purityPercent(sourceLine.purity),
        sourceLine.displayFineWeight * valuation.receivedRatio,
        sourceLine.rate,
        sourceLine.quantity,
        sourceLine.quantityUnitCode,
        valuation.metalAmount,
        nowMs,
      ],
    );
    await _database.customStatement(
      '''
      UPDATE purchase_vouchers
      SET gross_amount = gross_amount + ?,
          taxable_amount = taxable_amount + ?,
          grand_total = grand_total + ?,
          updated_at = ?
      WHERE id = ?
      ''',
      [
        valuation.metalAmount,
        valuation.metalAmount,
        valuation.metalAmount,
        nowMs,
        purchaseVoucherId,
      ],
    );
  }

  Future<void> _insertReturnStockMovement({
    required int stockItemId,
    required String movementType,
    required String voucherNo,
    required ReturnReversalSourceLineItem sourceLine,
    required ReturnReversalProcessLineInput returnLine,
    required int nowMs,
    required String reason,
  }) async {
    await _database.customStatement(
      '''
      INSERT INTO stock_movements (
        stock_item_id,
        movement_type,
        source_type,
        source_id,
        source_line_no,
        source_number,
        sku_snapshot,
        metal_type_snapshot,
        item_name_snapshot,
        quantity_delta,
        gross_weight_delta,
        net_weight_delta,
        fine_weight_delta,
        reason,
        occurred_at,
        created_at,
        updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        stockItemId,
        movementType,
        'SALES_RETURN',
        voucherNo,
        sourceLine.lineNo,
        voucherNo,
        sourceLine.linkedStockSku.trim().isEmpty
            ? '$voucherNo-L${sourceLine.lineNo.toString().padLeft(3, '0')}'
            : sourceLine.linkedStockSku.trim(),
        _metalDisplayName(sourceLine.metalType),
        sourceLine.description,
        sourceLine.quantity,
        returnLine.receivedNetWeight,
        returnLine.receivedNetWeight,
        sourceLine.displayFineWeight *
            _valuationService
                .valueLine(sourceLine: sourceLine, returnLine: returnLine)
                .receivedRatio,
        reason,
        nowMs,
        nowMs,
        nowMs,
      ],
    );
  }
}
