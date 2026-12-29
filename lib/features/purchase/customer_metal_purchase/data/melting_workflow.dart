part of 'customer_metal_purchase_ledger_drift_repository.dart';

mixin _MeltingWorkflow implements MeltingWorkflow {
  AppDatabase get _db;
  Future<void> _prepareMelting();

  // Legacy closed batches deliberately have neither a receipt nor a stock lot.
  Future<void> _ensureReceipts() async {
    await _db.customStatement('''
      CREATE TABLE IF NOT EXISTS customer_metal_melting_receipts (
        batch_no TEXT PRIMARY KEY NOT NULL REFERENCES customer_metal_melting_batches(batch_no),
        input_mg INTEGER NOT NULL CHECK(input_mg>0),
        expected_fine_mg INTEGER,
        received_mg INTEGER CHECK(received_mg>0 AND received_mg<=input_mg),
        purity_milli_percent INTEGER CHECK(purity_milli_percent BETWEEN 1 AND 100000),
        received_at INTEGER,
        receipt_note TEXT
      )
    ''');
    await _db.customStatement('''
      CREATE TABLE IF NOT EXISTS metal_dispatch_documents (
        id INTEGER PRIMARY KEY, number TEXT NOT NULL UNIQUE, fy INTEGER NOT NULL, seq INTEGER NOT NULL,
        batch_no TEXT NOT NULL REFERENCES customer_metal_melting_receipts(batch_no),
        snapshot TEXT NOT NULL, weight_mg INTEGER NOT NULL CHECK(weight_mg>0), pdf BLOB NOT NULL, UNIQUE(fy,seq)
      )
    ''');
    await _db.customStatement(
        'CREATE INDEX IF NOT EXISTS metal_dispatch_by_batch ON metal_dispatch_documents(batch_no,id)');
    // Raw metal is a separate inventory, never an item of retail jewellery.
    await _db.customStatement('''
      CREATE TABLE IF NOT EXISTS raw_metal_lots (
        lot_no TEXT PRIMARY KEY NOT NULL,
        batch_no TEXT NOT NULL UNIQUE REFERENCES customer_metal_melting_receipts(batch_no),
        metal_type TEXT NOT NULL,
        weight_mg INTEGER NOT NULL CHECK(weight_mg>0),
        purity_milli_percent INTEGER NOT NULL CHECK(purity_milli_percent BETWEEN 1 AND 100000),
        fine_mg INTEGER NOT NULL CHECK(fine_mg>0 AND fine_mg<=weight_mg),
        weight_loss_mg INTEGER NOT NULL CHECK(weight_loss_mg>=0),
        fine_loss_mg INTEGER,
        verification_note TEXT NOT NULL,
        posted_at INTEGER NOT NULL
      )
    ''');
  }

  @override
  Future<List<MeltingBatch>> meltingBatches({String? metal}) async {
    final present = await _db
        .customSelect(
            "SELECT 1 FROM sqlite_master WHERE type='table' AND name='customer_metal_melting_receipts'")
        .getSingleOrNull();
    if (present == null) return const [];
    return _batches(metal: metal);
  }

  Future<List<MeltingBatch>> _batches({String? metal, String? number}) async {
    final rows = await _db.customSelect('''
      SELECT b.batch_no,b.metal_type,b.status,b.created_at,b.item_count,
        EXISTS(SELECT 1 FROM metal_dispatch_documents doc WHERE doc.batch_no=b.batch_no) AS has_documents,
        r.input_mg,r.expected_fine_mg,r.received_mg,r.purity_milli_percent,
        r.received_at,r.receipt_note,s.lot_no,s.verification_note,s.posted_at,
        (SELECT group_concat(DISTINCT l.reference_no) FROM customer_metal_melting_batch_lines l
          WHERE l.batch_id=b.id) AS refs
      FROM customer_metal_melting_batches b
      JOIN customer_metal_melting_receipts r ON r.batch_no=b.batch_no
      LEFT JOIN raw_metal_lots s ON s.batch_no=b.batch_no
      WHERE 1=1
        ${metal == null ? '' : 'AND UPPER(b.metal_type)=?'}
        ${number == null ? '' : 'AND b.batch_no=?'}
      ORDER BY b.created_at DESC,b.id DESC
    ''', variables: [
      if (metal != null) Variable.withString(metal.toUpperCase()),
      if (number != null) Variable.withString(number),
    ]).get();
    return rows.map((r) {
      DateTime? date(String key) {
        final v = r.readNullable<int>(key);
        return v == null ? null : DateTime.fromMillisecondsSinceEpoch(v);
      }

      return MeltingBatch(
        number: r.read<String>('batch_no'),
        hasArchivedDocuments: r.read<int>('has_documents') != 0,
        metal: r.read<String>('metal_type'),
        stage: _stage(r.read<String>('status')),
        dispatched: date('created_at')!,
        itemCount: r.read<int>('item_count'),
        references: r.readNullable<String>('refs') ?? '',
        inputMg: r.read<int>('input_mg'),
        expectedFineMg: r.readNullable<int>('expected_fine_mg'),
        receivedMg: r.readNullable<int>('received_mg'),
        purityMilliPercent: r.readNullable<int>('purity_milli_percent'),
        receivedAt: date('received_at'),
        closedAt: date('posted_at'),
        receiptNote: r.readNullable<String>('receipt_note'),
        verificationNote: r.readNullable<String>('verification_note'),
        lotNumber: r.readNullable<String>('lot_no'),
      );
    }).toList();
  }

  MeltingStage _stage(String code) =>
      MeltingStage.values.firstWhere((stage) => stage.code == code);

  Future<MeltingBatch> _advance(
      String number, MeltingStage from, MeltingStage to) async {
    final rows = await _batches(number: number);
    if (rows.length != 1 ||
        rows.single.stage != from ||
        rows.single.lotNumber != null) {
      throw StateError(
          'Batch already processed or unavailable. Refresh and try again.');
    }
    final changed = await _db.customUpdate(
        'UPDATE customer_metal_melting_batches SET status=? WHERE batch_no=? AND status=?',
        variables: [
          Variable.withString(to.code),
          Variable.withString(number),
          Variable.withString(from.code)
        ]);
    if (changed != 1) {
      throw StateError('Batch changed. Refresh before continuing.');
    }
    return rows.single;
  }

  @override
  Future<void> recordReceipt(String batchNo,
      {MeltingBatch? correction,
      required int receivedMg,
      required int purityMilliPercent,
      required String note}) async {
    await _prepareMelting();
    await _db.transaction(() async {
      final batch = await _advance(
          batchNo,
          correction == null ? MeltingStage.sent : MeltingStage.received,
          MeltingStage.received);
      final leg = await _db.customSelect(
          'SELECT weight_mg FROM metal_dispatch_documents WHERE batch_no=? ORDER BY id DESC LIMIT 1',
          variables: [Variable.withString(batchNo)]).getSingleOrNull();
      if (leg != null && receivedMg > leg.read<int>('weight_mg')) {
        throw StateError('Received weight exceeds the latest dispatch weight.');
      }
      if (correction != null) {
        _checkReviewed(batch, correction);
        if (note.trim().isEmpty) {
          throw StateError('Enter the reason for the correction.');
        }
        await _db.customStatement("""
          CREATE TABLE IF NOT EXISTS customer_metal_receipt_revisions (
            id INTEGER PRIMARY KEY, batch_no TEXT NOT NULL REFERENCES customer_metal_melting_receipts(batch_no),
            received_mg INTEGER NOT NULL, purity_milli_percent INTEGER NOT NULL,
            received_at INTEGER NOT NULL, receipt_note TEXT, reason TEXT NOT NULL, corrected_at INTEGER NOT NULL
          )
        """);
        await _db.customStatement("""
          INSERT INTO customer_metal_receipt_revisions
            (batch_no,received_mg,purity_milli_percent,received_at,receipt_note,reason,corrected_at)
          SELECT batch_no,received_mg,purity_milli_percent,received_at,receipt_note,?,?
          FROM customer_metal_melting_receipts WHERE batch_no=?
        """, [note.trim(), DateTime.now().millisecondsSinceEpoch, batchNo]);
      }
      MeltingBatch.validateReceipt(
          batch.inputMg, receivedMg, purityMilliPercent);
      await _db.customStatement('''
        UPDATE customer_metal_melting_receipts SET received_mg=?,purity_milli_percent=?,received_at=?,receipt_note=?
        WHERE batch_no=?
      ''', [
        receivedMg,
        purityMilliPercent,
        DateTime.now().millisecondsSinceEpoch,
        note.trim(),
        batchNo
      ]);
    });
  }

  void _checkReviewed(MeltingBatch b, MeltingBatch reviewed) {
    if (reviewed.stage != MeltingStage.received ||
        reviewed.number != b.number ||
        b.metal != reviewed.metal ||
        b.inputMg != reviewed.inputMg ||
        b.expectedFineMg != reviewed.expectedFineMg ||
        b.receivedMg != reviewed.receivedMg ||
        b.purityMilliPercent != reviewed.purityMilliPercent ||
        b.receivedAt != reviewed.receivedAt ||
        b.receiptNote != reviewed.receiptNote ||
        b.dispatched != reviewed.dispatched) {
      throw StateError('Receipt changed. Review the latest measurements.');
    }
  }

  @override
  Future<void> verifyAndPost(MeltingBatch reviewed,
      {required String note}) async {
    await _prepareMelting();
    await _db.transaction(() async {
      final b = await _advance(
          reviewed.number, MeltingStage.received, MeltingStage.closed);
      _checkReviewed(b, reviewed);
      MeltingBatch.validateReceipt(
          b.inputMg, b.receivedMg!, b.purityMilliPercent!);
      if ((b.fineLossMg == null || b.fineLossMg! < 0) && note.trim().isEmpty) {
        throw StateError(
            'Add a verification note for missing original purity or a fine metal gain.');
      }
      await _db.customStatement('''
        INSERT INTO raw_metal_lots (lot_no,batch_no,metal_type,weight_mg,purity_milli_percent,
          fine_mg,weight_loss_mg,fine_loss_mg,verification_note,posted_at)
        VALUES (?,?,?,?,?,?,?,?,?,?)
      ''', [
        'RAW-${b.number}',
        b.number,
        b.metal,
        b.receivedMg,
        b.purityMilliPercent,
        b.recoveredFineMg,
        b.weightLossMg,
        b.fineLossMg,
        note.trim(),
        DateTime.now().millisecondsSinceEpoch
      ]);
      await CustomerMetalStockDisposition(_db).closeBatch(b.number);
    });
  }
}
