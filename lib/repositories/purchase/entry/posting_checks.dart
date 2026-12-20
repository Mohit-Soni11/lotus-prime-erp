part of '../purchase_entry_repository.dart';

extension _PostingChecks on PurchaseEntryRepository {
  void _assertDraftCanBePosted(PurchaseVoucherDraft draft) {
    if (draft.entryOrigin == PurchaseVoucherOrigin.addStock &&
        (draft.cashPaid != 0 ||
            draft.upiPaid != 0 ||
            draft.bankPaid != 0 ||
            draft.cardPaid != 0 ||
            draft.totalPaid != 0 ||
            draft.balanceDue != 0 ||
            draft.metalPaidGrossWeight != 0 ||
            draft.metalPaidPurity != 0 ||
            draft.metalPaidFine != 0 ||
            draft.metalPaidValue != 0 ||
            (draft.dueMode?.trim().isNotEmpty ?? false) ||
            (draft.excessMode?.trim().isNotEmpty ?? false) ||
            draft.promiseDate != null)) {
      throw const PurchasePostingException(
        'Stock intake cannot record supplier payment or due amounts.',
      );
    }
    if (draft.voucherNo.trim().isEmpty) {
      throw const PurchasePostingException('Voucher number is required.');
    }
    if (draft.items.isEmpty) {
      throw const PurchasePostingException(
        'At least one purchase item is required before saving.',
      );
    }

    final seenHuids = <String>{};
    for (var index = 0; index < draft.items.length; index++) {
      final item = draft.items[index];
      final rowNo = index + 1;
      final quantity = item.quantity > 0 ? item.quantity : 1;
      final huids = _normalizedHuids(item);

      if (item.description.trim().isEmpty) {
        throw PurchasePostingException('Row $rowNo item name is required.');
      }
      if (quantity < 1) {
        throw PurchasePostingException('Row $rowNo quantity must be valid.');
      }
      final maxHuidSlots = quantity * _physicalPiecesPerSaleableUnit(item);
      if (huids.length > maxHuidSlots) {
        throw PurchasePostingException(
          'Row $rowNo has more HUID numbers than pieces.',
        );
      }
      if (item.stockTrackingMode == PurchaseStockTrackingMode.unit &&
          item.weightsAreLineTotals &&
          huids.length > 1 &&
          quantity > 1 &&
          item.unitLines.length != quantity) {
        throw PurchasePostingException(
          'Row $rowNo is unit-tracked but has only total weight. Enter each piece as a separate row with exact gross, less and net weight.',
        );
      }
      for (var unitIndex = 0; unitIndex < item.unitLines.length; unitIndex++) {
        final unit = item.unitLines[unitIndex];
        if (unit.grossWeight <= 0 || unit.netWeight <= 0) {
          throw PurchasePostingException(
            'Row $rowNo piece ${unitIndex + 1} must have exact gross and net weight.',
          );
        }
        if (unit.lessWeight < 0 || unit.lessWeight > unit.grossWeight) {
          throw PurchasePostingException(
            'Row $rowNo piece ${unitIndex + 1} less weight is invalid.',
          );
        }
      }

      for (final huid in huids) {
        if (!RegExp(r'^[A-Z0-9]{6}$').hasMatch(huid)) {
          throw PurchasePostingException(
            'Row $rowNo HUID must be exactly 6 letters or digits.',
          );
        }
        if (!seenHuids.add(huid)) {
          throw PurchasePostingException(
            'HUID $huid is repeated in this batch.',
          );
        }
      }
    }
  }

  int _physicalPiecesPerSaleableUnit(PurchaseVoucherItemDraft item) {
    final mode = item.quantityMode.trim().toUpperCase();
    if (mode == 'PAIR') {
      return item.piecesPerPacket > 0 ? item.piecesPerPacket : 2;
    }
    if (mode == 'PACKET' || mode == 'PACK') {
      return item.piecesPerPacket > 0 ? item.piecesPerPacket : 1;
    }
    return 1;
  }

  Future<void> _assertVoucherNoAvailable(String voucherNo) async {
    final normalized = voucherNo.trim();
    if (normalized.isEmpty) {
      return;
    }

    final rows = await _db.customSelect(
      '''
      SELECT 1
      FROM purchase_vouchers
      WHERE UPPER(TRIM(voucher_no)) = UPPER(TRIM(?))
      LIMIT 1
      ''',
      variables: [drift.Variable.withString(normalized)],
    ).get();
    if (rows.isNotEmpty) {
      throw PurchasePostingException(
        'Purchase voucher $normalized is already posted. Start a new batch before saving again.',
      );
    }
  }

