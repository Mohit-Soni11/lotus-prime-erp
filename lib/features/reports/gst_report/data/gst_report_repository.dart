import 'package:drift/drift.dart';

import '../../../../core/tax/gst_jurisdiction.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../database/db/app_database.dart';
import '../../../../models/setting/tax_gst/hsn_code_model.dart';
import '../domain/gst_filing_period.dart';
import '../domain/gst_quarter_filing_ledger.dart';
import '../domain/gst_report_models.dart';
part 'gst/invoice_query.dart';
part 'gst/hsn_summary.dart';
part 'gst/filing_audit.dart';

class GstReportRepository {
  GstReportRepository({AppDatabase? db}) : _db = db ?? AppDatabase();

  final AppDatabase _db;
  static const double _defaultInclusiveGstRatePercent = 3.0;

  Future<GstReportSnapshot> fetch(GstReportPeriod period) async {
    try {
      final identity = await _fetchIdentity();
      final invoices = await _fetchInvoices(period, identity);
      final nonGstSales = await _fetchNonGstSalesSummary(period);
      final hsnRows = await _fetchHsnSummary(period, invoices);
      final rateRows = _buildRateSummary(invoices);
      final dashboard = _buildDashboard(invoices, nonGstSales);
      final audit = _buildAuditFindings(
        identity: identity,
        invoices: invoices,
        hsnRows: hsnRows,
      );

      return GstReportSnapshot(
        period: period,
        identity: identity,
        dashboard: dashboard,
        gstr1B2bInvoices:
            invoices.where((invoice) => invoice.isB2B).toList(growable: false),
        gstr1B2cInvoices:
            invoices.where((invoice) => !invoice.isB2B).toList(growable: false),
        hsnSummary: hsnRows,
        rateSummary: rateRows,
        gstr3b: Gstr3bSummary(
          outwardTaxableValue: dashboard.taxableSales,
          outwardCgst: dashboard.cgstAmount,
          outwardSgst: dashboard.sgstAmount,
          outwardIgst: dashboard.igstAmount,
          nilExemptNonGstValue: 0,
        ),
        auditFindings: audit,
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        'GstReportRepository.fetch failed.',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<GstFilingWorkflowSnapshot> fetchFilingWorkflowSnapshot(
    GstReportPeriod period,
  ) async {
    await _db.ensureGstFilingWorkflowSchema();
    final filing = GstFilingPeriod.fromMonth(period.month);
    final periodKey = _monthKey(period.month);
    final statuses = {
      for (final task in GstFilingTask.values)
        task: GstFilingTaskStatus.empty(
          task: task,
          periodMonth: period.month,
          quarterKey: filing.quarterKey,
          quarterLabel: _quarterTitle(filing),
        ),
    };

    final rows = await _db.customSelect(
      '''
      SELECT
        period_month,
        quarter_key,
        quarter_label,
        task_key,
        amount_snapshot,
        invoice_count_snapshot,
        COALESCE(portal_reference, '') AS portal_reference,
        COALESCE(cpin, '') AS cpin,
        COALESCE(cin, '') AS cin,
        COALESCE(payment_mode, '') AS payment_mode,
        COALESCE(notes, '') AS notes,
        completed,
        completed_at
      FROM gst_filing_workflow_statuses
      WHERE period_month = ?
        OR (quarter_key = ? AND task_key = ?)
      ''',
      variables: [
        Variable<String>(periodKey),
        Variable<String>(filing.quarterKey),
        Variable<String>(GstFilingTask.quarterReturnFiled.storageKey),
      ],
    ).get();

    for (final row in rows) {
      final task = GstFilingTaskMetadata.fromStorageKey(
        row.read<String>('task_key'),
      );
      if (task == null) continue;
      statuses[task] = GstFilingTaskStatus(
        task: task,
        periodMonth: _parseMonthKey(row.read<String>('period_month')),
        quarterKey: row.read<String>('quarter_key'),
        quarterLabel: row.read<String>('quarter_label'),
        amountSnapshot: _readDouble(row, 'amount_snapshot'),
        invoiceCountSnapshot: row.read<int>('invoice_count_snapshot'),
        portalReference: row.read<String>('portal_reference'),
        cpin: row.read<String>('cpin'),
        cin: row.read<String>('cin'),
        paymentMode: row.read<String>('payment_mode'),
        notes: row.read<String>('notes'),
        completed: row.read<int>('completed') == 1,
        completedAt:
            _parseNullableDate(row.readNullable<String>('completed_at')),
      );
    }

    final completedQuarterRows = await _db.customSelect(
      '''
      SELECT DISTINCT quarter_key
      FROM gst_filing_workflow_statuses
      WHERE financial_year = ?
        AND task_key = ?
        AND completed = 1
      ''',
      variables: [
        Variable<String>(filing.financialYearLabel),
        Variable<String>(GstFilingTask.quarterReturnFiled.storageKey),
      ],
    ).get();

    return GstFilingWorkflowSnapshot(
      periodMonth: period.month,
      quarterKey: filing.quarterKey,
      quarterLabel: _quarterTitle(filing),
      statuses: statuses,
      completedQuarterKeys: completedQuarterRows
          .map((row) => row.read<String>('quarter_key'))
          .toSet(),
    );
  }

  Future<GstQuarterFilingLedger> fetchQuarterFilingLedger(
    GstReportPeriod period,
  ) async {
    final filing = GstFilingPeriod.fromMonth(period.month);
    final monthLedgers = <GstQuarterFilingMonthLedger>[];

    for (final month in filing.quarterMonths) {
      final monthPeriod = GstReportPeriod.forMonth(month);
      final monthSnapshot = await fetch(monthPeriod);
      final workflow = await fetchFilingWorkflowSnapshot(monthPeriod);
      monthLedgers.add(
        GstQuarterFilingMonthLedger(
          filing: GstFilingPeriod.fromMonth(month),
          taxLiability: monthSnapshot.dashboard.outputGstLiability,
          invoiceCount: monthSnapshot.dashboard.gstInvoiceCount,
          b2bInvoiceCount: monthSnapshot.gstr1B2bInvoices.length,
          b2bTaxLiability: _sum(
            monthSnapshot.gstr1B2bInvoices,
            (row) => row.gstAmount,
          ),
          b2cInvoiceCount: monthSnapshot.gstr1B2cInvoices.length,
          b2cTaxLiability: _sum(
            monthSnapshot.gstr1B2cInvoices,
            (row) => row.gstAmount,
          ),
          monthlyPaymentStatus:
              workflow.statusFor(GstFilingTask.monthlyTaxPayment),
          b2bIffStatus: workflow.statusFor(GstFilingTask.b2bIffUpload),
          b2bReturnStatus: workflow.statusFor(GstFilingTask.b2bReturnFiled),
          b2cReturnStatus: workflow.statusFor(GstFilingTask.b2cReturnFiled),
        ),
      );
    }

    final quarterSnapshot = await fetch(
      GstReportPeriod(
        startDate: filing.quarterStartMonth,
        endDate: DateTime(
          filing.quarterEndMonth.year,
          filing.quarterEndMonth.month + 1,
          0,
          23,
          59,
          59,
        ),
      ),
    );
    final quarterWorkflow = await fetchFilingWorkflowSnapshot(
      GstReportPeriod.forMonth(filing.quarterEndMonth),
    );

    return GstQuarterFilingLedger(
      filing: filing,
      months: monthLedgers,
      quarterReturnStatus:
          quarterWorkflow.statusFor(GstFilingTask.quarterReturnFiled),
      quarterTaxLiability: quarterSnapshot.dashboard.outputGstLiability,
      quarterInvoiceCount: quarterSnapshot.dashboard.gstInvoiceCount,
    );
  }

  Future<void> setFilingTaskCompletion({
    required GstReportPeriod period,
    required GstFilingTask task,
    required bool completed,
    required double amountSnapshot,
    required int invoiceCountSnapshot,
    String portalReference = '',
    String cpin = '',
    String cin = '',
    String paymentMode = '',
    String notes = '',
  }) async {
    await _db.ensureGstFilingWorkflowSchema();
    final filing = GstFilingPeriod.fromMonth(period.month);
    final effectiveMonth = task == GstFilingTask.quarterReturnFiled
        ? filing.quarterEndMonth
        : period.month;
    final now = DateTime.now().toIso8601String();
    final completedAt = completed ? now : null;

    await _db.customStatement(
      '''
      INSERT INTO gst_filing_workflow_statuses (
        period_month,
        financial_year,
        quarter_key,
        quarter_label,
        task_key,
        segment,
        amount_snapshot,
        invoice_count_snapshot,
        portal_reference,
        cpin,
        cin,
        payment_mode,
        notes,
        completed,
        completed_at,
        created_at,
        updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(period_month, task_key, segment) DO UPDATE SET
        financial_year = excluded.financial_year,
        quarter_key = excluded.quarter_key,
        quarter_label = excluded.quarter_label,
        amount_snapshot = excluded.amount_snapshot,
        invoice_count_snapshot = excluded.invoice_count_snapshot,
        portal_reference = excluded.portal_reference,
        cpin = excluded.cpin,
        cin = excluded.cin,
        payment_mode = excluded.payment_mode,
        notes = excluded.notes,
        completed = excluded.completed,
        completed_at = excluded.completed_at,
        updated_at = excluded.updated_at
      ''',
      [
        _monthKey(effectiveMonth),
        filing.financialYearLabel,
        filing.quarterKey,
        _quarterTitle(filing),
        task.storageKey,
        task.segmentKey,
        amountSnapshot,
        invoiceCountSnapshot,
        _nullableText(portalReference),
        _nullableText(cpin),
        _nullableText(cin),
        _nullableText(paymentMode),
        _nullableText(notes),
        completed ? 1 : 0,
        completedAt,
        now,
        now,
      ],
    );
  }

  Future<GstReportShopIdentity> _fetchIdentity() async {
    final taxConfig = await _db.taxGstDao.fetchConfig();
    final shop = await (_db.select(_db.shopProfiles)
          ..orderBy([(table) => OrderingTerm.desc(table.id)])
          ..limit(1))
        .getSingleOrNull();
    final gstin = _firstText([shop?.gstin, taxConfig?.gstin]);
    final configuredStateName = _firstText([
      GstJurisdictionResolver.stateNameFromText(shop?.state),
      shop?.state,
    ]);
    final stateCode = _firstText([
      _stateCodeFromGstin(gstin),
      GstJurisdictionResolver.stateCodeFromText(shop?.state),
      taxConfig?.stateCode,
    ]);
    final registeredStateName =
        GstJurisdictionResolver.canonicalStateName(stateCode);

    return GstReportShopIdentity(
      shopName: _firstText([
        shop?.legalName,
        shop?.shopName,
        taxConfig?.legalName,
      ], fallback: 'Lotus ERP'),
      gstin: gstin,
      stateCode: stateCode,
      stateName: _firstText([registeredStateName, configuredStateName]),
      configuredStateName: configuredStateName,
    );
  }

  String _firstText(List<String?> values, {String fallback = ''}) {
    for (final value in values) {
      final clean = value?.trim() ?? '';
      if (clean.isNotEmpty && clean.toLowerCase() != 'not registered') {
        return clean;
      }
    }
    return fallback;
  }

  String? _nullableText(String value) {
    final clean = value.trim();
    return clean.isEmpty ? null : clean;
  }

  String _stateCodeFromGstin(String? gstin) {
    return GstJurisdictionResolver.stateCodeFromGstin(gstin);
  }
}

class _TaxSplit {
  const _TaxSplit({
    required this.cgst,
    required this.sgst,
    required this.igst,
  });

  final double cgst;
  final double sgst;
  final double igst;
}

class _NonGstSalesSummary {
  const _NonGstSalesSummary({
    required this.invoiceCount,
    required this.salesAmount,
  });

  final int invoiceCount;
  final double salesAmount;
}

class _AllocatedHsnLine {
  const _AllocatedHsnLine({
    required this.row,
    required this.taxableAmount,
    required this.cgstAmount,
    required this.sgstAmount,
    required this.igstAmount,
    required this.gstAmount,
    required this.invoiceValue,
    required this.gstRate,
  });

  final QueryRow row;
  final double taxableAmount;
  final double cgstAmount;
  final double sgstAmount;
  final double igstAmount;
  final double gstAmount;
  final double invoiceValue;
  final double gstRate;
}

class _HsnAccumulator {
  _HsnAccumulator({
    required this.hsnCode,
    required this.description,
    required this.gstRate,
    required this.invoiceType,
  });

  final String hsnCode;
  final String description;
  final double gstRate;
  final String invoiceType;
  final Set<int> invoiceIds = <int>{};
  int lineCount = 0;
  int quantity = 0;
  double taxableAmount = 0;
  double cgstAmount = 0;
  double sgstAmount = 0;
  double igstAmount = 0;
  double gstAmount = 0;
  double invoiceValue = 0;

  GstHsnSummaryRow toRow() {
    return GstHsnSummaryRow(
      hsnCode: hsnCode,
      description: description,
      gstRate: gstRate,
      invoiceType: invoiceType,
      invoiceCount: invoiceIds.length,
      lineCount: lineCount,
      quantity: quantity,
      taxableAmount: _roundMoney(taxableAmount),
      cgstAmount: _roundMoney(cgstAmount),
      sgstAmount: _roundMoney(sgstAmount),
      igstAmount: _roundMoney(igstAmount),
      gstAmount: _roundMoney(gstAmount),
      invoiceValue: _roundMoney(invoiceValue),
    );
  }

  double _roundMoney(double amount) => (amount * 100).round() / 100;
}

class _RateAccumulator {
  _RateAccumulator({required this.rate});

  final double rate;
  int invoiceCount = 0;
  double taxableAmount = 0;
  double cgstAmount = 0;
  double sgstAmount = 0;
  double igstAmount = 0;
  double gstAmount = 0;
  double invoiceValue = 0;

  GstRateSummaryRow toRow() {
    return GstRateSummaryRow(
      rate: rate,
      invoiceCount: invoiceCount,
      taxableAmount: _roundMoney(taxableAmount),
      cgstAmount: _roundMoney(cgstAmount),
      sgstAmount: _roundMoney(sgstAmount),
      igstAmount: _roundMoney(igstAmount),
      gstAmount: _roundMoney(gstAmount),
      invoiceValue: _roundMoney(invoiceValue),
    );
  }

  double _roundMoney(double amount) => (amount * 100).round() / 100;
}
