import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lotus_erp/features/stock/silver/application/silver_invoice_summary_logic.dart';
import 'package:lotus_erp/features/stock/silver/application/silver_stock_controller.dart';
import 'package:lotus_erp/theme/stock/add_stock/add_stock_silver/silver_stock_theme.dart';
part 'silver_invoice_summary_panel_totals.dart';

class SilverInvoiceSummaryPanel extends StatelessWidget {
  final SilverStockController ctrl;

  const SilverInvoiceSummaryPanel({super.key, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([ctrl, ctrl.valuation]),
      builder: (context, _) {
        final summary = ctrl.invoiceSummary;

        return Container(
          decoration: BoxDecoration(
            color: SilverStockColors.cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: SilverStockColors.cardBorder),
            boxShadow: const [
              BoxShadow(
                color: SilverStockColors.shadowLight,
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
              BoxShadow(
                color: SilverStockColors.shadowMedium,
                blurRadius: 24,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PanelHeader(summary: summary),
              const Divider(height: 1, color: SilverStockColors.cardBorder),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _MetricGrid(summary: summary),
                    const SizedBox(height: 14),
                    _SnapshotList(summary: summary),
                    const SizedBox(height: 14),
                    _TotalsSection(summary: summary),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PanelHeader extends StatelessWidget {
  final SilverInvoiceSummaryData summary;

  const _PanelHeader({required this.summary});

  @override
  Widget build(BuildContext context) {
    final accent = summary.gstEnabled
        ? SilverStockColors.success
        : SilverStockColors.paymentPrimary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: accent.withValues(alpha: 0.22)),
            ),
            child: Icon(
              SilverStockIcons.invoiceSummary,
              size: 18,
              color: accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  SilverStockStrings.invoiceSummaryTitle.toUpperCase(),
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
                    color: SilverStockColors.textDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  SilverStockStrings.invoiceSummarySubtitle,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: SilverStockColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          _StatusPill(
            label: summary.gstEnabled
                ? SilverStockStrings.gstIncludedLabel
                : SilverStockStrings.gstExcludedLabel,
            color: accent,
          ),
        ],
      ),
    );
  }
}

class _MetricGrid extends StatelessWidget {
  final SilverInvoiceSummaryData summary;

  const _MetricGrid({required this.summary});

  @override
  Widget build(BuildContext context) {
    final tiles = <_MetricTileData>[
      _MetricTileData(
        label: SilverStockStrings.overviewPieces,
        value: '${summary.totalPieces}',
        caption:
            '${summary.rowCount} row${summary.rowCount == 1 ? '' : 's'} entered',
        tone: SilverStockColors.paymentPrimary,
      ),
      _MetricTileData(
        label: SilverStockStrings.overviewGross,
        value: '${summary.totalGrossWeight.toStringAsFixed(3)} g',
        tone: SilverStockColors.accentMetal,
      ),
      _MetricTileData(
        label: SilverStockStrings.totalFineLabel,
        value: '${summary.totalFineWeight.toStringAsFixed(3)} g',
        tone: SilverStockColors.paymentFine,
      ),
      _MetricTileData(
        label: SilverStockStrings.makingTotalLabel,
        value: _money(summary.totalMakingAmount),
        tone: SilverStockColors.accentPricing,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 860
            ? 4
            : constraints.maxWidth >= 520
                ? 2
                : 1;
        const gap = 12.0;
        final width = (constraints.maxWidth - ((columns - 1) * gap)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: tiles
              .map(
                (tile) => SizedBox(
                  width: width,
                  child: _MetricTile(data: tile),
                ),
              )
              .toList(growable: false),
        );
      },
    );
  }
}

class _SnapshotList extends StatelessWidget {
  final SilverInvoiceSummaryData summary;

  const _SnapshotList({required this.summary});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SilverStockColors.inputBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SilverStockColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: SilverStockColors.invoiceChipBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: SilverStockColors.invoiceChipBorder,
                  ),
                ),
                child: const Icon(
                  SilverStockIcons.lineSnapshot,
                  size: 15,
                  color: SilverStockColors.paymentPrimary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      SilverStockStrings.invoiceSnapshotTitle.toUpperCase(),
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                        color: SilverStockColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      SilverStockStrings.invoiceSnapshotSubtitle,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: SilverStockColors.textBody,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!summary.hasItems)
            const _SoftInfoNote(
              tone: SilverStockColors.paymentNeutral,
              text:
                  'Add at least one silver line to generate the invoice snapshot.',
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: math.min(360, 116.0 * summary.items.length),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: summary.items.length,
                itemBuilder: (context, index) =>
                    _SnapshotRow(item: summary.items[index]),
                separatorBuilder: (_, __) => const SizedBox(height: 10),
              ),
            ),
          if (summary.hasRateVariance) ...[
            const SizedBox(height: 12),
            const _SoftInfoNote(
              tone: SilverStockColors.warning,
              text: SilverStockStrings.rateVarianceNote,
            ),
          ],
        ],
      ),
    );
  }
}

class _SnapshotRow extends StatelessWidget {
  final SilverInvoiceLineSnapshot item;

  const _SnapshotRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SilverStockColors.invoiceRowBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SilverStockColors.invoiceRowBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.itemName.isEmpty
                          ? 'Untitled Silver Line'
                          : item.itemName,
                      style: GoogleFonts.manrope(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: SilverStockColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _MetaChip(
                          label: item.categoryLabel.isEmpty
                              ? 'Category Pending'
                              : item.categoryLabel,
                        ),
                        _MetaChip(
                          label:
                              '${SilverStockStrings.purityLabelShort} ${item.totalPurityPercent.toStringAsFixed(2)}%',
                        ),
                        _MetaChip(
                          label:
                              '${SilverStockStrings.perGramLabel} ${_money(item.ratePerGram)}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    SilverStockStrings.lineTotalLabel.toUpperCase(),
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.9,
                      color: SilverStockColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _money(item.totalAmount),
                    style: GoogleFonts.manrope(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: SilverStockColors.paymentPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              _DetailPill(
                label: SilverStockStrings.overviewPieces,
                value: '${item.pieces}',
              ),
              _DetailPill(
                label: SilverStockStrings.overviewGross,
                value: '${item.grossWeight.toStringAsFixed(3)} g',
              ),
              _DetailPill(
                label: SilverStockStrings.totalFineLabel,
                value: '${item.fineWeight.toStringAsFixed(3)} g',
              ),
              _DetailPill(
                label: SilverStockStrings.makingTotalLabel,
                value: '${_money(item.makingAmount)} • ${item.makingTypeLabel}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