  Future<void> _assertHuidsAvailable(List<String> huids) async {
    if (huids.isEmpty) {
      return;
    }

    final placeholders = List.filled(huids.length, '?').join(', ');
    final variables = huids.map(drift.Variable.withString).toList();
    final existingRows = await _db.customSelect(
      '''
      SELECT huid
      FROM stock_items
      WHERE huid IS NOT NULL
        AND UPPER(TRIM(huid)) IN ($placeholders)
      LIMIT 1
      ''',
      variables: variables,
    ).get();
    if (existingRows.isNotEmpty) {
      final huid =
          existingRows.first.readNullable<String>('huid') ?? huids.first;
      throw PurchasePostingException('HUID already exists in stock ($huid).');
    }

    final unitRows = await _db.customSelect(
      '''
      SELECT huid
      FROM stock_item_units
      WHERE huid IS NOT NULL
        AND UPPER(TRIM(huid)) IN ($placeholders)
      LIMIT 1
      ''',
      variables: variables,
    ).get();
    if (unitRows.isNotEmpty) {
      final huid = unitRows.first.readNullable<String>('huid') ?? huids.first;
      throw PurchasePostingException('HUID already exists in stock ($huid).');
    }

    final purchaseHuidRows = await _db.customSelect(
      '''
      SELECT huid
      FROM purchase_item_huids
      WHERE huid IS NOT NULL
        AND UPPER(TRIM(huid)) IN ($placeholders)
      LIMIT 1
      ''',
      variables: variables,
    ).get();
    if (purchaseHuidRows.isNotEmpty) {
      final huid =
          purchaseHuidRows.first.readNullable<String>('huid') ?? huids.first;
      throw PurchasePostingException(
        'HUID already exists in purchase history ($huid).',
      );
    }
  }

  Future<_PostingVerificationResult> _verifyPurchasePosting({
    required int voucherId,
    required PurchaseVoucherDraft draft,
    required int stockEntryCount,
  }) async {
    final expectedLines = draft.items.length;
    final expectedUnits = draft.items.fold<int>(
      0,
      (sum, item) => sum + _expectedStockUnitCount(item),
    );
    final expectedMovementQuantity = draft.items.fold<int>(
      0,
      (sum, item) => sum + (item.quantity > 0 ? item.quantity : 1),
    );
    final expectedHuids = _draftHuids(draft).length;
    final voucherIdValue = drift.Variable.withInt(voucherId);

    final voucherRow = await _db.customSelect(
      '''
      SELECT stock_entry_count
      FROM purchase_vouchers
      WHERE id = ?
      LIMIT 1
      ''',
      variables: [voucherIdValue],
    ).getSingleOrNull();
    final savedStockEntryCount =
        voucherRow?.readNullable<int>('stock_entry_count') ?? -1;

    final purchaseLines = await _countInt(
      '''
      SELECT COUNT(*) AS total
      FROM purchase_voucher_items
      WHERE purchase_voucher_id = ?
      ''',
      [voucherIdValue],
    );
    final stockUnits = await _countInt(
      '''
      SELECT COUNT(*) AS total
      FROM stock_item_units
      WHERE purchase_voucher_id = ?
      ''',
      [voucherIdValue],
    );
    final huidCount = await _countInt(
      '''
      SELECT COUNT(*) AS total
      FROM purchase_item_huids
      WHERE purchase_voucher_id = ?
      ''',
      [voucherIdValue],
    );
    final movementRows = await _countInt(
      '''
      SELECT COUNT(*) AS total
      FROM stock_movements
      WHERE source_type = 'PURCHASE'
        AND source_id = ?
      ''',
      [drift.Variable.withString(voucherId.toString())],
    );
    final movementQuantity = await _countInt(
      '''
      SELECT COALESCE(SUM(quantity_delta), 0) AS total
      FROM stock_movements
      WHERE source_type = 'PURCHASE'
        AND source_id = ?
      ''',
      [drift.Variable.withString(voucherId.toString())],
    );

    if (savedStockEntryCount != stockEntryCount ||
        stockEntryCount != expectedLines ||
        purchaseLines != expectedLines ||
        stockUnits != expectedUnits ||
        huidCount != expectedHuids ||
        movementRows != expectedLines ||
        movementQuantity != expectedMovementQuantity) {
      throw const PurchasePostingException(
        'Purchase posting verification failed. No stock was posted. Please save again.',
      );
    }

    return _PostingVerificationResult(
      stockUnitCount: stockUnits,
      huidCount: huidCount,
    );
  }

  int _expectedStockUnitCount(PurchaseVoucherItemDraft item) {
    final hasHuids = _normalizedHuids(item).isNotEmpty;
    if (item.stockTrackingMode == PurchaseStockTrackingMode.lot && !hasHuids) {
      return 1;
    }
    return item.quantity > 0 ? item.quantity : 1;
  }

  Future<int> _countInt(
    String sql,
    List<drift.Variable<Object>> variables,
  ) async {
    final row = await _db.customSelect(sql, variables: variables).getSingle();
    return row.read<int>('total');
  }

  Future<void> _createUniqueHuidIndexWhenClean({
    required String tableName,
    required String indexName,
  }) async {
    try {
      final duplicates = await _db.customSelect(
        '''
        SELECT UPPER(TRIM(huid)) AS huid_key, COUNT(*) AS total
        FROM "$tableName"
        WHERE huid IS NOT NULL AND TRIM(huid) <> ''
        GROUP BY UPPER(TRIM(huid))
        HAVING COUNT(*) > 1
        LIMIT 1
        ''',
      ).get();
      if (duplicates.isNotEmpty) {
        return;
      }
      await _db.customStatement(
        '''
        CREATE UNIQUE INDEX IF NOT EXISTS "$indexName"
        ON "$tableName" (UPPER(TRIM("huid")))
        WHERE "huid" IS NOT NULL AND TRIM("huid") <> ''
        ''',
      );
    } catch (error) {
      AppLogger.debug(
        'PurchaseEntryRepository._createUniqueHuidIndexWhenClean: $error',
      );
    }
  }
}
