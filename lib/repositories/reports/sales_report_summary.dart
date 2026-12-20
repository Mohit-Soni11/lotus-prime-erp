part of 'sales_report_repository.dart';

extension _SalesReportSummary on SalesReportRepository {
  SalesReportSummary _buildSummary(
    List<SalesReportInvoiceRow> invoices,
    List<SalesReportItemRow> items,
  ) {
    var gstCount = 0;
    var nonGstCount = 0;
    double gross = 0;
    double discount = 0;
    double taxable = 0;
    double gst = 0;
    double roundOff = 0;
    double finalAmount = 0;
    double paid = 0;
    double due = 0;
    double cash = 0;
    double upi = 0;
    double card = 0;
    double advance = 0;
    double making = 0;

    for (final invoice in invoices) {
      if (invoice.isGst) {
        gstCount++;
      } else {
        nonGstCount++;
      }
      gross += invoice.grossAmount;
      discount += invoice.discountAmount;
      taxable += invoice.taxableAmount;
      gst += invoice.gstAmount;
      roundOff += invoice.roundOffAmount;
      finalAmount += invoice.finalAmount;
      paid += invoice.paidAmount;
      due += invoice.dueAmount;
      cash += invoice.cashAmount;
      upi += invoice.upiAmount;
      card += invoice.cardAmount;
      advance += invoice.advanceAmount;
      making += invoice.makingAmount;
    }

    double cost = 0;
    double profit = 0;
    double netWeight = 0;
    for (final item in items) {
      cost += item.stockCostAmount;
      profit += item.profitAmount;
      netWeight += item.netWeight;
    }

    return SalesReportSummary(
      invoiceCount: invoices.length,
      gstInvoiceCount: gstCount,
      nonGstInvoiceCount: nonGstCount,
      grossAmount: gross,
      discountAmount: discount,
      taxableAmount: taxable,
      gstAmount: gst,
      roundOffAmount: roundOff,
      finalAmount: finalAmount,
      paidAmount: paid,
      dueAmount: due,
      cashAmount: cash,
      upiAmount: upi,
      cardAmount: card,
      advanceAmount: advance,
      makingAmount: making,
      stockCostAmount: cost,
      profitAmount: profit,
      netWeight: netWeight,
    );
  }

  SalesReportGstLiabilitySummary _buildGstLiabilitySummary(
    List<SalesReportInvoiceRow> invoices,
    List<SalesReportItemRow> items,
    double fallbackRatePercent,
  ) {
    var gstCount = 0;
    var nonGstCount = 0;
    double gstTaxable = 0;
    double gstFinal = 0;
    double recordedGst = 0;
    double nonGstSales = 0;
    double due = 0;
    double projectedGst = 0;

    for (final invoice in invoices) {
      due += invoice.dueAmount;
      if (invoice.isGst) {
        gstCount++;
        gstTaxable += _taxableBaseFor(invoice);
        gstFinal += invoice.finalAmount;
        recordedGst += invoice.gstAmount;
      } else {
        nonGstCount++;
        nonGstSales += _taxableBaseFor(invoice);
      }
    }

    for (final item in items) {
      if (item.isGst) continue;
      final ratePercent = item.gstRatePercent > 0.005
          ? item.gstRatePercent
          : fallbackRatePercent;
      projectedGst += item.itemTotal * (ratePercent / 100);
    }

    if (projectedGst <= 0.005 && nonGstSales > 0.005) {
      projectedGst = nonGstSales * (fallbackRatePercent / 100);
    }

    return SalesReportGstLiabilitySummary(
      invoiceCount: invoices.length,
      gstInvoiceCount: gstCount,
      nonGstInvoiceCount: nonGstCount,
      gstTaxableAmount: gstTaxable,
      gstFinalAmount: gstFinal,
      recordedGstAmount: recordedGst,
      nonGstSalesAmount: nonGstSales,
      dueAmount: due,
      projectedGstRatePercent: fallbackRatePercent,
      projectedGstAmount: projectedGst,
    );
  }

