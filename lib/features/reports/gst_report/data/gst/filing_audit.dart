part of '../gst_report_repository.dart';

extension _FilingAudit on GstReportRepository {
  GstReportDashboardSummary _buildDashboard(
    List<GstInvoiceRow> invoices,
    _NonGstSalesSummary nonGstSales,
  ) {
    final exclusiveInvoices = invoices
        .where((row) => _isExclusivePricing(row.gstPricingMode))
        .toList(growable: false);
    final inclusiveInvoices = invoices
        .where((row) => _isInclusivePricing(row.gstPricingMode))
        .toList(growable: false);
    final exclusive = _pricingSummary(exclusiveInvoices);
    final inclusive = _pricingSummary(inclusiveInvoices);

    return GstReportDashboardSummary(
      totalInvoices: invoices.length + nonGstSales.invoiceCount,
      gstInvoiceCount: invoices.length,
      nonGstInvoiceCount: nonGstSales.invoiceCount,
      exclusive: exclusive,
      inclusive: inclusive,
      gstExclusiveSales: exclusive.taxableValue,
      gstInclusiveSales: inclusive.taxableValue,
      taxableSales: _sum(invoices, (row) => row.taxableAmount),
      cgstAmount: _sum(invoices, (row) => row.cgstAmount),
      sgstAmount: _sum(invoices, (row) => row.sgstAmount),
      igstAmount: _sum(invoices, (row) => row.igstAmount),
      totalGst: _sum(invoices, (row) => row.gstAmount),
      gstInvoiceValue: _sum(invoices, (row) => row.invoiceValue),
      taxReviewSales: nonGstSales.salesAmount,
    );
  }

  List<GstRateSummaryRow> _buildRateSummary(List<GstInvoiceRow> invoices) {
    final accumulators = <String, _RateAccumulator>{};
    for (final invoice in invoices) {
      final rate = invoice.taxableAmount.abs() <= 0.005
          ? 0.0
          : _roundMoney((invoice.gstAmount / invoice.taxableAmount) * 100);
      final key = rate.toStringAsFixed(2);
      final acc = accumulators.putIfAbsent(
        key,
        () => _RateAccumulator(rate: rate),
      );
      acc.invoiceCount++;
      acc.taxableAmount += invoice.taxableAmount;
      acc.cgstAmount += invoice.cgstAmount;
      acc.sgstAmount += invoice.sgstAmount;
      acc.igstAmount += invoice.igstAmount;
      acc.gstAmount += invoice.gstAmount;
      acc.invoiceValue += invoice.invoiceValue;
    }
    return accumulators.values.map((acc) => acc.toRow()).toList()
      ..sort((a, b) => a.rate.compareTo(b.rate));
  }

