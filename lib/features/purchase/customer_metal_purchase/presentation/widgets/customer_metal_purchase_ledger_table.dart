import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:lotus_erp/features/purchase/customer_metal_purchase/domain/entities/customer_metal_purchase_entry.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/presentation/utils/customer_metal_purchase_formatters.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/presentation/widgets/customer_metal_purchase_empty_state.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/presentation/widgets/report_actions/customer_metal_purchase_ledger_actions.dart';
import 'package:lotus_erp/theme/purchase/purchase_entry/purchase_entry_theme.dart';
part 'customer_metal_purchase_ledger_table_rows.dart';

class CustomerMetalPurchaseLedgerTable extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<CustomerMetalPurchaseEntry> entries;
  final String emptyMessage;
  final String dateColumnLabel;
  final DateTime Function(CustomerMetalPurchaseEntry entry)? dateSelector;

  static List<_LedgerColumn> _columns(String dateColumnLabel) => [
        const _LedgerColumn('S. No.', 62),
        const _LedgerColumn('Seller', 200, flexGrow: 0.20),
        const _LedgerColumn('Voucher No', 160, flexGrow: 0.12),
        _LedgerColumn(dateColumnLabel, 116),
        const _LedgerColumn('Source', 140, flexGrow: 0.10),
        const _LedgerColumn('Metal', 86),
        const _LedgerColumn('Net Wt', 104),
        const _LedgerColumn('Purity', 82),
        const _LedgerColumn('Value', 106, flexGrow: 0.08),
        const _LedgerColumn('Paid', 106, flexGrow: 0.08),
        const _LedgerColumn('Pending', 112, flexGrow: 0.08),
        const _LedgerColumn('Metal Status', 150),
        const _LedgerColumn('Payout', 112),
        const _LedgerColumn('Photo', 70),
        const _LedgerColumn('Actions', 128),
      ];

  const CustomerMetalPurchaseLedgerTable({
    super.key,
    required this.title,
    required this.subtitle,
    required this.entries,
    this.emptyMessage = 'No customer metal purchase records found.',
    this.dateColumnLabel = 'Date',
    this.dateSelector,
  });

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _LedgerSectionHeader(title: title, subtitle: subtitle),
          const SizedBox(height: 10),
          CustomerMetalPurchaseEmptyState(message: emptyMessage),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _LedgerSectionHeader(title: title, subtitle: subtitle),
        const SizedBox(height: 10),
        _LedgerSurface(
          padding: EdgeInsets.zero,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final columns = _columns(dateColumnLabel);
              final tableWidth = math.max(
                constraints.maxWidth,
                _baseWidth(columns) + 6,
              );
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: tableWidth,
                  child: Column(
                    children: [
                      _LedgerHeader(columns: columns, tableWidth: tableWidth),
                      for (var index = 0; index < entries.length; index++)
                        _LedgerInteractiveRow(
                          key: ValueKey(
                            'customer-metal-purchase-ledger-row-${index + 1}',
                          ),
                          columns: columns,
                          tableWidth: tableWidth,
                          entry: entries[index],
                          serialNo: index + 1,
                          dateSelector: dateSelector,
                          onShowDetails: () =>
                              CustomerMetalPurchaseLedgerActions.showOptions(
                            context,
                            entries[index],
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  static double _baseWidth(List<_LedgerColumn> columns) =>
      columns.fold(0, (total, column) => total + column.baseWidth);
}

class _LedgerSectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _LedgerSectionHeader({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.18),
            ),
          ),
          child: const Icon(
            Icons.table_chart_rounded,
            size: 21,
            color: PurchaseEntryColors.purchaseAccent,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.manrope(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0,
                  color: Colors.black,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LedgerSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _LedgerSurface({
    required this.child,
    required this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E0D8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _LedgerColumn {
  final String label;
  final double baseWidth;
  final double flexGrow;

  const _LedgerColumn(
    this.label,
    this.baseWidth, {
    this.flexGrow = 0,
  });
}

class _LedgerHeader extends StatelessWidget {
  final List<_LedgerColumn> columns;
  final double tableWidth;

  const _LedgerHeader({
    required this.columns,
    required this.tableWidth,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        children: [
          for (final column in columns)
            _LedgerCell(
              width: _columnWidth(column),
              alignment: column.label == 'S. No.' || column.label == 'Photo'
                  ? Alignment.center
                  : Alignment.centerLeft,
              child: Text(column.label, style: _tableHeadingStyle),
            ),
        ],
      ),
    );
  }

  double _columnWidth(_LedgerColumn column) {
    final baseWidth =
        columns.fold<double>(0, (total, item) => total + item.baseWidth);
    final extraWidth = math.max(0, tableWidth - baseWidth);
    return column.baseWidth + extraWidth * column.flexGrow;
  }
}
