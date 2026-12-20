part of '../app_database.dart';

extension _SalesInvoices on AppDatabase {
  Future<void> _ensureSalesGstPricingSchemaInternal() async {
    if (await _tableExists('bills')) {
      await _addColumnIfMissing(
        tableName: 'bills',
        columnName: 'document_type',
        declaration: "TEXT NOT NULL DEFAULT 'TAX_INVOICE'",
      );
      await _addColumnIfMissing(
        tableName: 'bills',
        columnName: 'gst_pricing_mode',
        declaration: "TEXT NOT NULL DEFAULT 'GST_EXCLUSIVE'",
      );
      await _addColumnIfMissing(
        tableName: 'bills',
        columnName: 'tax_treatment',
        declaration: "TEXT NOT NULL DEFAULT 'TAXABLE_SUPPLY'",
      );
      await _addColumnIfMissing(
        tableName: 'bills',
        columnName: 'gst_exclusive_sales_amount',
        declaration: 'REAL NOT NULL DEFAULT 0.0',
      );
      await _addColumnIfMissing(
        tableName: 'bills',
        columnName: 'gst_inclusive_sales_amount',
        declaration: 'REAL NOT NULL DEFAULT 0.0',
      );
      await _addColumnIfMissing(
        tableName: 'bills',
        columnName: 'output_gst_liability_snapshot',
        declaration: 'REAL NOT NULL DEFAULT 0.0',
      );
    }
    if (await _tableExists('bill_items')) {
      await _addColumnIfMissing(
        tableName: 'bill_items',
        columnName: 'gst_pricing_mode_snapshot',
        declaration: "TEXT NOT NULL DEFAULT 'GST_EXCLUSIVE'",
      );
      await _addColumnIfMissing(
        tableName: 'bill_items',
        columnName: 'tax_treatment_snapshot',
        declaration: "TEXT NOT NULL DEFAULT 'TAXABLE_SUPPLY'",
      );
      await _addColumnIfMissing(
        tableName: 'bill_items',
        columnName: 'invoice_value_snapshot',
        declaration: 'REAL NOT NULL DEFAULT 0.0',
      );
    }
  }