  List<GstAuditFinding> _buildAuditFindings({
    required GstReportShopIdentity identity,
    required List<GstInvoiceRow> invoices,
    required List<GstHsnSummaryRow> hsnRows,
  }) {
    final findings = <GstAuditFinding>[];
    final shopGstin = GstJurisdictionResolver.validateGstin(identity.gstin);
    if (shopGstin.isEmpty) {
      findings.add(const GstAuditFinding(
        severity: GstAuditSeverity.critical,
        title: 'Shop GSTIN Missing',
        message: 'Configure shop GSTIN before preparing GST returns.',
      ));
    } else if (!shopGstin.isValidFormat) {
      findings.add(const GstAuditFinding(
        severity: GstAuditSeverity.critical,
        title: 'Invalid Shop GSTIN',
        message: 'Shop GSTIN must be a valid 15-character GSTIN.',
      ));
    }
    if (shopGstin.stateCode.isNotEmpty &&
        identity.stateCode.isNotEmpty &&
        shopGstin.stateCode != identity.stateCode) {
      findings.add(GstAuditFinding(
        severity: GstAuditSeverity.critical,
        title: 'Shop State Code Mismatch',
        message:
            'GSTIN state ${shopGstin.stateCode} does not match configured state ${identity.stateCode}.',
      ));
    }
    final configuredStateCode =
        GstJurisdictionResolver.stateCodeFromText(identity.configuredStateName);
    if (configuredStateCode.isNotEmpty &&
        identity.stateCode.isNotEmpty &&
        configuredStateCode != identity.stateCode) {
      findings.add(GstAuditFinding(
        severity: GstAuditSeverity.critical,
        title: 'Shop State Name Mismatch',
        message:
            'Shop profile state ${identity.configuredStateName} maps to $configuredStateCode, but GST registration state is ${identity.stateCode}.',
      ));
    }
    for (final invoice in invoices) {
      final customerGstin =
          GstJurisdictionResolver.validateGstin(invoice.customerGstin);
      if (invoice.isB2B && !customerGstin.isValidFormat) {
        findings.add(GstAuditFinding(
          severity: GstAuditSeverity.critical,
          title: 'Invalid Customer GSTIN',
          message: 'B2B invoice requires a valid 15-character GSTIN.',
          invoiceNo: invoice.invoiceNo,
        ));
      }
      if (invoice.placeOfSupplyStateCode.trim().isEmpty) {
        findings.add(GstAuditFinding(
          severity: GstAuditSeverity.warning,
          title: 'Place of Supply Missing',
          message:
              'Set customer state or GSTIN so CGST/SGST/IGST can be classified correctly.',
          invoiceNo: invoice.invoiceNo,
        ));
      }
      if (customerGstin.stateCode.isNotEmpty &&
          invoice.placeOfSupplyStateCode.isNotEmpty &&
          customerGstin.stateCode != invoice.placeOfSupplyStateCode) {
        findings.add(GstAuditFinding(
          severity: GstAuditSeverity.warning,
          title: 'GSTIN State And Place Of Supply Differ',
          message:
              'Customer GSTIN state ${customerGstin.stateCode} differs from place of supply ${invoice.placeOfSupplyStateCode}. Verify delivery state before filing.',
          invoiceNo: invoice.invoiceNo,
        ));
      }
      if (invoice.taxableAmount > 0.005 && invoice.gstAmount <= 0.005) {
        findings.add(GstAuditFinding(
          severity: GstAuditSeverity.critical,
          title: 'Taxable Invoice With Zero GST',
          message:
              'Completed taxable sale must be a transparent Tax Invoice with GST captured.',
          invoiceNo: invoice.invoiceNo,
        ));
      }
      if (invoice.documentType.trim().toUpperCase() == 'QUOTATION') {
        findings.add(GstAuditFinding(
          severity: GstAuditSeverity.critical,
          title: 'Quotation Included In GST',
          message: 'Quotation or estimate must be converted before GST filing.',
          invoiceNo: invoice.invoiceNo,
        ));
      }
      final splitTotal =
          invoice.cgstAmount + invoice.sgstAmount + invoice.igstAmount;
      if ((splitTotal - invoice.gstAmount).abs() > 0.02) {
        findings.add(GstAuditFinding(
          severity: GstAuditSeverity.critical,
          title: 'GST Split Mismatch',
          message: 'CGST, SGST and IGST do not match recorded GST total.',
          invoiceNo: invoice.invoiceNo,
        ));
      }
      if (invoice.placeOfSupplyStateCode.isNotEmpty &&
          invoice.shopStateCode.isNotEmpty &&
          invoice.shopStateCode != invoice.placeOfSupplyStateCode &&
          invoice.igstAmount <= 0.005 &&
          invoice.gstAmount > 0.005) {
        findings.add(GstAuditFinding(
          severity: GstAuditSeverity.critical,
          title: 'IGST Required',
          message:
              'Inter-state supply must be reported under IGST, not CGST/SGST.',
          invoiceNo: invoice.invoiceNo,
        ));
      }
      if (invoice.placeOfSupplyStateCode.isNotEmpty &&
          invoice.shopStateCode.isNotEmpty &&
          invoice.shopStateCode == invoice.placeOfSupplyStateCode &&
          invoice.igstAmount > 0.005) {
        findings.add(GstAuditFinding(
          severity: GstAuditSeverity.critical,
          title: 'CGST/SGST Required',
          message:
              'Intra-state supply must be reported under CGST and SGST, not IGST.',
          invoiceNo: invoice.invoiceNo,
        ));
      }
      final expectedTotal =
          invoice.taxableAmount + invoice.gstAmount + invoice.roundOffAmount;
      if ((expectedTotal - invoice.invoiceValue).abs() > 1.0) {
        findings.add(GstAuditFinding(
          severity: GstAuditSeverity.warning,
          title: 'Invoice Total Mismatch',
          message: 'Taxable + GST + round off differs from invoice total.',
          invoiceNo: invoice.invoiceNo,
        ));
      }
    }
    for (final row in hsnRows) {
      if (row.hsnCode == 'UNMAPPED') {
        findings.add(GstAuditFinding(
          severity: GstAuditSeverity.critical,
          title: 'Missing HSN',
          message:
              '${row.invoiceType} GST register contains unmapped item rows.',
        ));
      }
    }
    if (findings.isEmpty) {
      findings.add(const GstAuditFinding(
        severity: GstAuditSeverity.info,
        title: 'Return Checks Clear',
        message: 'No GST filing blockers found for this period.',
      ));
    }
    return findings;
  }

