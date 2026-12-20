part of '../gst_report_repository.dart';

extension _InvoiceQuery on GstReportRepository {
  Future<List<GstInvoiceRow>> _fetchInvoices(
    GstReportPeriod period,
    GstReportShopIdentity identity,
  ) async {
    final rows = await _db.customSelect(
      '''
      SELECT
        b.id,
        b.bill_no,
        b.bill_date,
        COALESCE(NULLIF(TRIM(b.customer_name), ''), 'Walk-in Customer')
          AS customer_name,
        COALESCE(
          NULLIF(TRIM(b.customer_gstin_snapshot), ''),
          NULLIF(TRIM(c.gst_number), ''),
          ''
        ) AS customer_gstin,
        COALESCE(
          NULLIF(TRIM(b.place_of_supply_snapshot), ''),
          NULLIF(TRIM(c.state), ''),
          NULLIF(TRIM(c.city), ''),
          ''
        ) AS place_of_supply,
        COALESCE(
          NULLIF(TRIM(b.customer_state_code_snapshot), ''),
          ''
        ) AS customer_state_code,
        COALESCE(NULLIF(TRIM(c.state), ''), '') AS customer_state_name,
        COALESCE(NULLIF(TRIM(b.shop_state_code_snapshot), ''), '') AS shop_state_code,
        COALESCE(NULLIF(TRIM(b.shop_gstin_snapshot), ''), '') AS shop_gstin,
        COALESCE(b.bill_type, '') AS bill_type,
        COALESCE(b.document_type, 'TAX_INVOICE') AS document_type,
        COALESCE(b.gst_pricing_mode, 'GST_EXCLUSIVE') AS gst_pricing_mode,
        COALESCE(b.total_amount, 0.0) AS total_amount,
        COALESCE(b.taxable_amount, 0.0) AS taxable_amount,
        COALESCE(b.cgst_amount, 0.0) AS cgst_amount,
        COALESCE(b.sgst_amount, 0.0) AS sgst_amount,
        COALESCE(b.igst_amount, 0.0) AS igst_amount,
        COALESCE(b.gst_amount, 0.0) AS gst_amount,
        COALESCE((
          SELECT SUM(
            COALESCE(i.item_total, 0.0) *
            (
              COALESCE(NULLIF(i.gst_rate_snapshot, 0.0), ${GstReportRepository._defaultInclusiveGstRatePercent}) /
              (100.0 + COALESCE(NULLIF(i.gst_rate_snapshot, 0.0), ${GstReportRepository._defaultInclusiveGstRatePercent}))
            )
          )
          FROM bill_items i
          WHERE i.bill_id = b.id
        ), 0.0) AS legacy_inclusive_gst,
        COALESCE(b.round_off_amount, 0.0) AS round_off_amount,
        COALESCE(b.final_amount, 0.0) AS final_amount
      FROM bills b
      LEFT JOIN customers c ON c.id = b.customer_id
      WHERE b.status = 'ACTIVE'
        AND b.bill_date >= ?
        AND b.bill_date <= ?
        AND UPPER(COALESCE(b.document_type, 'TAX_INVOICE')) <> 'QUOTATION'
        AND UPPER(COALESCE(b.tax_treatment, 'TAXABLE_SUPPLY')) = 'TAXABLE_SUPPLY'
        AND (
          COALESCE(b.gst_amount, 0.0) > 0.005
          OR COALESCE(b.taxable_amount, 0.0) > 0.005
          OR COALESCE(b.total_amount, 0.0) > 0.005
          OR COALESCE(b.final_amount, 0.0) > 0.005
        )
      ORDER BY b.bill_date ASC, b.id ASC
      ''',
      variables: [
        Variable<DateTime>(period.startDate),
        Variable<DateTime>(period.endDate),
      ],
    ).get();

    return rows.map((row) {
      final storedGst = _readDouble(row, 'gst_amount');
      final storedTaxable = _readDouble(row, 'taxable_amount');
      final grossFallback = _firstPositive([
        storedTaxable,
        _readDouble(row, 'total_amount'),
        _readDouble(row, 'final_amount') - _readDouble(row, 'round_off_amount'),
      ]);
      final rawPricingMode = row.read<String>('gst_pricing_mode');
      final legacyInclusive = storedGst <= 0.005 && grossFallback > 0.005;
      final pricingMode = legacyInclusive ? 'GST_INCLUSIVE' : rawPricingMode;
      final itemRateInclusiveGst = _readDouble(row, 'legacy_inclusive_gst');
      final computedGst = legacyInclusive
          ? _roundMoney(
              itemRateInclusiveGst > 0.005
                  ? itemRateInclusiveGst
                  : grossFallback *
                      GstReportRepository._defaultInclusiveGstRatePercent /
                      (100 +
                          GstReportRepository._defaultInclusiveGstRatePercent),
            )
          : storedGst;
      final computedTaxable = legacyInclusive
          ? _roundMoney(grossFallback - computedGst)
          : storedTaxable;
      final storedIgst = _readDouble(row, 'igst_amount');
      final customerGstin = row.read<String>('customer_gstin');
      final customerStateCode = row.read<String>('customer_state_code');
      final customerStateName = row.read<String>('customer_state_name');
      final rawPlaceOfSupply = row.read<String>('place_of_supply');
      final jurisdiction = GstJurisdictionResolver.resolve(
        shopGstin: _firstText([row.read<String>('shop_gstin'), identity.gstin]),
        shopStateCode: _firstText([
          row.read<String>('shop_state_code'),
          identity.stateCode,
        ]),
        shopStateName: identity.stateName,
        customerGstin: customerGstin,
        customerStateCode: customerStateCode,
        customerStateName: customerStateName,
        placeOfSupply: rawPlaceOfSupply,
      );
      final split = _normalizedTaxSplit(
        totalGst: computedGst,
        cgst: _readDouble(row, 'cgst_amount'),
        sgst: _readDouble(row, 'sgst_amount'),
        igst: storedIgst,
        jurisdiction: jurisdiction,
      );
      final effectiveGst = _roundMoney(split.cgst + split.sgst + split.igst);
      final invoiceValue =
          legacyInclusive ? grossFallback : _readDouble(row, 'final_amount');
      final placeOfSupply = _firstText([
        jurisdiction.placeOfSupplyName,
        rawPlaceOfSupply,
      ]);

      return GstInvoiceRow(
        billId: row.read<int>('id'),
        invoiceNo: row.read<String>('bill_no'),
        invoiceDate: row.read<DateTime>('bill_date'),
        customerName: row.read<String>('customer_name'),
        customerGstin: customerGstin,
        placeOfSupply: placeOfSupply,
        customerStateCode: customerStateCode,
        placeOfSupplyStateCode: jurisdiction.placeOfSupplyStateCode,
        shopStateCode: jurisdiction.shopStateCode,
        supplyType: jurisdiction.supplyType,
        billType: row.read<String>('bill_type'),
        documentType: row.read<String>('document_type'),
        gstPricingMode: pricingMode,
        taxableAmount: computedTaxable,
        cgstAmount: split.cgst,
        sgstAmount: split.sgst,
        igstAmount: split.igst,
        gstAmount: effectiveGst,
        roundOffAmount: _readDouble(row, 'round_off_amount'),
        invoiceValue: invoiceValue,
        isGst: true,
      );
    }).toList(growable: false);
  }
}