  Future<void> _ensureSalesInvoiceSeriesMigrationInternal() async {
    if (!await _tableExists('bills')) return;
    await ensureSalesGstPricingSchema();
    // Issued invoices and their ledger references must stay immutable once a
    // Day Book closing exists. New invoices already use the typed SI/TI series.
    if (await _tableExists('finance_day_closures')) {
      final closures = await customSelect(
        'SELECT 1 FROM "finance_day_closures" LIMIT 1',
      ).get();
      if (closures.isNotEmpty) return;
    }

    final billRows = await (select(bills)
          ..orderBy([
            (tbl) => OrderingTerm(expression: tbl.billDate),
            (tbl) => OrderingTerm(expression: tbl.id),
          ]))
        .get();

    final reserved = <String, Set<int>>{};
    for (final bill in billRows) {
      final parsed = PosInvoiceSeriesFormatter.parse(bill.billNo);
      if (parsed == null || parsed.isLegacy || parsed.sequence < 1) continue;
      _reservedSeries(
        reserved,
        parsed.businessCode,
        parsed.documentCode!,
        parsed.financialYearToken,
      ).add(parsed.sequence);
    }

    final mappings = <_SalesInvoiceNumberMigration>[];
    for (final bill in billRows) {
      final parsed = PosInvoiceSeriesFormatter.parse(bill.billNo);
      if (parsed == null || !parsed.isLegacy) continue;

      final fyToken =
          PosInvoiceSeriesFormatter.financialYearToken(bill.billDate);
      final documentCode =
          PosInvoiceSeriesFormatter.documentCodeForBillTypeName(
        bill.billType,
      );
      final used = _reservedSeries(
        reserved,
        parsed.businessCode,
        documentCode,
        fyToken,
      );
      var sequence = parsed.sequence < 1 ? 1 : parsed.sequence;
      while (used.contains(sequence)) {
        sequence++;
      }
      used.add(sequence);

      final nextBillNo = PosInvoiceSeriesFormatter.build(
        businessCode: parsed.businessCode,
        documentCode: documentCode,
        financialYearToken: fyToken,
        sequence: sequence,
      );
      if (nextBillNo == bill.billNo) continue;
      mappings.add(
        _SalesInvoiceNumberMigration(
          billId: bill.id,
          oldBillNo: bill.billNo,
          newBillNo: nextBillNo,
          legacyWasNonGst: bill.billNo.toUpperCase().startsWith('INV-') ||
              bill.billNo.toUpperCase().startsWith('EST-') ||
              bill.billType.trim().toUpperCase() != 'GST',
        ),
      );
    }

    if (mappings.isEmpty) return;

    await transaction(() async {
      for (final mapping in mappings) {
        await customUpdate(
          'UPDATE "bills" SET "bill_no" = ? WHERE "id" = ?',
          variables: [
            Variable.withString('__LOTUS_INVOICE_MIGRATION_${mapping.billId}'),
            Variable.withInt(mapping.billId),
          ],
          updates: {bills},
        );
      }

      for (final mapping in mappings) {
        await _rewriteSalesInvoiceReference(
          tableName: 'cash_transactions',
          columnName: 'reference_id',
          oldBillNo: mapping.oldBillNo,
          newBillNo: mapping.newBillNo,
        );
        await _rewriteSalesInvoiceReference(
          tableName: 'bank_transactions',
          columnName: 'reference_id',
          oldBillNo: mapping.oldBillNo,
          newBillNo: mapping.newBillNo,
        );
        await _rewriteSalesInvoiceReference(
          tableName: 'customer_refund_payables',
          columnName: 'source_reference',
          oldBillNo: mapping.oldBillNo,
          newBillNo: mapping.newBillNo,
        );
        await customUpdate(
          '''
          UPDATE "stock_movements"
          SET "source_number" = ?
          WHERE "source_number" = ?
          ''',
          variables: [
            Variable.withString(mapping.newBillNo),
            Variable.withString(mapping.oldBillNo),
          ],
          updates: {stockMovements},
        );

        await customUpdate(
          '''
          UPDATE "bills"
          SET
            "bill_no" = ?,
            "bill_type" = CASE WHEN ? = 1 THEN 'NORMAL' ELSE 'GST' END,
            "document_type" = CASE
              WHEN ? = 1 THEN 'SALES_INVOICE'
              ELSE 'TAX_INVOICE'
            END,
            "gst_pricing_mode" = CASE
              WHEN ? = 1 THEN 'GST_EXCLUSIVE'
              ELSE COALESCE(NULLIF("gst_pricing_mode", ''), 'GST_EXCLUSIVE')
            END,
            "tax_treatment" = CASE
              WHEN ? = 1 THEN 'NON_GST_SALE'
              ELSE 'TAXABLE_SUPPLY'
            END,
            "updated_at" = ?
          WHERE "id" = ?
          ''',
          variables: [
            Variable.withString(mapping.newBillNo),
            Variable.withInt(mapping.legacyWasNonGst ? 1 : 0),
            Variable.withInt(mapping.legacyWasNonGst ? 1 : 0),
            Variable.withInt(mapping.legacyWasNonGst ? 1 : 0),
            Variable.withInt(mapping.legacyWasNonGst ? 1 : 0),
            Variable.withDateTime(DateTime.now()),
            Variable.withInt(mapping.billId),
          ],
          updates: {bills},
        );
      }
    });

    AppLogger.info(
      'Migrated ${mappings.length} legacy sales invoice numbers to compact FY series.',
    );
  }

  Set<int> _reservedSeries(
    Map<String, Set<int>> reserved,
    String businessCode,
    String documentCode,
    String financialYearToken,
  ) {
    final key = '$businessCode|$documentCode|$financialYearToken';
    return reserved.putIfAbsent(key, () => <int>{});
  }

  Future<void> _rewriteSalesInvoiceReference({
    required String tableName,
    required String columnName,
    required String oldBillNo,
    required String newBillNo,
  }) async {
    if (!await _tableExists(tableName)) return;
    final columns = await _tableColumns(tableName);
    if (!columns.contains(columnName.toLowerCase())) return;
    await customUpdate(
      '''
      UPDATE "$tableName"
      SET "$columnName" = ? || substr("$columnName", length(?) + 1)
      WHERE "$columnName" = ? OR "$columnName" LIKE ?
      ''',
      variables: [
        Variable.withString(newBillNo),
        Variable.withString(oldBillNo),
        Variable.withString(oldBillNo),
        Variable.withString('$oldBillNo#%'),
      ],
    );
  }
}
