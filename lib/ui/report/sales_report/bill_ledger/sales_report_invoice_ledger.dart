import 'package:flutter/material.dart';

import '../../../../models/reports/sales_report/sales_report_models.dart';
import '../../../../theme/reports/sales_report/sales_report_theme.dart';
import '../sales_report_formatters.dart';
part 'sales_report_invoice_ledger_cells.dart';

const Color _invoiceLedgerDueColor = Color(0xFFB91C1C);

class SalesReportInvoiceLedger extends StatelessWidget {
  final List<SalesReportInvoiceRow> invoices;
  final List<SalesReportItemRow> items;

  const SalesReportInvoiceLedger({
    super.key,
    required this.invoices,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final weightIndex = _MetalWeightIndex(items);
    final hasDue = invoices.any((invoice) => invoice.dueAmount.abs() > 0.005);

    return Container(
      decoration: SalesReportStyles.panel(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _LedgerHeader(
            title: 'Sales Invoice Ledger',
            subtitle:
                'Invoice-wise customer, metal, sale value, GST and due audit',
            icon: Icons.receipt_long_rounded,
          ),
          if (invoices.isEmpty)
            const _EmptyLedger(message: 'No invoices found.')
          else ...[
            LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: constraints.maxWidth),
                    child: DataTable(
                      headingRowHeight: 46,
                      dataRowMinHeight: 56,
                      dataRowMaxHeight: 78,
                      columnSpacing: 24,
                      horizontalMargin: 24,
                      headingTextStyle: SalesReportStyles.body.copyWith(
                        color: SalesReportColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                      dataTextStyle: SalesReportStyles.body.copyWith(
                        color: SalesReportColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                      columns: _buildColumns(hasDue: hasDue),
                      rows: _buildRows(weightIndex, hasDue: hasDue),
                    ),
                  ),
                );
              },
            ),
            _InvoiceTotalsBar(
              invoices: invoices,
              items: items,
              hasDue: hasDue,
            ),
          ],
        ],
      ),
    );
  }

  List<DataColumn> _buildColumns({required bool hasDue}) {
    return [
      const DataColumn(label: _ColumnLabel('S. No.')),
      const DataColumn(label: _ColumnLabel('Bill No')),
      const DataColumn(label: _ColumnLabel('Date')),
      const DataColumn(label: _ColumnLabel('Customer')),
      const DataColumn(label: _ColumnLabel('Bill Type')),
      const DataColumn(label: _ColumnLabel('Metal')),
      const DataColumn(label: _ColumnLabel('Net Weight')),
      const DataColumn(label: _ColumnLabel('Sale Amount'), numeric: true),
      const DataColumn(label: _ColumnLabel('Discount'), numeric: true),
      const DataColumn(label: _ColumnLabel('GST'), numeric: true),
      const DataColumn(label: _ColumnLabel('Net Total'), numeric: true),
      if (hasDue)
        const DataColumn(
          label: _ColumnLabel('Due Amount', isDue: true),
          numeric: true,
        ),
    ];
  }

  List<DataRow> _buildRows(
    _MetalWeightIndex weightIndex, {
    required bool hasDue,
  }) {
    return [
      for (var index = 0; index < invoices.length; index++)
        _buildRow(
          invoices[index],
          index,
          weightIndex,
          hasDue: hasDue,
        ),
    ];
  }

  DataRow _buildRow(
    SalesReportInvoiceRow invoice,
    int index,
    _MetalWeightIndex weightIndex, {
    required bool hasDue,
  }) {
    return DataRow(
      cells: [
        DataCell(_LedgerText('${index + 1}')),
        DataCell(_LedgerText(invoice.billNo, fontWeight: FontWeight.w900)),
        DataCell(_LedgerText(salesReportDateTime(invoice.billDate))),
        DataCell(_CustomerCell(invoice)),
        DataCell(_TypeBadge(isGst: invoice.isGst)),
        DataCell(_LedgerText(invoice.metalMix.replaceAll(',', ' / '))),
        DataCell(
            _MetalWeightCell(weights: weightIndex.forBill(invoice.billId))),
        DataCell(_LedgerText(
          salesReportMoney(invoice.grossAmount),
          alignRight: true,
        )),
        DataCell(_LedgerText(
          salesReportMoney(invoice.discountAmount),
          alignRight: true,
        )),
        DataCell(_LedgerText(
          salesReportMoney(invoice.gstAmount),
          alignRight: true,
        )),
        DataCell(_LedgerText(
          salesReportMoney(invoice.finalAmount),
          alignRight: true,
        )),
        if (hasDue)
          DataCell(_LedgerText(
            salesReportMoney(invoice.dueAmount),
            alignRight: true,
            color: _invoiceLedgerDueColor,
            fontWeight: FontWeight.w900,
          )),
      ],
    );
  }
}

class _InvoiceTotalsBar extends StatelessWidget {
  final List<SalesReportInvoiceRow> invoices;
  final List<SalesReportItemRow> items;
  final bool hasDue;

  const _InvoiceTotalsBar({
    required this.invoices,
    required this.items,
    required this.hasDue,
  });

  @override
  Widget build(BuildContext context) {
    final gross = _sum((invoice) => invoice.grossAmount);
    final discount = _sum((invoice) => invoice.discountAmount);
    final gst = _sum((invoice) => invoice.gstAmount);
    final finalAmount = _sum((invoice) => invoice.finalAmount);
    final due = _sum((invoice) => invoice.dueAmount);
    final metalWeights = _MetalWeightIndex(items).totals;
    final totalWeight = metalWeights.values.fold<double>(
      0,
      (total, weight) => total + weight,
    );

    return _TotalsStrip(
      children: [
        _TotalTile(label: 'Invoices', value: '${invoices.length}'),
        for (final entry in metalWeights.entries)
          _TotalTile(
            label: '${entry.key} Net Wt',
            value: salesReportWeight(entry.value),
          ),
        _TotalTile(
            label: 'Total Net Wt', value: salesReportWeight(totalWeight)),
        _TotalTile(label: 'Sale Amount', value: salesReportMoney(gross)),
        _TotalTile(label: 'Discount', value: salesReportMoney(discount)),
        _TotalTile(label: 'GST', value: salesReportMoney(gst)),
        _TotalTile(
          label: 'Net Total',
          value: salesReportMoney(finalAmount),
          emphasized: true,
        ),
        if (hasDue)
          _TotalTile(
            label: 'Due Amount',
            value: salesReportMoney(due),
            accent: _invoiceLedgerDueColor,
            emphasized: true,
          ),
      ],
    );
  }

  double _sum(double Function(SalesReportInvoiceRow invoice) selector) {
    return invoices.fold<double>(
      0,
      (total, invoice) => total + selector(invoice),
    );
  }
}

class _MetalWeightCell extends StatelessWidget {
  final Map<String, double> weights;

  const _MetalWeightCell({required this.weights});

  @override
  Widget build(BuildContext context) {
    if (weights.isEmpty) {
      return const Text(
        '-',
        style: TextStyle(
          color: SalesReportColors.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w800,
        ),
      );
    }

    return SizedBox(
      width: 170,
      child: Wrap(
        spacing: 6,
        runSpacing: 5,
        children: [
          for (final entry in weights.entries)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: SalesReportColors.goldGradientStart.withValues(
                  alpha: 0.10,
                ),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: SalesReportColors.brandGold.withValues(alpha: 0.22),
                ),
              ),
              child: Text(
                '${entry.key} ${salesReportWeight(entry.value)}',
                style: SalesReportStyles.body.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: SalesReportColors.textPrimary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
