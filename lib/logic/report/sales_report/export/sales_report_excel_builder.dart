import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../../../../models/reports/sales_report/sales_report_models.dart';
import 'sales_report_export_formatters.dart';

part 'sales_report_excel_workbook.dart';
part 'excel/report_summary.dart';
part 'excel/sales_ledgers.dart';
part 'excel/tax_registers.dart';
part 'excel/customer_registers.dart';
part 'excel/adjustment_registers.dart';
part 'excel/worksheet_format.dart';
part 'sales_report_excel_workbook_styles.dart';

class SalesReportExcelBuilder {
  SalesReportExcelBuilder._();

  static Uint8List buildComplete(
    SalesReportSnapshot snapshot, {
    required SalesReportExportIdentity identity,
    String reportTitle = 'Sales Report',
  }) {
    final summarySheet = _WorksheetBuilder(
      columnWidths: const [18, 18, 18, 18, 18, 18, 18, 18, 18, 18],
    );
    _addReportHeader(summarySheet, snapshot, identity, reportTitle);
    _addSalesRegisterSummary(summarySheet, snapshot);
    _addMetalWeightSummary(summarySheet, snapshot);
    _addGstRegisterSummary(summarySheet, snapshot);

    final invoiceSheet = _WorksheetBuilder(
      columnWidths: const [
        8,
        24,
        22,
        14,
        28,
        16,
        18,
        12,
        20,
        16,
        16,
        16,
        16,
        16,
        16,
        16,
        16,
        16,
        18,
        16,
        16,
        16,
        16,
        16,
        16,
        22,
        14,
      ],
    );
    _addReportHeader(invoiceSheet, snapshot, identity, 'Invoice Register');
    _addInvoiceLedger(invoiceSheet, snapshot);

    final itemSheet = _WorksheetBuilder(
      columnWidths: const [
        8,
        24,
        22,
        28,
        14,
        14,
        24,
        20,
        16,
        10,
        15,
        15,
        15,
        15,
        16,
        16,
      ],
    );
    _addReportHeader(itemSheet, snapshot, identity, 'Item Register');
    _addItemLedger(itemSheet, snapshot.items);

    final gstSheet = _WorksheetBuilder(
      columnWidths: const [8, 24, 22, 28, 15, 17, 17, 17, 17, 17],
    );
    _addReportHeader(gstSheet, snapshot, identity, 'GST Register');
    _addGstRegister(gstSheet, snapshot);

    final hsnGstSheet = _WorksheetBuilder(
      columnWidths: const [8, 16, 14, 16, 14, 14, 16, 16, 16, 16, 16, 16],
    );
    _addReportHeader(hsnGstSheet, snapshot, identity, 'HSN GST Register');
    _addHsnGstRegister(hsnGstSheet, snapshot);

    final paymentSheet = _WorksheetBuilder(
      columnWidths: const [
        8,
        24,
        22,
        28,
        16,
        16,
        16,
        16,
        16,
        16,
        16,
        22,
        16,
        16,
        18,
        14,
      ],
    );
    _addReportHeader(paymentSheet, snapshot, identity, 'Payment Register');
    _addPaymentRegister(paymentSheet, snapshot);

    final customerSheet = _WorksheetBuilder(
      columnWidths: const [
        8,
        30,
        16,
        20,
        12,
        14,
        16,
        16,
        16,
        16,
        16,
        16,
        16,
        16,
        22,
      ],
    );
    _addReportHeader(
      customerSheet,
      snapshot,
      identity,
      'Customer Sales Register',
    );
    _addCustomerSalesRegister(customerSheet, snapshot);

    final advanceSheet = _WorksheetBuilder(
      columnWidths: const [
        8,
        24,
        22,
        28,
        16,
        16,
        18,
        16,
        16,
        16,
        16,
        16,
        16,
        16,
        14
      ],
    );
    _addReportHeader(advanceSheet, snapshot, identity, 'Advance Register');
    _addAdvanceRegister(advanceSheet, snapshot);

    final oldGoldSheet = _WorksheetBuilder(
      columnWidths: const [
        8,
        24,
        22,
        28,
        16,
        16,
        22,
        16,
        16,
        16,
        16,
        16,
        16,
        14
      ],
    );
    _addReportHeader(
      oldGoldSheet,
      snapshot,
      identity,
      'Old Gold Adjustment',
    );
    _addOldGoldAdjustmentRegister(oldGoldSheet, snapshot);

    final dueSheet = _WorksheetBuilder(
      columnWidths: const [
        8,
        24,
        22,
        28,
        16,
        18,
        12,
        20,
        16,
        16,
        16,
        16,
        16,
        16,
        14,
      ],
    );
    _addReportHeader(dueSheet, snapshot, identity, 'Due Register');
    _addDueRegister(dueSheet, snapshot);

    final returnCreditSheet = _WorksheetBuilder(
      columnWidths: const [8, 24, 22, 28, 16, 16, 22, 16, 16, 18, 14],
    );
    _addReportHeader(
      returnCreditSheet,
      snapshot,
      identity,
      'Return Credit Register',
    );
    _addReturnCreditRegister(returnCreditSheet, snapshot);

    final metalGradeSheet = _WorksheetBuilder(
      columnWidths: const [8, 14, 16, 16, 16, 14, 16, 16, 16, 16],
    );
    _addReportHeader(
      metalGradeSheet,
      snapshot,
      identity,
      'Metal Grade Register',
    );
    _addMetalGradeRegister(metalGradeSheet, snapshot);

    return _buildWorkbook({
      'Sales Summary': summarySheet.toXml(),
      'Invoice Register': invoiceSheet.toXml(),
      'Item Register': itemSheet.toXml(),
      'GST Register': gstSheet.toXml(),
      'HSN GST Register': hsnGstSheet.toXml(),
      'Payment Register': paymentSheet.toXml(),
      'Customer Sales Register': customerSheet.toXml(),
      'Advance Register': advanceSheet.toXml(),
      'Old Gold Adjustment': oldGoldSheet.toXml(),
      'Due Register': dueSheet.toXml(),
      'Return Credit Register': returnCreditSheet.toXml(),
      'Metal Grade Register': metalGradeSheet.toXml(),
    });
  }

