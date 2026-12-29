import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/logging/app_logger.dart';
import '../../database/db/app_database.dart';
import '../../database/sale_valuation_sql.dart';
import '../../database/tables/setting/tax_gst/tax_gst_config_dao.dart';
import '../../logic/report/sales_report/sales_report_bill_tax_classifier.dart';
import '../../logic/report/sales_report/sales_report_invoice_scope.dart';
import '../../models/reports/sales_report/sales_report_models.dart';
import '../../models/setting/tax_gst/hsn_code_model.dart';
import '../../theme/settings/tax_gst/tax_gst_strings.dart';
part 'sales_report_queries.dart';
part 'sales_report_summary.dart';

class SalesReportRepository {
  SalesReportRepository({AppDatabase? db}) : _db = db ?? AppDatabase();

  final AppDatabase _db;
  static const double _fallbackProductGstRatePercent = 3.0;

  Future<SalesReportSnapshot> fetchReport(SalesReportFilter filter) async {
    try {
      final normalized = _normalizeFilter(filter);
      final sourceInvoices = await _fetchInvoices(normalized);
      final items = await _fetchItems(normalized);
      final invoices = _requiresItemScopedInvoices(normalized)
          ? scopeSalesReportInvoicesToItems(
              invoices: sourceInvoices,
              items: items,
            )
          : sourceInvoices;
      final gstLiability = await _fetchGstLiability(normalized);
      final metals = _buildMetalSummaries(items);
      final summary = _buildSummary(invoices, items);
      final availableMetals = await _fetchAvailableMetals();

      return SalesReportSnapshot(
        filter: normalized,
        summary: summary,
        gstLiability: gstLiability,
        metals: metals,
        invoices: invoices,
        items: items,
        availableMetals: availableMetals,
      );
    } catch (error, stackTrace) {
      AppLogger.error('SalesReportRepository.fetchReport failed: $error');
      AppLogger.debug(stackTrace.toString());
      rethrow;
    }
  }

  SalesReportFilter _normalizeFilter(SalesReportFilter filter) {
    final start = DateTime(
      filter.startDate.year,
      filter.startDate.month,
      filter.startDate.day,
    );
    final end = DateTime(
      filter.endDate.year,
      filter.endDate.month,
      filter.endDate.day,
      23,
      59,
      59,
    );
    return filter.copyWith(startDate: start, endDate: end);
  }

  bool _requiresItemScopedInvoices(SalesReportFilter filter) {
    final metal = filter.metalType.trim().toUpperCase();
    return metal.isNotEmpty && metal != 'ALL';
  }

  Future<SalesReportGstLiabilitySummary> _fetchGstLiability(
    SalesReportFilter filter,
  ) async {
    final monthlyFilter = filter.copyWith(
      taxMode: SalesReportTaxMode.all,
      paymentFilter: SalesReportPaymentFilter.all,
      metalType: 'ALL',
      query: '',
    );
    final invoices = await _fetchInvoices(monthlyFilter);
    final items = await _fetchItems(monthlyFilter);
    final fallbackRate = await _fetchDefaultProductGstRatePercent();
    return _buildGstLiabilitySummary(invoices, items, fallbackRate);
  }

