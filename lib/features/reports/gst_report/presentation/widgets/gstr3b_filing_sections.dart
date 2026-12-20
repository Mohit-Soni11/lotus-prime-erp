import 'package:flutter/material.dart';

import '../../domain/gstr3b_filing_models.dart';
import '../gst_report_formatters.dart';
import '../theme/gst_report_theme.dart';
import 'gst_report_panel.dart';
part 'gstr3b_filing_sections_payment.dart';

class Gstr3bReadinessPanel extends StatelessWidget {
  const Gstr3bReadinessPanel({
    super.key,
    required this.readiness,
  });

  final Gstr3bReadiness readiness;

  @override
  Widget build(BuildContext context) {
    final accent =
        readiness.canFile ? GstReportColors.success : GstReportColors.danger;
    return GstReportPanel(
      title: 'GSTR-3B Filing Readiness',
      subtitle: readiness.canFile
          ? 'Sales liability checks are clear; verify ITC and portal cash ledger'
          : 'Resolve blockers before filing GSTR-3B',
      icon: readiness.canFile
          ? Icons.verified_rounded
          : Icons.error_outline_rounded,
      trailing: _StatusPill(
        label: readiness.canFile ? 'Ready to Review' : 'Action Required',
        accent: accent,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth >= 720
                  ? (constraints.maxWidth - 12) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: width,
                    child: _CounterTile(
                      title: 'Blocking Issues',
                      value: readiness.blockerCount,
                      accent: readiness.blockerCount == 0
                          ? GstReportColors.success
                          : GstReportColors.danger,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _CounterTile(
                      title: 'Review Warnings',
                      value: readiness.warningCount,
                      accent: readiness.warningCount == 0
                          ? GstReportColors.success
                          : GstReportColors.warning,
                    ),
                  ),
                ],
              );
            },
          ),
          if (readiness.blockers.isNotEmpty ||
              readiness.warnings.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final message in readiness.blockers)
              _ReadinessMessage(
                message: message,
                accent: GstReportColors.danger,
                icon: Icons.priority_high_rounded,
              ),
            for (final message in readiness.warnings)
              _ReadinessMessage(
                message: message,
                accent: GstReportColors.warning,
                icon: Icons.info_outline_rounded,
              ),
          ],
        ],
      ),
    );
  }
}

class Gstr3bTable31Panel extends StatelessWidget {
  const Gstr3bTable31Panel({
    super.key,
    required this.rows,
  });

  final List<Gstr3bTaxRow> rows;

  @override
  Widget build(BuildContext context) {
    return GstReportPanel(
      title: 'Table 3.1 - Tax Liability Summary',
      subtitle: 'Outward supplies and inward supplies liable to reverse charge',
      icon: Icons.summarize_outlined,
      child: _Grid(
        minWidth: 1180,
        headers: const [
          _GridCell('Table', 8),
          _GridCell('Nature of Supply', 22),
          _GridCell('Taxable Value', 14),
          _GridCell('IGST', 11),
          _GridCell('CGST', 11),
          _GridCell('SGST', 11),
          _GridCell('Cess', 9),
          _GridCell('Total Tax', 12),
          _GridCell('Note', 22),
        ],
        rows: [
          for (final row in rows)
            [
              _GridCell(row.code, 8, strong: true),
              _GridCell(row.title, 22, strong: true),
              _GridCell(GstReportFormatters.money(row.taxableValue), 14),
              _GridCell(GstReportFormatters.money(row.igst), 11),
              _GridCell(GstReportFormatters.money(row.cgst), 11),
              _GridCell(GstReportFormatters.money(row.sgst), 11),
              _GridCell(GstReportFormatters.money(row.cess), 9),
              _GridCell(
                GstReportFormatters.money(row.totalTax),
                12,
                strong: true,
              ),
              _GridCell(row.note, 22),
            ],
        ],
      ),
    );
  }
}

class Gstr3bTable32Panel extends StatelessWidget {
  const Gstr3bTable32Panel({
    super.key,
    required this.rows,
  });

  final List<Gstr3bInterStateRow> rows;

  @override
  Widget build(BuildContext context) {
    return GstReportPanel(
      title: 'Table 3.2 - Inter-State Supplies',
      subtitle:
          'Unregistered consumer supplies auto-derived from IGST B2C sales',
      icon: Icons.map_outlined,
      child: rows.isEmpty
          ? const GstReportEmptyState(
              message: 'No inter-state B2C consumer supplies for this period.',
            )
          : _Grid(
              minWidth: 760,
              headers: const [
                _GridCell('Place of Supply', 18),
                _GridCell('Recipient Type', 18),
                _GridCell('Taxable Value', 14),
                _GridCell('IGST', 12),
              ],
              rows: [
                for (final row in rows)
                  [
                    _GridCell(row.placeOfSupply, 18, strong: true),
                    const _GridCell('Unregistered Person', 18),
                    _GridCell(
                      GstReportFormatters.money(row.taxableValue),
                      14,
                      strong: true,
                    ),
                    _GridCell(
                      GstReportFormatters.money(row.igst),
                      12,
                      strong: true,
                    ),
                  ],
              ],
            ),
    );
  }
}

class Gstr3bItcPanel extends StatelessWidget {
  const Gstr3bItcPanel({
    super.key,
    required this.rows,
  });

  final List<Gstr3bItcRow> rows;

  @override
  Widget build(BuildContext context) {
    return GstReportPanel(
      title: 'Table 4 - Eligible ITC',
      subtitle:
          'Keep this locked until Purchase Report and GSTR-2B reconciliation are live',
      icon: Icons.inventory_2_outlined,
      child: _Grid(
        minWidth: 1060,
        headers: const [
          _GridCell('Section', 9),
          _GridCell('ITC Type', 24),
          _GridCell('IGST', 10),
          _GridCell('CGST', 10),
          _GridCell('SGST', 10),
          _GridCell('Cess', 10),
          _GridCell('Status', 24),
        ],
        rows: [
          for (final row in rows)
            [
              _GridCell(row.section, 9, strong: true),
              _GridCell(row.title, 24, strong: true),
              _GridCell(GstReportFormatters.money(row.igst), 10),
              _GridCell(GstReportFormatters.money(row.cgst), 10),
              _GridCell(GstReportFormatters.money(row.sgst), 10),
              _GridCell(GstReportFormatters.money(row.cess), 10),
              _GridCell(row.status, 24),
            ],
        ],
      ),
    );
  }
}

class Gstr3bExemptInwardPanel extends StatelessWidget {
  const Gstr3bExemptInwardPanel({
    super.key,
    required this.rows,
  });

  final List<Gstr3bExemptInwardRow> rows;

  @override
  Widget build(BuildContext context) {
    return GstReportPanel(
      title: 'Table 5 - Exempt / Nil / Non-GST Inward Supplies',
      subtitle:
          'Purchase-side summary; currently held for purchase classification',
      icon: Icons.receipt_outlined,
      child: _Grid(
        minWidth: 860,
        headers: const [
          _GridCell('Nature of Supply', 24),
          _GridCell('Inter-State Value', 14),
          _GridCell('Intra-State Value', 14),
          _GridCell('Status', 24),
        ],
        rows: [
          for (final row in rows)
            [
              _GridCell(row.title, 24, strong: true),
              _GridCell(GstReportFormatters.money(row.interStateValue), 14),
              _GridCell(GstReportFormatters.money(row.intraStateValue), 14),
              _GridCell(row.status, 24),
            ],
        ],
      ),
    );
  }
}