  Future<double> _fetchDefaultProductGstRatePercent() async {
    try {
      final data = await TaxGstConfigDao(_db).fetchConfig();
      final configuredRates = _activeProductSaleRates(data?.hsnCodesJson);
      if (configuredRates.isNotEmpty) return configuredRates.first;

      final defaultRates = hsnListFromJson(null)
          .where(
            (entry) =>
                entry.isActive &&
                entry.appliesTo == TaxGstStrings.hsnAppliesProductSale,
          )
          .map((entry) => entry.ratePercent)
          .whereType<double>()
          .where((rate) => rate > 0 && rate <= 100)
          .toList(growable: false);
      if (defaultRates.isEmpty) {
        return SalesReportRepository._fallbackProductGstRatePercent;
      }

      defaultRates.sort();
      return defaultRates.first;
    } catch (_) {
      return SalesReportRepository._fallbackProductGstRatePercent;
    }
  }

  List<double> _activeProductSaleRates(String? hsnCodesJson) {
    if (hsnCodesJson == null || hsnCodesJson.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(hsnCodesJson);
      final entries = decoded is List
          ? decoded
          : decoded is Map && decoded['codes'] is List
              ? decoded['codes'] as List
              : const [];
      final rates = entries
          .whereType<Map>()
          .map(
              (entry) => HsnCodeModel.fromMap(Map<String, dynamic>.from(entry)))
          .where(
            (entry) =>
                entry.isActive &&
                entry.appliesTo == TaxGstStrings.hsnAppliesProductSale,
          )
          .map((entry) => entry.ratePercent)
          .whereType<double>()
          .where((rate) => rate > 0 && rate <= 100)
          .toList();
      rates.sort();
      return rates;
    } catch (_) {
      return const [];
    }
  }

  double _taxableBaseFor(SalesReportInvoiceRow invoice) {
    if (invoice.taxableAmount > 0.005) return invoice.taxableAmount;
    final discountedGross = invoice.grossAmount - invoice.discountAmount;
    if (discountedGross > 0.005) return discountedGross;
    if (invoice.gstAmount <= 0.005) return invoice.finalAmount;
    return invoice.grossAmount;
  }

  List<SalesReportMetalSummary> _buildMetalSummaries(
    List<SalesReportItemRow> items,
  ) {
    final invoiceSets = <String, Set<int>>{};
    final totals = <String, _MetalAccumulator>{};

    for (final item in items) {
      final metal = _displayMetal(item.metalType);
      if (metal.isEmpty) continue;
      invoiceSets.putIfAbsent(metal, () => <int>{}).add(item.billId);
      final acc = totals.putIfAbsent(metal, _MetalAccumulator.new);
      acc.itemCount++;
      acc.pieces += item.quantity;
      acc.grossWeight += item.grossWeight;
      acc.netWeight += item.netWeight;
      acc.makingAmount += item.makingCharge;
      acc.salesAmount += item.itemTotal;
      acc.stockCostAmount += item.stockCostAmount;
      acc.profitAmount += item.profitAmount;
    }

    final summaries = totals.entries.map((entry) {
      final acc = entry.value;
      return SalesReportMetalSummary(
        metalType: entry.key,
        invoiceCount: invoiceSets[entry.key]?.length ?? 0,
        itemCount: acc.itemCount,
        pieces: acc.pieces,
        grossWeight: acc.grossWeight,
        netWeight: acc.netWeight,
        makingAmount: acc.makingAmount,
        salesAmount: acc.salesAmount,
        stockCostAmount: acc.stockCostAmount,
        profitAmount: acc.profitAmount,
      );
    }).toList()
      ..sort((a, b) => b.salesAmount.compareTo(a.salesAmount));

    return summaries;
  }

  bool _isGstBill({
    required String billNo,
    required String billType,
    required String taxTreatment,
    required double gstAmount,
    required double cgstAmount,
    required double sgstAmount,
    required double igstAmount,
    required double outputGstLiabilityAmount,
  }) {
    return SalesReportBillTaxClassifier.isGstInvoice(
      billNo: billNo,
      billType: billType,
      taxTreatment: taxTreatment,
      gstAmount: gstAmount,
      cgstAmount: cgstAmount,
      sgstAmount: sgstAmount,
      igstAmount: igstAmount,
      outputGstLiabilityAmount: outputGstLiabilityAmount,
    );
  }

  String _displayMetal(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) return '';
    final lower = normalized.toLowerCase();
    return lower[0].toUpperCase() + lower.substring(1);
  }

  String _businessType(String gstin) {
    return gstin.trim().isEmpty ? 'B2C' : 'B2B';
  }

  double _readDouble(QueryRow row, String column) {
    return row.readNullable<double>(column) ?? 0.0;
  }
}