  _SalesReportWhere _buildBillWhere(
    SalesReportFilter filter, {
    String? itemAlias,
  }) {
    final clauses = <String>[
      "b.status = 'ACTIVE'",
      'b.bill_date >= ?',
      'b.bill_date <= ?',
    ];
    final variables = <Variable<Object>>[
      Variable<DateTime>(filter.startDate),
      Variable<DateTime>(filter.endDate),
    ];

    switch (filter.taxMode) {
      case SalesReportTaxMode.gst:
        clauses.add(_gstPredicate());
        break;
      case SalesReportTaxMode.nonGst:
        clauses.add('NOT (${_gstPredicate()})');
        break;
      case SalesReportTaxMode.all:
        break;
    }

    switch (filter.paymentFilter) {
      case SalesReportPaymentFilter.paid:
        clauses.add('COALESCE(b.due_amount, 0.0) <= 0.005');
        break;
      case SalesReportPaymentFilter.due:
        clauses.add('COALESCE(b.due_amount, 0.0) > 0.005');
        break;
      case SalesReportPaymentFilter.partial:
        clauses.add('''
          COALESCE(b.due_amount, 0.0) > 0.005
          AND COALESCE(b.paid_amount, 0.0) > 0.005
        ''');
        break;
      case SalesReportPaymentFilter.all:
        break;
    }

    final metal = filter.metalType.trim().toUpperCase();
    if (metal.isNotEmpty && metal != 'ALL') {
      if (itemAlias == null) {
        clauses.add('''
          EXISTS (
            SELECT 1
            FROM bill_items mi
            WHERE mi.bill_id = b.id
              AND UPPER(TRIM(COALESCE(mi.metal_type, ''))) = ?
          )
        ''');
      } else {
        clauses.add("UPPER(TRIM(COALESCE($itemAlias.metal_type, ''))) = ?");
      }
      variables.add(Variable<String>(metal));
    }

    final query = filter.query.trim().toLowerCase();
    if (query.isNotEmpty) {
      final like = '%$query%';
      clauses.add('''
        (
          LOWER(b.bill_no) LIKE ?
          OR LOWER(COALESCE(b.customer_name, '')) LIKE ?
          OR LOWER(COALESCE(b.mobile, '')) LIKE ?
          OR EXISTS (
            SELECT 1
            FROM bill_items qi
            WHERE qi.bill_id = b.id
              AND (
                LOWER(COALESCE(qi.item_name, '')) LIKE ?
                OR LOWER(COALESCE(qi.huid, '')) LIKE ?
                OR LOWER(COALESCE(qi.linked_stock_sku, '')) LIKE ?
              )
          )
        )
      ''');
      variables.addAll([
        Variable<String>(like),
        Variable<String>(like),
        Variable<String>(like),
        Variable<String>(like),
        Variable<String>(like),
        Variable<String>(like),
      ]);
    }

    return _SalesReportWhere(
      sql: 'WHERE ${clauses.join('\nAND ')}',
      variables: variables,
    );
  }

  String _gstPredicate() {
    return '''
      (
        UPPER(TRIM(COALESCE(b.bill_type, ''))) IN ('GST', 'TAX', 'TAX_INVOICE')
        OR (
          UPPER(TRIM(COALESCE(b.bill_type, ''))) NOT IN (
            'NORMAL',
            'NON_GST',
            'NON_GST_BILL',
            'NON_GST_INVOICE',
            'SALES_INVOICE',
            'ESTIMATE'
          )
          AND UPPER(TRIM(COALESCE(b.tax_treatment, ''))) NOT IN (
            'NON_GST',
            'NON_GST_SALE',
            'NO_GST',
            'EXEMPT'
          )
          AND (
            COALESCE(b.gst_amount, 0.0) > 0.005
            OR COALESCE(b.cgst_amount, 0.0) > 0.005
            OR COALESCE(b.sgst_amount, 0.0) > 0.005
            OR COALESCE(b.igst_amount, 0.0) > 0.005
            OR COALESCE(b.output_gst_liability_snapshot, 0.0) > 0.005
          )
        )
        OR (
          TRIM(COALESCE(b.bill_type, '')) = ''
          AND TRIM(COALESCE(b.tax_treatment, '')) = ''
          AND b.bill_no LIKE 'TAX-%'
        )
      )
    ''';
  }
}

class _SalesReportWhere {
  final String sql;
  final List<Variable<Object>> variables;

  const _SalesReportWhere({
    required this.sql,
    required this.variables,
  });
}

class _MetalAccumulator {
  int itemCount = 0;
  int pieces = 0;
  double grossWeight = 0;
  double netWeight = 0;
  double makingAmount = 0;
  double salesAmount = 0;
  double stockCostAmount = 0;
  double profitAmount = 0;
}
