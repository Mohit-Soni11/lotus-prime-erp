import 'package:flutter/material.dart';
import 'package:lotus_erp/features/settings/metal_cost_analyser/domain/metal_valuation_models.dart';

import 'metal_valuation_tokens.dart';
part 'metal_valuation_tables_batch_cards.dart';

class SoldStockValuationTable extends StatelessWidget {
  final List<SoldValuationRow> rows;
  final ValueChanged<SoldValuationRow>? onInvoiceSelected;
  final ValueChanged<SoldValuationRow>? onCustomerSelected;

  const SoldStockValuationTable({
    super.key,
    required this.rows,
    this.onInvoiceSelected,
    this.onCustomerSelected,
  });

  @override
  Widget build(BuildContext context) {
    return _TablePanel(
      title: 'Sold Stock Cost Audit',
      subtitle:
          'Sales after discount, excluding GST and returned lines. Only items with a known cost are included.',
      icon: Icons.fact_check_rounded,
      emptyMessage: 'No sold stock cost records found.',
      columns: const [
        'S.No',
        'Bill',
        'Date',
        'Customer',
        'Batch',
        'Metal',
        'Item',
        'HUID',
        'Unit',
        'Net Weight',
        'Cost Basis',
        'Sale Value',
        'Profit',
        'Margin %',
      ],
      rowCount: rows.length,
      rowBuilder: (index) => [
        '${index + 1}',
        rows[index].billNo,
        formatDate(rows[index].billDate),
        rows[index].customerLabel,
        rows[index].batchCode,
        titleCase(rows[index].metalType),
        rows[index].itemName,
        rows[index].huidLabel,
        rows[index].unitLabel,
        formatGram(rows[index].netWeight),
        formatMoney(rows[index].costBasis),
        formatMoney(rows[index].saleValue),
        formatMoney(rows[index].profit),
        formatPercent(rows[index].marginPercent),
      ],
      isLinked: (index, column) =>
          (column == 1 && onInvoiceSelected != null) ||
          (column == 3 &&
              onCustomerSelected != null &&
              rows[index].customerId != null),
      onCellTap: (rowIndex, columnIndex) {
        if (columnIndex == 1) {
          onInvoiceSelected?.call(rows[rowIndex]);
        } else if (columnIndex == 3) {
          onCustomerSelected?.call(rows[rowIndex]);
        }
      },
    );
  }
}

class AvailableStockValuationTable extends StatelessWidget {
  final List<BatchValuationRow> batchRows;
  final List<AvailableValuationRow> rows;
  final ValueChanged<BatchValuationRow>? onBatchSelected;

  const AvailableStockValuationTable({
    super.key,
    required this.batchRows,
    required this.rows,
    this.onBatchSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BatchValuationSummaryPanel(
          rows: batchRows,
          onBatchSelected: onBatchSelected,
        ),
        const SizedBox(height: 16),
        ItemValuationLedgerTable(rows: rows),
      ],
    );
  }
}

class ItemValuationLedgerTable extends StatelessWidget {
  final List<AvailableValuationRow> rows;

  const ItemValuationLedgerTable({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    return _TablePanel(
      title: 'Item Valuation Ledger',
      subtitle: 'Current stock is shown alongside the original lot valuation.',
      icon: Icons.inventory_rounded,
      emptyMessage: 'No item valuation records found.',
      columns: const [
        'S.No',
        'Item Type',
        'Item',
        'HUID',
        'Balance',
        'Balance Wt',
        'Balance Cost',
        'Original Unit',
        'Gross Weight',
        'Net Weight',
        'Purity',
        'Wastage',
        'Valuation Purity',
        'Valuation Fine',
        'Rate',
        'Making',
        'Making Type',
        'Valuation Cost',
      ],
      rowCount: rows.length,
      rowBuilder: (index) => [
        '${index + 1}',
        rows[index].itemType,
        rows[index].itemName,
        rows[index].huidLabel,
        rows[index].balanceLabel,
        formatGram(rows[index].balanceWeight ?? rows[index].netWeight),
        formatMoney(rows[index].balanceCost ?? rows[index].unitCost),
        rows[index].unitLabel,
        formatGram(rows[index].grossWeight),
        formatGram(rows[index].netWeight),
        formatPercent(rows[index].purityPercent),
        formatPercent(rows[index].wastagePercent),
        formatPercent(rows[index].valuationPurityPercent),
        formatGram(rows[index].valuationFine),
        '${formatMoney(rows[index].ratePerGram)}/g',
        formatMoney(rows[index].makingAmount),
        rows[index].makingChargeType,
        formatMoney(rows[index].unitCost),
      ],
    );
  }
}

class BatchValuationSummaryPanel extends StatelessWidget {
  final List<BatchValuationRow> rows;
  final ValueChanged<BatchValuationRow>? onBatchSelected;

  const BatchValuationSummaryPanel({
    super.key,
    required this.rows,
    this.onBatchSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: valuationPanelDecoration(color: Colors.white),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PanelHeading(
            title: 'Batch Valuation Summary',
            subtitle:
                'Batch-wise purchase date, supplier, stock weight and valuation cost.',
            icon: Icons.dataset_rounded,
            countLabel: '${rows.length} batches',
          ),
          const SizedBox(height: 14),
          if (rows.isEmpty)
            const _PanelEmptyState(message: 'No batch valuation records found.')
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth < 820 ? 1 : 2;
                final cardHeight = constraints.maxWidth < 560
                    ? 506.0
                    : constraints.maxWidth < 820
                        ? 374.0
                        : 346.0;
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: rows.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: cardHeight,
                  ),
                  itemBuilder: (context, index) {
                    final row = rows[index];
                    return _BatchValuationCard(
                      row: row,
                      onTap: onBatchSelected == null
                          ? null
                          : () => onBatchSelected!(row),
                    );
                  },
                );
              },
            ),
        ],
      ),
    );
  }
}