  _TaxSplit _normalizedTaxSplit({
    required double totalGst,
    required double cgst,
    required double sgst,
    required double igst,
    required GstJurisdiction jurisdiction,
  }) {
    final split = GstJurisdictionResolver.splitOutputTax(
      totalGst: totalGst,
      jurisdiction: jurisdiction,
      storedCgst: cgst,
      storedSgst: sgst,
      storedIgst: igst,
    );
    return _TaxSplit(cgst: split.cgst, sgst: split.sgst, igst: split.igst);
  }

  double _readDouble(QueryRow row, String column) {
    return row.readNullable<double>(column) ?? 0.0;
  }

  double _sum<T>(Iterable<T> rows, double Function(T row) selector) {
    return _roundMoney(
      rows.fold<double>(0, (sum, row) => sum + selector(row)),
    );
  }

  double _roundMoney(double amount) => (amount * 100).round() / 100;

  double _firstPositive(List<double> values) {
    for (final value in values) {
      if (value > 0.005) return value;
    }
    return 0;
  }

  GstPricingModeSummary _pricingSummary(List<GstInvoiceRow> invoices) {
    return GstPricingModeSummary(
      invoiceCount: invoices.length,
      invoiceValue: _sum(invoices, (row) => row.invoiceValue),
      taxableValue: _sum(invoices, (row) => row.taxableAmount),
      cgstAmount: _sum(invoices, (row) => row.cgstAmount),
      sgstAmount: _sum(invoices, (row) => row.sgstAmount),
      igstAmount: _sum(invoices, (row) => row.igstAmount),
      outputGst: _sum(invoices, (row) => row.gstAmount),
    );
  }

  bool _isInclusivePricing(String value) {
    return value.trim().toUpperCase() == 'GST_INCLUSIVE';
  }

  bool _isExclusivePricing(String value) {
    return !_isInclusivePricing(value);
  }

  String _monthKey(DateTime value) {
    final month = DateTime(value.year, value.month);
    return '${month.year.toString().padLeft(4, '0')}-'
        '${month.month.toString().padLeft(2, '0')}-01';
  }

  DateTime _parseMonthKey(String value) {
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return DateTime.now();
    return DateTime(parsed.year, parsed.month);
  }

  DateTime? _parseNullableDate(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return DateTime.tryParse(value);
  }

  String _quarterTitle(GstFilingPeriod filing) {
    return '${filing.quarterLabel} ${filing.quarterRangeLabel}';
  }
}