  static Uint8List buildMetalComplete(
    SalesReportSnapshot snapshot, {
    required SalesReportExportIdentity identity,
    required String metalTitle,
  }) {
    final summarySheet = _WorksheetBuilder(
      columnWidths: const [18, 18, 18, 18, 18, 18, 18, 18, 18, 18],
    );
    _addReportHeader(summarySheet, snapshot, identity, '$metalTitle Sales');
    _addSalesRegisterSummary(summarySheet, snapshot);
    _addMetalWeightSummary(summarySheet, snapshot);

    final gradeSheet = _WorksheetBuilder(
      columnWidths: const [8, 14, 16, 16, 16, 14, 16, 16, 16, 16],
    );
    _addReportHeader(gradeSheet, snapshot, identity, '$metalTitle Grade Sales');
    _addMetalGradeRegister(gradeSheet, snapshot);

    final invoiceSheet = _WorksheetBuilder(
      columnWidths: const [
        8,
        24,
        22,
        14,
        28,
        16,
        18,
        12,
        20,
        16,
        16,
        16,
        16,
        16,
        16,
        16,
        16,
        16,
        18,
        16,
        16,
        16,
        16,
        16,
        16,
        22,
        14,
      ],
    );
    _addReportHeader(
      invoiceSheet,
      snapshot,
      identity,
      '$metalTitle Invoice Ledger',
    );
    _addInvoiceLedger(invoiceSheet, snapshot);

    final itemSheet = _WorksheetBuilder(
      columnWidths: const [
        8,
        24,
        22,
        28,
        14,
        14,
        24,
        20,
        16,
        10,
        15,
        15,
        15,
        15,
        16,
        16,
      ],
    );
    _addReportHeader(itemSheet, snapshot, identity, '$metalTitle Item Ledger');
    _addItemLedger(itemSheet, snapshot.items);

    return _buildWorkbook({
      'Metal Sales Ledger': summarySheet.toXml(),
      'Grade-wise Sales': gradeSheet.toXml(),
      'Invoice Ledger': invoiceSheet.toXml(),
      'Item Ledger': itemSheet.toXml(),
    });
  }
}
